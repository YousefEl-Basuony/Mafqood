import 'package:flutter/material.dart';

import '../../core/localization/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../data/services/app_update_service.dart';

/// Polished in-app OTA update prompt supporting:
/// - In-app APK download progress bar (0% -> 100%)
/// - Android Unknown-Sources permission guidance without re-downloading
/// - Browser fallback download button
class AppUpdateDialog extends StatefulWidget {
  const AppUpdateDialog({
    super.key,
    required this.info,
    required this.isArabic,
  });

  final AppUpdateInfo info;
  final bool isArabic;

  static Future<void> show(
    BuildContext context,
    AppUpdateInfo info, {
    required bool isArabic,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !info.isMandatory,
      builder: (_) => AppUpdateDialog(info: info, isArabic: isArabic),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  bool _downloading = false;
  bool _cancelled = false;
  double _progress = 0;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedApkPath;
  bool _needsInstallPermission = false;
  String? _errorText;

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  String _formatMb(int bytes) {
    if (bytes <= 0) return '0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _startUpdate() async {
    if (!widget.info.isDirectApk) {
      await _openBrowserFallback();
      return;
    }

    if (_downloadedApkPath != null) {
      await _triggerApkInstall(_downloadedApkPath!);
      return;
    }

    setState(() {
      _downloading = true;
      _cancelled = false;
      _progress = 0;
      _receivedBytes = 0;
      _totalBytes = widget.info.apkSizeBytes;
      _needsInstallPermission = false;
      _errorText = null;
    });

    try {
      final path = await AppUpdateService.instance.downloadApk(
        widget.info.downloadUrl,
        onProgress: (ratio, received, total) {
          if (!mounted) return;
          setState(() {
            _progress = ratio;
            _receivedBytes = received;
            if (total > 0) _totalBytes = total;
          });
        },
        isCancelled: () => _cancelled,
      );

      if (!mounted) return;
      setState(() {
        _downloading = false;
        _downloadedApkPath = path;
        _progress = 1.0;
      });
      await _triggerApkInstall(path);
    } catch (e) {
      if (!mounted || _cancelled) return;
      setState(() {
        _downloading = false;
        _errorText = AppStrings.tr(
          widget.isArabic,
          'تعذر تحميل التحديث مباشرة، جرّب التحميل من المتصفح.',
          'Direct download failed. Please use browser download below.',
        );
      });
    }
  }

  Future<void> _triggerApkInstall(String path) async {
    final status = await AppUpdateService.instance.installApk(path);
    if (!mounted) return;
    if (status == ApkInstallStatus.needsPermission) {
      setState(() {
        _needsInstallPermission = true;
        _errorText = null;
      });
    } else if (status == ApkInstallStatus.failed) {
      setState(() {
        _errorText = AppStrings.tr(
          widget.isArabic,
          'تعذر فتح شاشة التثبيت تلقائياً، يمكنك التحميل من المتصفح.',
          'Could not open installer. Try downloading from browser.',
        );
      });
    }
  }

  Future<void> _openBrowserFallback() async {
    await AppUpdateService.instance
        .openInBrowser(widget.info.fallbackBrowserUrl);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headingColor =
        isDark ? AppColors.textLightHeading : AppColors.textDarkPrimary;
    final mutedColor =
        isDark ? AppColors.textLightMuted : AppColors.textDarkSecondary;
    final surfaceBg = isDark ? AppColors.cardSurface : AppColors.lightSurface;
    final elevatedBg =
        isDark ? AppColors.elevatedContainer : AppColors.lightSurfaceVariant;
    final borderCol = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final info = widget.info;

    return PopScope(
      canPop: !info.isMandatory && !_downloading,
      child: AlertDialog(
        backgroundColor: surfaceBg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: borderCol),
        ),
        contentPadding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.tealTextIcon.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.tealTextIcon.withValues(alpha: 0.4),
                  ),
                ),
                child: const Icon(
                  Icons.system_update_rounded,
                  color: AppColors.tealTextIcon,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              info.isMandatory
                  ? AppStrings.tr(
                      widget.isArabic,
                      'لازم تحدّث التطبيق دلوقتي',
                      'Required Update Available',
                    )
                  : AppStrings.tr(
                      widget.isArabic,
                      'نزل تحديث جديد لمفقود!',
                      'New Mafqood Update!',
                    ),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: headingColor,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                _VersionChip(
                  label: 'v${info.currentVersion}',
                  bg: elevatedBg,
                  fg: mutedColor,
                ),
                Icon(Icons.arrow_forward_rounded, size: 16, color: mutedColor),
                _VersionChip(
                  label: info.latestVersionLabel,
                  bg: AppColors.brandTeal.withValues(alpha: 0.18),
                  fg: AppColors.tealTextIcon,
                ),
                if (info.formattedSize.isNotEmpty)
                  _VersionChip(
                    label: info.formattedSize,
                    bg: elevatedBg,
                    fg: mutedColor,
                  ),
              ],
            ),
            if (info.releaseNotes.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                constraints: const BoxConstraints(maxHeight: 130),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: elevatedBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderCol),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    info.releaseNotes,
                    style: TextStyle(
                      color: headingColor.withValues(alpha: 0.9),
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ],
            if (_downloading) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  minHeight: 8,
                  backgroundColor: elevatedBg,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.tealTextIcon,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.tr(
                      widget.isArabic,
                      'جاري التحميل... ${(_progress * 100).round()}%',
                      'Downloading... ${(_progress * 100).round()}%',
                    ),
                    style: const TextStyle(
                      color: AppColors.tealTextIcon,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  Text(
                    _totalBytes > 0
                        ? '${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)}'
                        : _formatMb(_receivedBytes),
                    style: TextStyle(color: mutedColor, fontSize: 12),
                  ),
                ],
              ),
            ],
            if (_needsInstallPermission) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.lostAmberTint.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.lostAmberTint.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  AppStrings.tr(
                    widget.isArabic,
                    'فعّل «السماح بتثبيت التطبيقات من مفقود» من الإعدادات اللي فتحت، وبعدين ارجع واضغط «تثبيت دلوقتي».',
                    'Enable "Install unknown apps" for Mafqood in Settings, then return and tap "Install Now".',
                  ),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.lostAmberText
                        : AppColors.lostAmberTint,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.deleteRoseTint,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: _downloading ? null : _startUpdate,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.tealTextIcon,
                foregroundColor: AppColors.darkContrast,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                _downloadedApkPath != null
                    ? Icons.install_mobile_rounded
                    : Icons.download_rounded,
              ),
              label: Text(
                _downloading
                    ? AppStrings.tr(
                        widget.isArabic,
                        'جاري تنزيل التحديث...',
                        'Downloading...',
                      )
                    : _downloadedApkPath != null
                        ? AppStrings.tr(
                            widget.isArabic,
                            'تثبيت دلوقتي',
                            'Install Now',
                          )
                        : AppStrings.tr(
                            widget.isArabic,
                            'حدّث دلوقتي',
                            'Update Now',
                          ),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _openBrowserFallback,
              icon: const Icon(
                Icons.open_in_browser_rounded,
                size: 17,
                color: AppColors.tealTextIcon,
              ),
              label: Text(
                AppStrings.tr(
                  widget.isArabic,
                  'لو التثبيت ما فتحش، حمّل من المتصفح',
                  'Download in Browser instead',
                ),
                style: const TextStyle(
                  color: AppColors.tealTextIcon,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (!info.isMandatory && !_downloading) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {
                      AppUpdateService.instance.dismissForSession();
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      AppStrings.tr(widget.isArabic, 'بعدين', 'Later'),
                      style: TextStyle(color: mutedColor, fontSize: 13),
                    ),
                  ),
                  Text('•', style: TextStyle(color: mutedColor)),
                  TextButton(
                    onPressed: () async {
                      await AppUpdateService.instance
                          .skipReleaseTag(info.latestTag);
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: Text(
                      AppStrings.tr(
                        widget.isArabic,
                        'تجاهل النسخة دي',
                        'Skip this version',
                      ),
                      style: TextStyle(color: mutedColor, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VersionChip extends StatelessWidget {
  const _VersionChip({
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}
