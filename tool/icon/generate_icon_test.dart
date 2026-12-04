// Generates the GYMICS launcher icon PNGs with dart:ui (no extra tools).
//
//   flutter test tool/icon/generate_icon_test.dart
//
// Concept: obsidian charcoal backdrop with diagonal metallic sheen + glowing
// amber-gold & white GYMICS dumbbell crest inside a 12-hour dial.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = 1024.0;
const _gold = Color(0xFFFFB800);
const _goldLight = Color(0xFFFFE066);
const _goldDeep = Color(0xFFD48800);
const _obsidian = Color(0xFF0A0A0C);

void main() {
  testWidgets('generate launcher icons', (tester) async {
    await tester.runAsync(() async {
      Directory('assets/icon').createSync(recursive: true);
      await _write('assets/icon/icon.png', (c) {
        _background(c);
        _mark(c, scale: 1.0);
      });
      await _write('assets/icon/icon_foreground.png', (c) {
        _mark(c, scale: 1.0);
      });
    });
  });
}

Future<void> _write(String path, void Function(Canvas) paint) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, _size, _size));
  paint(canvas);
  final image = await recorder.endRecording().toImage(_size.toInt(), _size.toInt());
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
        radius: 0.9,
        colors: [Color(0xFF1F1F25), Color(0xFF121216), _obsidian],
        stops: [0, 0.55, 1],
      ).createShader(rect),
  );
  // Subtle diagonal gold corner accents like the GYMICS banner.
  final glow = Paint()
    ..strokeWidth = 14
    ..color = _gold.withValues(alpha: 0.35)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18);
  final edge = Paint()
    ..strokeWidth = 5
    ..color = _goldLight;
  c.drawLine(const Offset(0, 260), const Offset(260, 0), glow);
  c.drawLine(const Offset(0, 260), const Offset(260, 0), edge);
  c.drawLine(const Offset(764, _size), const Offset(_size, 764), glow);
  c.drawLine(const Offset(764, _size), const Offset(_size, 764), edge);
}

void _scheduleDial(Canvas c) {
  const inner = 395.0;
  const booked = {1, 2, 4, 7, 8, 10};
  for (var i = 0; i < 12; i++) {
    final a = -math.pi / 2 + i * math.pi / 6;
    final dir = Offset(math.cos(a), math.sin(a));
    final major = i % 3 == 0;
    final len = major ? 44.0 : 28.0;
    final p1 = dir * inner;
    final p2 = dir * (inner + len);
    final on = booked.contains(i);
    if (on) {
      c.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = 24
          ..strokeCap = StrokeCap.round
          ..color = _gold.withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      );
    }
    c.drawLine(
      p1,
      p2,
      Paint()
        ..strokeWidth = major ? 16 : 11
        ..strokeCap = StrokeCap.round
        ..color = on ? _goldLight : _gold.withValues(alpha: 0.25),
    );
  }
}

void _mark(Canvas c, {required double scale}) {
  c.save();
  c.translate(_size / 2, _size / 2);
  c.scale(scale);
  _scheduleDial(c);

  // Bold geometric "G" ring in white/gold + centered gold dumbbell bar.
  const radius = 215.0;
  const stroke = 72.0;
  final arcRect = Rect.fromCircle(center: Offset.zero, radius: radius);
  final gPath = Path()..addArc(arcRect, -math.pi * 0.18, math.pi * 1.62);

  Paint tube(double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  c.drawPath(
    gPath,
    tube(stroke + 30)
      ..color = _gold.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 32),
  );
  c.drawPath(
    gPath,
    tube(stroke)
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, Color(0xFFE0E0E8)],
      ).createShader(arcRect),
  );

  // Gold horizontal G crossbar extending into the dumbbell.
  _dumbbell(c, from: -160, to: 225);

  c.restore();
}

void _dumbbell(Canvas c, {required double from, required double to}) {
  final glow = Paint()
    ..color = _gold.withValues(alpha: 0.55)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 26);
  final metal = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_goldLight, _gold, _goldDeep],
    ).createShader(const Rect.fromLTWH(-200, -120, 460, 240));

  final bar = RRect.fromRectAndRadius(
    Rect.fromLTRB(from, -24, to, 24),
    const Radius.circular(22),
  );
  c.drawRRect(bar.inflate(10), glow);
  c.drawRRect(bar, metal);

  for (final x in [from + 54, to - 54]) {
    final big = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, 0), width: 54, height: 176),
      const Radius.circular(16),
    );
    final outer = x < 0 ? x - 44 : x + 44;
    final small = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(outer, 0), width: 34, height: 112),
      const Radius.circular(12),
    );
    for (final p in [big, small]) {
      c.drawRRect(p.inflate(8), glow);
      c.drawRRect(p, metal);
      c.drawRRect(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = _obsidian.withValues(alpha: 0.45),
      );
    }
  }
}
