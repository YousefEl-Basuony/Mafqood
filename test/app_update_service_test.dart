import 'package:flutter_test/flutter_test.dart';
import 'package:mafqood/data/services/app_update_service.dart';

void main() {
  test('ParsedAppVersion parses tags and compares semantic & build numbers', () {
    final current = ParsedAppVersion.tryParse('1.0.0+1')!;
    expect(ParsedAppVersion.tryParse('v1.0.1')!.isNewerThan(current), isTrue);
    expect(ParsedAppVersion.tryParse('v1.0.0+2')!.isNewerThan(current), isTrue);
    expect(ParsedAppVersion.tryParse('v1.0.0')!.isNewerThan(current), isFalse);
    expect(ParsedAppVersion.tryParse('v0.9.9')!.isNewerThan(current), isFalse);
  });

  test('selectBestApkAsset prefers matching device ABI over universal APK', () {
    final assets = [
      {
        'name': 'app-release.apk',
        'browser_download_url': 'https://example.com/app-release.apk',
        'size': 60000000,
      },
      {
        'name': 'app-arm64-v8a-release.apk',
        'browser_download_url': 'https://example.com/arm64.apk',
        'size': 23000000,
      },
      {
        'name': 'app-armeabi-v7a-release.apk',
        'browser_download_url': 'https://example.com/armv7.apk',
        'size': 21000000,
      },
    ];

    final arm64 = AppUpdateService.selectBestApkAsset(
      assets,
      ['arm64-v8a', 'armeabi-v7a'],
    );
    expect(arm64?['name'], 'app-arm64-v8a-release.apk');

    final fallbackUniversal = AppUpdateService.selectBestApkAsset(
      assets,
      ['mips64'],
    );
    expect(fallbackUniversal?['name'], 'app-release.apk');
  });

  test('parseGitHubRelease detects [FORCE] tag and cleans release notes', () {
    const installed = InstalledAppInfo(
      versionName: '1.0.0',
      buildNumber: 1,
      abis: ['arm64-v8a'],
    );
    final json = {
      'tag_name': 'v1.1.0+2',
      'html_url': 'https://github.com/YousefEl-Basuony/Mafqood/releases/tag/v1.1.0',
      'draft': false,
      'prerelease': false,
      'body': '[FORCE] تحسينات مهمة في التطابقات والشات',
      'assets': [
        {
          'name': 'app-arm64-v8a-release.apk',
          'browser_download_url': 'https://example.com/arm64.apk',
          'size': 24000000,
        },
      ],
    };

    final info = AppUpdateService.parseGitHubRelease(json, installed);
    expect(info, isNotNull);
    expect(info!.isMandatory, isTrue);
    expect(info.isDirectApk, isTrue);
    expect(info.releaseNotes, 'تحسينات مهمة في التطابقات والشات');
    expect(info.latestVersionLabel, 'v1.1.0');
  });
}
