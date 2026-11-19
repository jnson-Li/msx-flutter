import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_logo_name.dart';
import 'package:msx/main.dart';

void main() {
  for (final size in [const Size(393, 852), const Size(430, 932)]) {
    testWidgets('startup logo visible bounds centered at $size',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: const SplashAnimeWidget(),
      ));
      await tester.runAsync(() => const SvgAssetLoader(
            ImagesLogoAsset.assetSvgMsxUserAppLogoNameDark,
          ).loadBytes(null));
      await tester.pumpAndSettle();

      // 检查实际渲染的白色 Logo 像素边界，而非仅验证透明图片的 Widget 中心。
      // 两种屏幕尺寸都应使整组图标和文字居中，不依赖屏幕宽度偏移补偿。
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image =
          (await tester.runAsync(() => boundary.toImage(pixelRatio: 1)))!;
      final bytes = (await tester.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
      var left = image.width;
      var right = -1;
      var top = image.height;
      var bottom = -1;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < image.width; x++) {
          final offset = (y * image.width + x) * 4;
          if (bytes.getUint8(offset) > 200 &&
              bytes.getUint8(offset + 1) > 200 &&
              bytes.getUint8(offset + 2) > 200 &&
              bytes.getUint8(offset + 3) > 200) {
            if (x < left) left = x;
            if (x > right) right = x;
            if (y < top) top = y;
            if (y > bottom) bottom = y;
          }
        }
      }
      image.dispose();
      expect(right, greaterThan(left));
      expect((left + right + 1) / 2, closeTo(size.width / 2, 1));
      expect((top + bottom + 1) / 2, closeTo(size.height / 2, 1));
      await tester.pumpWidget(const SizedBox.shrink());
    });

    for (final darkBackground in [false, true]) {
      testWidgets('SVG logo variant $darkBackground stays centered at $size',
          (tester) async {
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final asset = darkBackground
            ? ImagesLogoAsset.assetSvgMsxUserAppLogoNameDark
            : ImagesLogoAsset.assetSvgMsxUserAppLogoName;
        await tester.runAsync(() => SvgAssetLoader(asset).loadBytes(null));
        final key = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(
          key: key,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            home: ColoredBox(
              color: darkBackground ? Colors.black : Colors.white,
              child: Center(
                child: MSXAppLogoName(darkBackground: darkBackground),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final svg = tester.widget<SvgPicture>(find.byType(SvgPicture));
        expect((svg.bytesLoader as SvgAssetLoader).assetName, asset);
        final renderedSize = tester.getSize(find.byType(SvgPicture));
        expect(renderedSize.width, closeTo(MSXAppLogoName.width, 0.001));
        expect(renderedSize.height, closeTo(MSXAppLogoName.height, 0.001));

        // 两套 SVG 都按实际着色像素验证整组图标和文字居中，避免只居中空白画布。
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image =
            (await tester.runAsync(() => boundary.toImage(pixelRatio: 1)))!;
        final bytes = (await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.rawRgba)))!;
        var left = image.width;
        var right = -1;
        var top = image.height;
        var bottom = -1;
        for (var y = 0; y < image.height; y++) {
          for (var x = 0; x < image.width; x++) {
            final offset = (y * image.width + x) * 4;
            final r = bytes.getUint8(offset);
            final g = bytes.getUint8(offset + 1);
            final b = bytes.getUint8(offset + 2);
            final isLogo = darkBackground
                ? r > 200 && g > 200 && b > 200
                : r < 80 && g < 80 && b < 80;
            if (isLogo && bytes.getUint8(offset + 3) > 200) {
              if (x < left) left = x;
              if (x > right) right = x;
              if (y < top) top = y;
              if (y > bottom) bottom = y;
            }
          }
        }
        image.dispose();
        expect(right, greaterThan(left));
        expect((left + right + 1) / 2, closeTo(size.width / 2, 1));
        expect((top + bottom + 1) / 2, closeTo(size.height / 2, 1));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
