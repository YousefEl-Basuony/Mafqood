import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Semantic + build number representation used to compare installed vs remote APK versions.
class ParsedAppVersion {
  const ParsedAppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.buildNumber = 0,
  });

  final int major;
  final int minor;
  final int patch;
  final int buildNumber;

  /// Parses tags like `v1.2.3`, `1.2.3+4`, or `v1.2.3-beta+4`.
  static ParsedAppVersion? tryParse(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    if (cleaned.isEmpty) return null;

    final plusParts = cleaned.split('+');
    final versionCore = plusParts.first.split('-').first.trim();
    final build = plusParts.length > 1 ? (int.tryParse(plusParts[1].trim()) ?? 0) : 0;

    final segments = versionCore.split('.');
    if (segments.isEmpty) return null;
    final major = int.tryParse(segments[0]);
    if (major == null) return null;
    final minor = segments.length > 1 ? (int.tryParse(segments[1]) ?? 0) : 0;
    final patch = segments.length > 2 ? (int.tryParse(segments[2]) ?? 0) : 0;

    return ParsedAppVersion(
      major: major,
      minor: minor,
      patch: patch,
      buildNumber: build,
    );
  }

  String get displayLabel => '$major.$minor.$patch';

  /// Returns true when `this` represents a newer release than [current].
  bool isNewerThan(ParsedAppVersion current) {
    if (major != current.major) return major > current.major;
    if (minor != current.minor) return minor > current.minor;
    if (patch != current.patch) return patch > current.patch;
    if (buildNumber > 0 && current.buildNumber > 0) {
      return buildNumber > current.buildNumber;
    }
    return false;
  }
}

class InstalledAppInfo {
  const InstalledAppInfo({
    required this.versionName,
    required this.buildNumber,
    this.abis = const [],
  });

  final String versionName;
  final int buildNumber;
  final List<String> abis;

