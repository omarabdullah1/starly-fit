import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../../features/auth/data/models/user_role.dart';
import '../theme/app_colors.dart';

/// Avatar standing on a glowing holo-platform.
///
/// If a 3D model exists at `assets/avatars/male.glb` / `female.glb`
/// (e.g. exported from any avatar creator as GLB), it is rendered in 3D with
/// orbit controls. Otherwise an animated holographic silhouette is drawn.
class AvatarStage extends StatelessWidget {
  const AvatarStage({super.key, required this.gender, this.height = 280, this.interactive = true});

  final Gender gender;
  final double height;
  final bool interactive;

  static Set<String>? _assets;

  static Future<String?> _modelFor(Gender g) async {
    _assets ??= (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets().toSet();
    final path = 'assets/avatars/${g.key}.glb';
    return _assets!.contains(path) ? path : null;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(left: 0, right: 0, bottom: 0, child: _HoloPlatform(width: height * 0.72)),
          Positioned.fill(
            bottom: height * 0.06,
            child: FutureBuilder<String?>(
              future: _modelFor(gender),
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox.shrink();
                }
                final src = snap.data;
                if (src == null) return HoloAvatar(gender: gender);
                return ModelViewer(
                  key: ValueKey(src),
                  src: src,
                  alt: '${gender.label} avatar',
                  backgroundColor: Colors.transparent,
                  autoRotate: true,
                  autoRotateDelay: 0,
                  rotationPerSecond: '18deg',
                  autoPlay: true,
                  cameraControls: interactive,
                  disableZoom: true,
                  disablePan: true,
                  cameraOrbit: '0deg 80deg auto',
                  minCameraOrbit: 'auto 68deg auto',
                  maxCameraOrbit: 'auto 88deg auto',
                  fieldOfView: '28deg',
                  exposure: 1.15,
                  shadowIntensity: 0.45,
                  shadowSoftness: 0.8,
                  interactionPrompt: InteractionPrompt.none,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Glowing ellipse platform with an expanding pulse ring.
class _HoloPlatform extends StatefulWidget {
  const _HoloPlatform({required this.width});

  final double width;

  @override
  State<_HoloPlatform> createState() => _HoloPlatformState();
}

class _HoloPlatformState extends State<_HoloPlatform> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: widget.width,
        height: widget.width * 0.28,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) => CustomPaint(painter: _PlatformPainter(_ctrl.value)),
        ),
      ),
    );
  }
}

class _PlatformPainter extends CustomPainter {
  _PlatformPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;

    // Soft floor light.
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.35),
            AppColors.primary.withValues(alpha: 0.0),
          ],
        ).createShader(rect),
    );

    // Disc.
    final disc = Rect.fromCenter(
      center: center,
      width: size.width * 0.86,
      height: size.height * 0.62,
    );
    canvas.drawOval(disc, Paint()..color = AppColors.backgroundRaised.withValues(alpha: 0.9));
    canvas.drawOval(
      disc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = AppColors.primary.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawOval(
      disc,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AppColors.primary,
    );

    // Expanding pulse ring.
    final pulse = Rect.fromCenter(
      center: center,
      width: disc.width * (0.4 + 0.6 * t),
      height: disc.height * (0.4 + 0.6 * t),
    );
    canvas.drawOval(
      pulse,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.primary.withValues(alpha: (1 - t) * 0.7),
    );
  }

  @override
  bool shouldRepaint(covariant _PlatformPainter old) => old.t != t;
}

/// Animated holographic figure (male / female) used when no GLB is bundled.
class HoloAvatar extends StatefulWidget {
  const HoloAvatar({super.key, required this.gender});

  final Gender gender;

  @override
  State<HoloAvatar> createState() => _HoloAvatarState();
}

class _HoloAvatarState extends State<HoloAvatar> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${widget.gender.label} avatar',
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) => CustomPaint(
          painter: _FigurePainter(t: _ctrl.value, female: widget.gender == Gender.female),
        ),
      ),
    );
  }
}

class _FigurePainter extends CustomPainter {
  _FigurePainter({required this.t, required this.female});

  final double t;
  final bool female;

