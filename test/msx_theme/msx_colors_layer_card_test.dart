import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

void main() {
  group('MSXColors.layerCard 卡片背景令牌', () {
    test('深色主题卡片背景使用 gray14，与此前的 gray13 区分', () {
      final dark = MSXColors.dark();

      expect(dark.layerCard, MSXJCBaseColor.gray14);
      expect(dark.layerCard.toARGB32(), 0xFF222429);
      // 回归保护：不能再回到旧值 gray13，否则卡片会与分割线、下拉选中背景同色。
      expect(dark.layerCard, isNot(MSXJCBaseColor.gray13));
    });

    test('深色主题卡片背景与弹窗背景一致，且仍可与分割线、下拉选中背景区分', () {
      final dark = MSXColors.dark();

      expect(dark.layerCard, dark.layerModel);
      expect(dark.layerCard, isNot(dark.borderSubtle));
      expect(dark.layerCard, isNot(dark.layerDropdown));
    });

    test('浅色主题卡片背景保持 gray2 不受深色调整影响', () {
      final light = MSXColors.light();

      expect(light.layerCard, MSXJCBaseColor.gray2);
      expect(light.layerCard.toARGB32(), 0xFFF7F8FA);
    });

    test('深浅色卡片背景互不相同，切换主题时能得到各自的令牌', () {
      expect(MSXColors.dark().layerCard, isNot(MSXColors.light().layerCard));
    });
  });
}
