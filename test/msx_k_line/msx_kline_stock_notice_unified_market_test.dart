import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_stock_notice_banner.dart';

void main() {
  group('休市提醒全市场统一支持与 HTML 正文归一化测试', () {
    test('所有 MSXKlineMarketType 枚举均支持拉取并展示休市提醒（不再区分 RWA 与加密货币）', () async {
      final requestedTypes = <MSXKlineMarketType>[];
      final repo = MSXKlineStockNoticeRepository(
        fetcher: () async => <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 100,
            'status': 1,
            'title': '全市场统一休市提醒标题',
            'content': '全市场统一休市提醒详细正文',
          },
        ],
      );

      for (final type in MSXKlineMarketType.values) {
        expect(MSXKlineStockNoticeRepository.supportsMarketType(type), isTrue);
        final item = await repo.fetchActiveNotice(
          marketType: type,
          languageCode: 'zh-CN',
        );
        expect(item, isNotNull);
        expect(item!.displayTitle, '全市场统一休市提醒标题');
        expect(item.displayContent, '全市场统一休市提醒详细正文');
        requestedTypes.add(type);
      }

      expect(requestedTypes.length, MSXKlineMarketType.values.length);
    });

    test('normalizeStockNoticeContent 正确处理 HTML 列表、换行、实体编码及多余空行', () {
      const rawHtml = '''
<!DOCTYPE html>
<html>
<head><title>Ignored</title></head>
<body>
  <h3>尊敬的用户：</h3>
  <p>根据相关交易所假期休市安排及平台规则，现通知如下：</p>
  <ul>
    <li>常规交易：22:30 - 次日 05:00</li>
    <li>盘前交易：17:00 - 22:30</li>
  </ul>
  <p>感谢您对&nbsp;MSX&nbsp;的支持！</p>
</body>
</html>
''';
      final normalized =
          MSXKlineStockNoticeItem.normalizeStockNoticeContent(rawHtml);
      expect(normalized, contains('尊敬的用户：'));
      expect(normalized, contains('根据相关交易所假期休市安排及平台规则，现通知如下：'));
      expect(normalized, contains('• 常规交易：22:30 - 次日 05:00'));
      expect(normalized, contains('• 盘前交易：17:00 - 22:30'));
      expect(normalized, contains('感谢您对 MSX 的支持！'));
      expect(normalized.contains('<'), isFalse);
      expect(normalized.contains('>'), isFalse);

      // 验证双重转义实体 &amp;lt; 仅解码一次为 &lt;，不会误还原为尖括号
      expect(
        MSXKlineStockNoticeItem.normalizeStockNoticeContent(
          '&amp;lt;tag&amp;gt; &amp;quot;A&amp;quot;',
        ),
        '&lt;tag&gt; &quot;A&quot;',
      );
    });
  });
}
