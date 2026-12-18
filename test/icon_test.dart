import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Draws the bitmap launcher icons. Skipped unless asked for:
/// `ICONS=1 flutter test test/icon_test.dart`
void main() {
  test('render launcher icons', () async {
    Future<void> draw(String path, int size) async {
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder)..scale(size / 72);
      final white = Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5;
      canvas
        ..drawRect(
          const Rect.fromLTWH(0, 0, 72, 72),
          Paint()..color = const Color(0xFF2B5FD0),
        )
        // The visible 72 units of the 108-unit adaptive icon.
        ..translate(-18, -18)
        ..drawPath(
          Path()
            ..moveTo(38, 108)
            ..lineTo(38, 42)
            ..lineTo(75, 42),
          white,
        )
        ..drawLine(
          const Offset(28, 52),
          const Offset(48, 32),
          white
            ..strokeWidth = 7
            ..strokeCap = StrokeCap.round,
        )
        ..drawCircle(
          const Offset(75, 42),
          11,
          Paint()..color = const Color(0xFFFFC62E),
        );
      final image = await recorder.endRecording().toImage(size, size);
      final png = await image.toByteData(format: ImageByteFormat.png);
      await File(path).writeAsBytes(png!.buffer.asUint8List());
    }

    const densities = {
      'mdpi': 48,
      'hdpi': 72,
      'xhdpi': 96,
      'xxhdpi': 144,
      'xxxhdpi': 192,
    };
    for (final MapEntry(key: name, value: size) in densities.entries) {
      await draw('android/app/src/main/res/mipmap-$name/ic_launcher.png', size);
    }
    final ios = Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset');
    final pattern = RegExp(r'Icon-App-([\d.]+)x[\d.]+@(\d)x\.png$');
    for (final file in ios.listSync()) {
      final m = pattern.firstMatch(file.path);
      if (m == null) continue;
      final points = double.parse(m[1]!) * int.parse(m[2]!);
      await draw(file.path, points.round());
    }
  }, skip: Platform.environment['ICONS'] == null);
}
