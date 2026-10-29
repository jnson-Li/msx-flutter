import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_share_text.dart';

void main() {
  group('buildShareTextWithInviteCode', () {
    const title = '立即加入MSX\n和我一起开启财富之旅';
    const url = 'https://h5.test/register?ref=ABC';

    test('有邀请码时依次拼接宣传语、邀请码和链接', () {
      expect(
        buildShareTextWithInviteCode(
          title: title,
          codeLabel: '邀请码',
          code: 'ABC',
          url: url,
        ),
        '$title\n邀请码: ABC\n$url',
      );
    });

    test('邀请码为 null 或空字符串时不展示邀请码行', () {
      for (final code in <String?>[null, '']) {
        final text = buildShareTextWithInviteCode(
          title: title,
          codeLabel: '邀请码',
          code: code,
          url: url,
        );
        expect(text, '$title\n$url');
        expect(text.contains('邀请码'), isFalse);
      }
    });
  });

  group('buildTelegramShareText', () {
    test('多行宣传语合并为单行', () {
      expect(
        buildTelegramShareText('加入 LaunchPad\n您的数字资产启航之旅'),
        '加入 LaunchPad 您的数字资产启航之旅',
      );
    });

    test('单行宣传语保持不变', () {
      expect(buildTelegramShareText('加入 MSX'), '加入 MSX');
    });
  });
}
