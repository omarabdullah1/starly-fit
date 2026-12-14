import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'hud_common.dart';
import 'hud_scaffold.dart';
import 'neon_button.dart';

/// Full-screen QR scanner with torch toggle and manual code fallback.
class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key, required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _ctrl = MobileScannerController();
  bool _handled = false;
  bool _torch = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final raw = b.rawValue?.trim();
      if (raw != null && raw.isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop(raw);
        return;
      }
    }
  }

  Future<void> _enterManually() async {
    final c = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('ENTER QR CODE', style: AppTypography.hudTitle),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'gymics://...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(
            onPressed: () => Navigator.pop(context, c.text.trim()),
            child: const Text('USE CODE'),
          ),
        ],
      ),
    );
    c.dispose();
    if (value != null && value.isNotEmpty && mounted) {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return HudScaffold(
      title: widget.title,
      actions: [
        IconButton(
          tooltip: 'Flashlight',
          onPressed: () {
            _ctrl.toggleTorch();
            setState(() => _torch = !_torch);
          },
          icon: Icon(
            _torch ? Icons.flash_on_rounded : Icons.flash_off_rounded,
            color: AppColors.primary,
          ),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 6.h, 20.w, 12.h),
            child: Text(widget.hint, style: AppTypography.subtitle, textAlign: TextAlign.center),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18.r),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _ctrl,
                      onDetect: _onDetect,
                      errorBuilder: (context, error) => Center(
                        child: Padding(
                          padding: EdgeInsets.all(24.r),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.videocam_off_rounded,
                                size: 42,
                                color: AppColors.textSecondary,
                              ),
                              SizedBox(height: 10.h),
                              Text(
                                kIsWeb
                                    ? 'Camera unavailable in browser. Use "Enter Code Manually" below.'
                                    : 'Camera unavailable (${error.errorCode.name}). Use manual code below.',
                                style: AppTypography.caption,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 220.r,
                        height: 220.r,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(color: AppColors.primary, width: 2.5),
                          boxShadow: const [BoxShadow(color: AppColors.glow, blurRadius: 24)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 28.h),
            child: NeonButton(
              label: 'Enter Code Manually',
              icon: Icons.keyboard_rounded,
              variant: NeonVariant.ghost,
              onPressed: _enterManually,
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the QR scanner screen and returns the scanned string (or null).
Future<String?> scanQrCode(
  BuildContext context, {
  String title = 'Scan QR',
  String hint = 'Point the camera at the QR code.',
}) => Navigator.of(context).push<String>(
  MaterialPageRoute(
    builder: (_) => QrScannerScreen(title: title, hint: hint),
  ),
);

/// Displays a QR dialog with optional copyable payload.
Future<void> showQrDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  required Widget qrWidget,
  String? copyValue,
}) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(title.toUpperCase(), style: AppTypography.hudTitle),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.all(14.r),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: qrWidget,
        ),
        SizedBox(height: 12.h),
        Text(subtitle, style: AppTypography.caption, textAlign: TextAlign.center),
        if (copyValue != null && copyValue.isNotEmpty) ...[
          SizedBox(height: 10.h),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: copyValue));
              showHudSnack(context, 'QR code copied');
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('COPY CODE'),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('CLOSE')),
    ],
  ),
);
