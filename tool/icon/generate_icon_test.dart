// Generates the Gymanagy launcher icon PNGs with dart:ui (no extra tools).
//
//   flutter test tool/icon/generate_icon_test.dart
//
// Concept: a neon "G" (Gymanagy) whose crossbar is a dumbbell (gym), inside
// a 12-hour schedule dial (session booking management), on the navy HUD.
// Outputs:
//   assets/icon/icon.png             full icon (iOS + legacy Android)
//   assets/icon/icon_foreground.png  adaptive-icon foreground (transparent)
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = 1024.0;
const _cyan = Color(0xFF2BE4F4);
const _cyanLight = Color(0xFF7DF6FF);
const _cyanDeep = Color(0xFF12B5D6);
const _navy = Color(0xFF070D16);

void main() {
  testWidgets('generate launcher icons', (tester) async {
    await tester.runAsync(() async {
      Directory('assets/icon').createSync(recursive: true);
      await _write('assets/icon/icon.png', (c) {
        _background(c);
        _mark(c, scale: 1.0);
      });
      await _write('assets/icon/icon_foreground.png', (c) {
        // flutter_launcher_icons adds a 16% inset; full-scale mark stays inside
        // the adaptive-icon safe zone.
        _mark(c, scale: 1.0);
      });
    });
  });
}

Future<void> _write(String path, void Function(Canvas) paint) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, _size, _size));
  paint(canvas);
  final image = await recorder.endRecording().toImage(
    _size.toInt(),
    _size.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void _background(Canvas c) {
  const rect = Rect.fromLTWH(0, 0, _size, _size);
  c.drawRect(
    rect,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.1),
        radius: 0.85,
        colors: [Color(0xFF13233A), Color(0xFF0A1422), _navy],
        stops: [0, 0.55, 1],
      ).createShader(rect),
  );
}

/// Clock dial of 12 hour ticks around the G: hourly session scheduling.
/// A few ticks glow as "booked hours".
void _scheduleDial(Canvas c) {
  const inner = 400.0;
  const booked = {1, 2, 4, 7, 8, 10};
  for (var i = 0; i < 12; i++) {
    final a = -math.pi / 2 + i * math.pi / 6;
    final dir = Offset(math.cos(a), math.sin(a));
    final major = i % 3 == 0;
    final len = major ? 46.0 : 30.0;
    final p1 = dir * inner;
    final p2 = dir * (inner + len);
    final on = booked.contains(i);
    if (on) {
      c.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = 26
          ..strokeCap = StrokeCap.round
          ..color = _cyan.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
    c.drawLine(
      p1,
      p2,
      Paint()
        ..strokeWidth = major ? 16 : 12
        ..strokeCap = StrokeCap.round
        ..color = on ? _cyanLight : _cyan.withValues(alpha: 0.28),
    );
  }
}

void _mark(Canvas c, {required double scale}) {
  c.save();
  c.translate(_size / 2, _size / 2);
  c.scale(scale);
  _scheduleDial(c);

  const r = 300.0; // G radius
  const stroke = 88.0;
  final arcRect = Rect.fromCircle(center: Offset.zero, radius: r);
  const start = -math.pi / 4; // upper right
  const sweep = -(2 * math.pi - math.pi / 4); // counter-clockwise to 3 o'clock

  final gradient = const SweepGradient(
    colors: [_cyanLight, _cyan, _cyanDeep, _cyan, _cyanLight],
  ).createShader(arcRect);

  // Glow.
  c.drawArc(
    arcRect,
    start,
    sweep,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 40
      ..strokeCap = StrokeCap.round
      ..color = _cyan.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40),
  );
  // G body.
  c.drawArc(
    arcRect,
    start,
    sweep,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = gradient,
  );
  // Inner highlight line for a neon-tube look.
  c.drawArc(
    arcRect,
    start,
    sweep,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55),
  );

  _dumbbell(c, from: 20, to: r + stroke / 2 - 6);

  c.restore();
}

/// Dumbbell forming the G crossbar, along y = 0.
void _dumbbell(Canvas c, {required double from, required double to}) {
  final glow = Paint()
    ..color = _cyan.withValues(alpha: 0.5)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
  final metal = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.white, _cyanLight, _cyanDeep],
    ).createShader(const Rect.fromLTWH(0, -120, 400, 240));

  // Bar.
  final bar = RRect.fromRectAndRadius(
    Rect.fromLTRB(from, -22, to, 22),
    const Radius.circular(22),
  );
  c.drawRRect(bar.inflate(10), glow);
  c.drawRRect(bar, metal);

  // Plates: big inner plates + small outer collars on both sides.
  final mid = (from + to) / 2;
  const gap = 118.0;
  for (final x in [mid - gap, mid + gap]) {
    final big = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, 0), width: 58, height: 200),
      const Radius.circular(18),
    );
    final outer = x < mid ? x - 50 : x + 50;
    final small = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(outer, 0), width: 36, height: 130),
      const Radius.circular(14),
    );
    for (final p in [big, small]) {
      c.drawRRect(p.inflate(8), glow);
      c.drawRRect(p, metal);
      c.drawRRect(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = _navy.withValues(alpha: 0.35),
      );
    }
  }
}