  ParsedAppVersion get parsed =>
      ParsedAppVersion.tryParse('$versionName+$buildNumber') ??
      ParsedAppVersion(
        major: 1,
        minor: 0,
        patch: 0,
        buildNumber: buildNumber,
      );
}

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.currentVersion,
    required this.latestTag,
    required this.latestVersionLabel,
    required this.releaseNotes,
    required this.downloadUrl,
    required this.fallbackBrowserUrl,
    required this.isDirectApk,
    required this.isMandatory,
    this.apkSizeBytes = 0,
  });

  final String currentVersion;
  final String latestTag;
  final String latestVersionLabel;
  final String releaseNotes;
  final String downloadUrl;
  final String fallbackBrowserUrl;
  final bool isDirectApk;
  final bool isMandatory;
  final int apkSizeBytes;

  String get formattedSize {
    if (apkSizeBytes <= 0) return '';
    final mb = apkSizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

enum ApkInstallStatus { launched, needsPermission, failed }

/// Checks GitHub Releases (and optional Firestore override) for newer Mafqood builds,
/// downloads the ABI-matched APK inside the app, and launches Android package install.
class AppUpdateService {
  AppUpdateService._();

  static final AppUpdateService instance = AppUpdateService._();

  static const String repoOwner = 'YousefEl-Basuony';
  static const String repoName = 'Mafqood';
  static const String _skippedTagKey = 'mafqood_skipped_update_tag';
  static const MethodChannel _channel =
      MethodChannel('com.mafqoodteam.mafqood/updater');

  bool _sessionDismissed = false;
  bool _checking = false;

  Future<InstalledAppInfo> getInstalledInfo() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const InstalledAppInfo(versionName: '1.0.0', buildNumber: 1);
    }
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('getAppVersionInfo');
      if (res != null) {
        final rawAbis = (res['abis'] as List<dynamic>?) ?? const [];
        return InstalledAppInfo(
          versionName: (res['versionName'] as String?) ?? '1.0.0',
          buildNumber: (res['buildNumber'] as num?)?.toInt() ?? 1,
          abis: rawAbis.map((e) => e.toString()).toList(),
        );
      }
    } catch (_) {}
    return const InstalledAppInfo(versionName: '1.0.0', buildNumber: 1);
  }

  /// Checks for a newer release. Set [manual] true when user explicitly taps
  /// "Check for Updates" so previously dismissed/skipped optional releases still appear.
  Future<AppUpdateInfo?> checkForUpdate({bool manual = false}) async {
    if (_checking) return null;
    if (!manual && _sessionDismissed) return null;
    if (!manual && kIsWeb) return null;

    _checking = true;
    try {
      final installed = await getInstalledInfo();
      AppUpdateInfo? candidate = await _fetchFromGitHub(installed);
      final firestoreOverride = await _fetchFirestoreOverride(installed);
      if (firestoreOverride != null) {
        if (candidate == null) {
          candidate = firestoreOverride;
        } else {
          final fsVer = ParsedAppVersion.tryParse(firestoreOverride.latestTag);
          final ghVer = ParsedAppVersion.tryParse(candidate.latestTag);
          if (fsVer != null && ghVer != null && !ghVer.isNewerThan(fsVer)) {
            candidate = firestoreOverride;
          }
        }
      }

      if (candidate == null) return null;

      if (!manual && !candidate.isMandatory) {
        final prefs = await SharedPreferences.getInstance();
        final skippedTag = prefs.getString(_skippedTagKey);
        if (skippedTag == candidate.latestTag) {
          return null;
        }
      }

      return candidate;
    } catch (_) {
      return null;
    } finally {
      _checking = false;
    }
  }

  void dismissForSession() {
    _sessionDismissed = true;
  }

  Future<void> skipReleaseTag(String tag) async {
    _sessionDismissed = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_skippedTagKey, tag);
  }

  Future<AppUpdateInfo?> _fetchFromGitHub(InstalledAppInfo installed) async {
    final uri = Uri.parse(
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest',
    );
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      request.headers.set(HttpHeaders.userAgentHeader, 'Mafqood-App-Updater');
      final response = await request.close().timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;

      final bodyText = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(bodyText);
      if (decoded is! Map<String, dynamic>) return null;

      return parseGitHubRelease(decoded, installed);
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  Future<AppUpdateInfo?> _fetchFirestoreOverride(
    InstalledAppInfo installed,
  ) async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('app_config')
          .doc('app_version')
          .get()
          .timeout(const Duration(seconds: 3));
      if (!snap.exists || snap.data() == null) return null;
      final data = snap.data()!;
      final rawTag = (data['latestVersion'] as String?)?.trim() ?? '';
      final url = (data['downloadUrl'] as String?)?.trim() ?? '';
      if (rawTag.isEmpty || url.isEmpty) return null;

      final remoteVer = ParsedAppVersion.tryParse(rawTag);
      if (remoteVer == null || !remoteVer.isNewerThan(installed.parsed)) {
        return null;
      }

      final minBuild = (data['minRequiredBuild'] as num?)?.toInt() ?? 0;
      final isForced = (data['force'] as bool?) == true ||
          (minBuild > 0 && installed.buildNumber < minBuild);

      return AppUpdateInfo(
        currentVersion: installed.versionName,
        latestTag: rawTag,
        latestVersionLabel: 'v${remoteVer.displayLabel}',
        releaseNotes: (data['releaseNotes'] as String?)?.trim() ?? '',
        downloadUrl: url,
        fallbackBrowserUrl: url,
        isDirectApk: url.toLowerCase().contains('.apk'),
        isMandatory: isForced,
      );
    } catch (_) {
      return null;
    }
  }

  /// Parses a GitHub Releases API JSON map against [installed] app metadata.
  @visibleForTesting
  static AppUpdateInfo? parseGitHubRelease(
    Map<String, dynamic> json,
    InstalledAppInfo installed,
  ) {
    if (json['draft'] == true || json['prerelease'] == true) return null;
    final tag = (json['tag_name'] as String?)?.trim() ?? '';
    final htmlUrl = (json['html_url'] as String?)?.trim() ??
        'https://github.com/$repoOwner/$repoName/releases/latest';
    final remoteVer = ParsedAppVersion.tryParse(tag);
    if (remoteVer == null || !remoteVer.isNewerThan(installed.parsed)) {
      return null;
    }

    final rawNotes = (json['body'] as String?) ?? '';
    final isMandatory = RegExp(
      r'\[(FORCE|إجباري)\]',
      caseSensitive: false,
    ).hasMatch(rawNotes);
    final cleanNotes = rawNotes
        .replaceAll(
          RegExp(r'\[(FORCE|إجباري)\]', caseSensitive: false),
          '',
        )
        .trim();

    final assets = (json['assets'] as List<dynamic>?)
            ?.whereType<Map<String, dynamic>>()
            .toList() ??
        const <Map<String, dynamic>>[];

    final chosen = selectBestApkAsset(assets, installed.abis);
    final directUrl = (chosen?['browser_download_url'] as String?)?.trim() ?? '';
    final apkSize = (chosen?['size'] as num?)?.toInt() ?? 0;

    return AppUpdateInfo(
      currentVersion: installed.versionName,
      latestTag: tag,
      latestVersionLabel: 'v${remoteVer.displayLabel}',
      releaseNotes: cleanNotes,
      downloadUrl: directUrl.isNotEmpty ? directUrl : htmlUrl,
      fallbackBrowserUrl: directUrl.isNotEmpty ? directUrl : htmlUrl,
      isDirectApk: directUrl.isNotEmpty,
      isMandatory: isMandatory,
      apkSizeBytes: apkSize,
    );
  }

  /// Picks the matching ABI APK asset (`arm64-v8a`, `armeabi-v7a`, `x86_64`),
  /// or falls back to universal `app-release.apk` / first `.apk` asset.
  @visibleForTesting
  static Map<String, dynamic>? selectBestApkAsset(
    List<Map<String, dynamic>> assets,
    List<String> deviceAbis,
  ) {
    final apkAssets = assets.where((a) {
      final name = (a['name'] as String?)?.toLowerCase() ?? '';
      return name.endsWith('.apk');
    }).toList();
    if (apkAssets.isEmpty) return null;

    for (final abi in deviceAbis) {
      final lowerAbi = abi.toLowerCase();
      for (final asset in apkAssets) {
        final name = (asset['name'] as String?)?.toLowerCase() ?? '';
        if (name.contains(lowerAbi)) return asset;
      }
    }

    for (final asset in apkAssets) {
      final name = (asset['name'] as String?)?.toLowerCase() ?? '';
      if (name == 'app-release.apk' || !name.contains('arm') && !name.contains('x86')) {
        return asset;
      }
    }

    return apkAssets.first;
  }

  /// Downloads the APK inside app cache while reporting progress `[0.0..1.0]`.
  Future<String> downloadApk(
    String url, {
    required void Function(double progress, int receivedBytes, int totalBytes)
        onProgress,
    bool Function()? isCancelled,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final outFile = File('${tempDir.path}/mafqood_update.apk');
    if (await outFile.exists()) {
      await outFile.delete();
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    IOSink? sink;
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.userAgentHeader, 'Mafqood-App-Updater');
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('HTTP ${response.statusCode}');
      }

      final total = response.contentLength;
      var received = 0;
      sink = outFile.openWrite();

      await for (final chunk in response) {
        if (isCancelled?.call() == true) {
          throw const _DownloadCancelledException();
        }
        sink.add(chunk);
        received += chunk.length;
        final ratio = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
        onProgress(ratio, received, total);
      }

      await sink.flush();
      await sink.close();
      sink = null;
      return outFile.path;
    } catch (_) {
      try {
        await sink?.close();
        if (await outFile.exists()) await outFile.delete();
      } catch (_) {}
      rethrow;
    } finally {
      client.close();
    }
  }

  Future<ApkInstallStatus> installApk(String filePath) async {
    if (kIsWeb || !Platform.isAndroid) return ApkInstallStatus.failed;
    try {
      final status = await _channel.invokeMethod<String>(
        'installApk',
        {'filePath': filePath},
      );
      return switch (status) {
        'launched' => ApkInstallStatus.launched,
        'needs_permission' => ApkInstallStatus.needsPermission,
        _ => ApkInstallStatus.failed,
      };
    } catch (_) {
      return ApkInstallStatus.failed;
    }
  }

  Future<bool> openInBrowser(String url) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openUrlInBrowser',
        {'url': url},
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }
}

class _DownloadCancelledException implements Exception {
  const _DownloadCancelledException();
}
