import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';

/// 公司行动本地化文案的术语和符号约束。
///
/// 这些问题都是翻译质量问题，编译和一般的页面测试发现不了，
/// 所以单独用断言固定下来，避免之后改文案时又退回去。
void main() {
  setUp(() async {
    await Lokalise.initMock();
  });

  Future<Lt> load(WidgetTester tester, Locale locale) async {
    late Lt l10n;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      locale: locale,
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Builder(builder: (context) {
        l10n = Lt.of(context);
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();
    return l10n;
  }

  group('持仓变化使用箭头而不是大于号', () {
    for (final locale in const [Locale('es'), Locale('ja')]) {
      testWidgets('${locale.languageCode}：前后股数之间是 →，占位符和其余文字保留',
          (tester) async {
        final l10n = await load(tester, locale);
        // 前后股数用互不包含的两个数，才能可靠地比较先后顺序。
        // 注意：生成的方法按占位符名称字母序排参数，签名是 (after, before)，
        // 所以这里先传变化后的 45，再传变化前的 123。
        final note = l10n.corporate_action_note_position_change('45', '123');
        final change = l10n.corporate_action_shares_change('45', '123');

        for (final text in [note, change]) {
          expect(text, contains('→'), reason: '$locale: $text');
          expect(text.contains('>'), isFalse, reason: '$locale: $text');
          // 前后股数都带入，且顺序是「变化前 → 变化后」，箭头夹在两者之间
          final before = text.indexOf('123');
          final arrow = text.indexOf('→');
          final after = text.indexOf('45');
          expect(before, isNonNegative, reason: '$locale: $text');
          expect(before, lessThan(arrow), reason: '$locale: $text');
          expect(arrow, lessThan(after), reason: '$locale: $text');
          expect(text.contains('{'), isFalse, reason: '$locale 残留占位符: $text');
        }
        // 说明文字仍在：不能只替换符号时把后面的括号说明弄丢
        expect(note.length, greaterThan(change.length), reason: '$locale');
      });
    }
  });

  group('泰语：拆股日不能标成 XD', () {
    testWidgets('规则说明和详情标签：拆股用 XR，派息保留 XD，两个标签互不相同', (tester) async {
      final l10n = await load(tester, const Locale('th'));

      expect(l10n.corporate_action_rules_split_content.contains('XD'), isFalse,
          reason: 'XD 专指除息日，拆股规则里不能用');
      expect(l10n.corporate_action_rules_split_content, contains('XR'));
      expect(l10n.corporate_action_detail_ex_date_et, contains('XR'));
      expect(l10n.corporate_action_detail_ex_date_et.contains('XD'), isFalse);

      // 派息相关保持 XD
      expect(l10n.corporate_action_detail_ex_dividend_date_et, contains('XD'));
      expect(l10n.corporate_action_rules_dividend_content, contains('XD'));
      // 两个日期标签不能再是同一个文案
      expect(l10n.corporate_action_detail_ex_date_et,
          isNot(l10n.corporate_action_detail_ex_dividend_date_et));
    });
  });

  group('印尼语：预扣税用「pajak yang dipotong」', () {
    testWidgets('备注、详情标签和规则说明都不再使用「pajak penahanan」', (tester) async {
      final l10n = await load(tester, const Locale('id'));
      final texts = <String>[
        l10n.corporate_action_withholding_tax_note('30'),
        l10n.corporate_action_detail_withholding_rate('30'),
        l10n.corporate_action_detail_withholding_rate_unknown,
        l10n.corporate_action_rules_dividend_content,
      ];
      for (final text in texts) {
        expect(text.toLowerCase().contains('pajak penahanan'), isFalse,
            reason: text);
      }
      expect(texts[0], contains('pajak yang dipotong'));
      expect(texts[1], contains('Pajak yang dipotong'));
      expect(texts[2], contains('Pajak yang dipotong'));
      expect(texts[3], contains('pajak'));
      // 百分比仍被带入，且没有出现「dipotong ... dipotong」这种重复
      expect(texts[0], contains('30%'));
      expect('dipotong'.allMatches(texts[0]).length, 1, reason: texts[0]);
      expect(texts[1], contains('30%'));
    });
  });
}
