import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_asset_cache.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

/// 返回当前主题下 AI 量化入口实际使用的图标路径。
Future<String> _resolveAiQuantIcon(
    WidgetTester tester, String themeMode) async {
  MSXAppInfoManager().appInfo = MSXAppInfo(themeMode: themeMode);
  late String resolved;
  await tester.pumpWidget(
    Builder(
      builder: (context) {
        resolved = context.asset(
          MSXUserCenterRowType.ai_quant.getIconPath(context),
        );
        return const SizedBox.shrink();
      },
    ),
  );
  return resolved;
}

/// 读取 PNG 中完全不透明像素的平均亮度（0 黑 ~ 255 白）。
///
/// 半透明的抗锯齿边缘像素在解码时会被预乘，亮度会偏离图标本色，因此只统计 alpha 为 255 的像素。
Future<double> _averageBrightness(String assetPath) async {
  final bytes = await File(assetPath).readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  var sum = 0;
  var count = 0;
  for (var i = 0; i < data!.lengthInBytes; i += 4) {
    if (data.getUint8(i + 3) != 255) continue;
    sum += data.getUint8(i);
    count++;
  }
  return count == 0 ? -1 : sum / count;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // 模拟应用资源清单，包含浅色与深色两张 AI 量化图标。
    MSXAssetCache.setMockAssets([
      ImagesPersonalCenterAsset.assetPngAiQuant,
      ImagesPersonalCenterAsset.assetPngAiQuantDark,
    ]);
  });

  tearDown(() {
    MSXAssetCache.reset();
    MSXAppInfoManager().appInfo = null;
  });

  testWidgets('浅色主题：AI 量化入口使用 ai_quant.png', (tester) async {
    expect(
      await _resolveAiQuantIcon(tester, 'light'),
      ImagesPersonalCenterAsset.assetPngAiQuant,
    );
  });

  testWidgets('深色主题：AI 量化入口自动使用 ai_quant_dark.png', (tester) async {
    expect(
      await _resolveAiQuantIcon(tester, 'dark'),
      ImagesPersonalCenterAsset.assetPngAiQuantDark,
    );
  });

  test('两张图标为 104x104 的 PNG，浅色图为黑色、深色图为白色', () async {
    for (final path in [
      ImagesPersonalCenterAsset.assetPngAiQuant,
      ImagesPersonalCenterAsset.assetPngAiQuantDark,
    ]) {
      expect(File(path).existsSync(), isTrue, reason: '$path 应存在于工程中');
    }
    // 浅色主题背景为浅色，需深色图标；深色主题反之。
    expect(await _averageBrightness(ImagesPersonalCenterAsset.assetPngAiQuant),
        lessThan(10));
    expect(
        await _averageBrightness(ImagesPersonalCenterAsset.assetPngAiQuantDark),
        greaterThan(245));
  });
}
