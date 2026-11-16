import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _resourceRoot = 'android/app/src/main/res';
const _iosIcon =
    'ios/MSX/Assets.xcassets/AppIcon.appiconset/App-Icon-1024x1024.png';

// 比较实际资源中 Logo 的占比；仅看 PNG 尺寸无法发现自适应图层裁切后的放大。
Future<double> _logoWidthFraction(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  final frame = await codec.getNextFrame();
  final image = frame.image;
  try {
    final pixels =
        (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var left = image.width;
    var right = -1;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final offset = (y * image.width + x) * 4;
        if (pixels.getUint8(offset) > 200 &&
            pixels.getUint8(offset + 1) > 200 &&
            pixels.getUint8(offset + 2) > 200 &&
            pixels.getUint8(offset + 3) > 200) {
          if (x < left) left = x;
          if (x > right) right = x;
        }
      }
    }
    expect(right, greaterThanOrEqualTo(left), reason: '图标应包含白色品牌 Logo');
    return (right - left + 1) / image.width;
  } finally {
    image.dispose();
    codec.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final name in ['ic_launcher', 'ic_launcher_round']) {
    test('$name adaptive viewport keeps the iOS logo proportion', () async {
      final xml =
          File('$_resourceRoot/mipmap-anydpi-v26/$name.xml').readAsStringSync();
      expect(
          xml,
          contains(
              '<background android:drawable="@color/ic_launcher_background"'));
      final foreground =
          RegExp(r'<foreground>([\s\S]*?)</foreground>').firstMatch(xml);
      expect(foreground, isNotNull, reason: '完整母版需放入带留白的前景，不能铺满 108dp 背景后被裁切');
      final inset = RegExp(r'android:inset="([\d.]+)%"')
          .firstMatch(foreground!.group(1)!);
      expect(inset, isNotNull, reason: '使用相对留白以适应不同桌面图标尺寸');
      expect(foreground.group(1),
          contains('android:drawable="@mipmap/ic_launcher_background"'));

      final padding = double.parse(inset!.group(1)!) / 100;
      final iosFraction = await _logoWidthFraction(_iosIcon);
      for (final density in ['mdpi', 'hdpi', 'xhdpi', 'xxhdpi', 'xxxhdpi']) {
        final base = '$_resourceRoot/mipmap-$density';
        final adaptive = File('$base/ic_launcher_background.png').existsSync()
            ? '$base/ic_launcher_background.png'
            : '$base/ic_launcher_background.webp';
        final sourceFraction = await _logoWidthFraction(adaptive);
        // Android 图层 108dp，静态可见窗口 72dp；留白后窗口内比例应与 iOS 一致。
        final visibleFraction = sourceFraction * (1 - 2 * padding) * 108 / 72;
        expect(visibleFraction, closeTo(iosFraction, 0.025),
            reason: '$density 自适应图标不应比 iOS Logo 放大');
        final legacy = File('$base/$name.png').existsSync()
            ? '$base/$name.png'
            : '$base/$name.webp';
        expect(await _logoWidthFraction(legacy), closeTo(iosFraction, 0.035),
            reason: '$density 旧版图标应继续沿用 iOS 完整母版比例');
      }
    });
  }
}