  @override
  void paint(Canvas canvas, Size size) {
    // Normalized 100 x 220 figure, fitted & centered.
    const w = 100.0;
    const h = 220.0;
    final scale = math.min(size.width / w, size.height / h) * 0.96;
    final breathe = math.sin(t * 2 * math.pi) * 0.006;
    canvas.save();
    canvas.translate((size.width - w * scale) / 2, size.height - h * scale);
    canvas.scale(scale, scale * (1 + breathe));

    final bounds = const Rect.fromLTWH(0, 0, w, h);
    final fill = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF2A3E55), Color(0xFF142233), Color(0xFF0D1825)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(bounds);
    final halo = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    canvas.saveLayer(bounds.inflate(10), Paint());
    _drawFigure(canvas, halo, haloPass: true);
    _drawFigure(canvas, fill, haloPass: false);

    // Moving scan band, only over the figure pixels.
    final y = h * ((t * 1.4) % 1.2) - 20;
    canvas.drawRect(
      Rect.fromLTWH(-10, y, w + 20, 16),
      Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0),
            AppColors.primary.withValues(alpha: 0.45),
            AppColors.primary.withValues(alpha: 0),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, y, w, 16)),
    );
    canvas.restore();

    // Chest emblem.
    canvas.drawCircle(
      Offset(50, female ? 66 : 64),
      2.2,
      Paint()
        ..color = AppColors.primary
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.restore();
  }

  void _drawFigure(Canvas canvas, Paint paint, {required bool haloPass}) {
    final grow = haloPass ? 2.6 : 0.0;
    final limb = Paint()
      ..shader = paint.shader
      ..color = paint.color
      ..maskFilter = paint.maskFilter
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final shoulderL = female ? 30.0 : 25.0;
    final shoulderR = 100 - shoulderL;
    final waistL = female ? 37.0 : 32.0;
    final hipL = female ? 29.0 : 31.0;

    // Hair (behind head) for the female figure.
    if (female) {
      final hair = Path()
        ..moveTo(37, 20)
        ..quadraticBezierTo(36, 4, 50, 5)
        ..quadraticBezierTo(64, 4, 63, 20)
        ..quadraticBezierTo(67, 40, 62, 50)
        ..lineTo(38, 50)
        ..quadraticBezierTo(33, 40, 37, 20)
        ..close();
      canvas.drawPath(haloPass ? hair.shift(Offset.zero) : hair, paint);
    }

    // Head.
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 22), width: 21 + grow, height: 26 + grow),
      paint,
    );
    // Neck.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(45.5 - grow / 2, 32, 54.5 + grow / 2, 44),
        const Radius.circular(3),
      ),
      paint,
    );

    // Arms.
    limb.strokeWidth = (female ? 7.5 : 9) + grow;
    for (final side in [-1.0, 1.0]) {
      final sx = side < 0 ? shoulderL + 3 : shoulderR - 3;
      final arm = Path()
        ..moveTo(sx, 52)
        ..quadraticBezierTo(sx + side * 5, 80, sx + side * 4, 110);
      canvas.drawPath(arm, limb);
      canvas.drawCircle(Offset(sx + side * 4, 114), 4.6 + grow / 2, paint);
    }

    // Torso.
    final torso = Path()
      ..moveTo(shoulderL - grow, 50)
      ..quadraticBezierTo(50, 40 - grow, shoulderR + grow, 50)
      ..quadraticBezierTo(shoulderR + 3 + grow, 58, 100 - waistL + grow, 100)
      ..lineTo(100 - hipL + grow, 120)
      ..lineTo(hipL - grow, 120)
      ..lineTo(waistL - grow, 100)
      ..quadraticBezierTo(shoulderL - 3 - grow, 58, shoulderL - grow, 50)
      ..close();
    canvas.drawPath(torso, paint);

    // Legs.
    limb.strokeWidth = (female ? 11 : 12.5) + grow;
    for (final side in [-1.0, 1.0]) {
      final x = 50 + side * (female ? 9.5 : 10);
      final leg = Path()
        ..moveTo(x, 118)
        ..quadraticBezierTo(x + side * 1.5, 165, x + side * 1, 204);
      canvas.drawPath(leg, limb);
      // Shoes.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x + side * 2, 211), width: 15 + grow, height: 8 + grow),
          const Radius.circular(4),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FigurePainter old) => old.t != t || old.female != female;
}
