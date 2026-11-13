import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_share_text.dart';

void main() {
  group('buildShareInviteCodeLine', () {
    test('中文环境下生成全角冒号加空格邀请码单行', () {
      expect(
        buildShareInviteCodeLine(codeLabel: '邀请码', code: 'ABC', isZh: true),
        '邀请码： ABC',
      );
    });

    test('非中文环境下生成半角冒号加空格邀请码单行', () {
      expect(
        buildShareInviteCodeLine(
            codeLabel: 'Referral Code', code: 'ABC', isZh: false),
        'Referral Code: ABC',
      );
    });
  });

  group('buildShareTextWithInviteCode', () {
    const title = '立即加入MSX\n和我一起开启财富之旅';
    const url = 'https://h5.test/register?ref=ABC';

    test('中文环境下有邀请码时依次拼接宣传语、全角冒号邀请码和链接', () {
      expect(
        buildShareTextWithInviteCode(
          title: title,
          codeLabel: '邀请码',
          code: 'ABC',
          url: url,
          isZh: true,
        ),
        '$title\n邀请码： ABC\n$url',
      );
    });

    test('非中文环境下有邀请码时依次拼接宣传语、半角冒号邀请码和链接', () {
      expect(
        buildShareTextWithInviteCode(
          title: title,
          codeLabel: 'Referral Code',
          code: 'ABC',
          url: url,
          isZh: false,
        ),
        '$title\nReferral Code: ABC\n$url',
      );
    });

    test('邀请码为 null 或空字符串时不展示邀请码行', () {
      for (final code in <String?>[null, '']) {
        final text = buildShareTextWithInviteCode(
          title: title,
          codeLabel: '邀请码',
          code: code,
          url: url,
          isZh: true,
        );
        expect(text, '$title\n$url');
        expect(text.contains('邀请码'), isFalse);
      }
    });
  });

  group('buildTelegramShareTextWithInviteCode', () {
    const title = '立即加入MSX\n和我一起开启财富之旅';

    test('中文环境下有邀请码时包含宣传语与全角冒号邀请码行', () {
      expect(
        buildTelegramShareTextWithInviteCode(
          title: title,
          codeLabel: '邀请码',
          code: 'ABC',
          isZh: true,
        ),
        '$title\n邀请码： ABC',
      );
    });

    test('邀请码为空时仅返回宣传语并保留换行', () {
      expect(
        buildTelegramShareTextWithInviteCode(
          title: title,
          codeLabel: '邀请码',
          code: null,
          isZh: true,
        ),
        title,
      );
    });
  });

  group('buildTelegramShareText', () {
    test('宣传语保持换行', () {
      expect(
        buildTelegramShareText('加入 LaunchPad\n您的数字资产启航之旅'),
        '加入 LaunchPad\n您的数字资产启航之旅',
      );
    });
  });

  group('buildNewsPointShareText', () {
    const testUrl = 'https://test.msxzcun.click/zh-CN/news-details/123';

    test('中文环境下生成「前往MSX， 发现更多精彩内容」换行接文章URL', () {
      expect(
        buildNewsPointShareText(url: testUrl, isZh: true),
        '前往MSX， 发现更多精彩内容\n$testUrl',
      );
    });

    test('非中文环境下生成英文默认宣传语', () {
      expect(
        buildNewsPointShareText(url: testUrl, isZh: false),
        'Go to MSX and discover more exciting content\n$testUrl',
      );
    });

    test('传入自定义宣传语时优先使用', () {
      expect(
        buildNewsPointShareText(
          url: testUrl,
          slogan: '重磅独家分析',
          isZh: true,
        ),
        '重磅独家分析\n$testUrl',
      );
    });

    test('文章 URL 为空时仅返回宣传语', () {
      expect(
        buildNewsPointShareText(url: '', isZh: true),
        '前往MSX， 发现更多精彩内容',
      );
    });
  });
}
