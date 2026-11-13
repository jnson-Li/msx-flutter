import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';

final RegExp _cjkRegExp = RegExp(r'[\u4e00-\u9fff]');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
  });

  group('ARB Lt.delegate 11 种语言 XCard 词条加载验证', () {
    test('全部 11 种支持的 Locale 加载后核心 XCard 文案非空且无英文漏翻或中文串语', () async {
      // Lt.delegate.load 返回同一单例，预先记录英文快照用于漏翻对照
      final enLt = await Lt.delegate.load(const Locale('en'));
      final enApplyTitle = enLt.xcard_apply_title;
      final enBirthdateErr = enLt.xcard_error_birthdate_required;
      final enAcceptTerms = enLt.xcard_accept_terms;
      final enLegalIntro = enLt.xcard_terms_modal_intro;
      final enLegalUsageLi8 = enLt.xcard_terms_usage_li_8;

      const locales = <Locale>[
        Locale('zh', 'CN'),
        Locale('zh', 'TW'),
        Locale('en'),
        Locale('ja'),
        Locale('ko'),
        Locale('es'),
        Locale('id'),
        Locale('ms'),
        Locale('th'),
        Locale('tr'),
        Locale('vi'),
      ];

      for (final locale in locales) {
        final lt = await Lt.delegate.load(locale);
        expect(lt.xcard_apply_title.trim().isNotEmpty, isTrue);
        expect(lt.xcard_view_sensitive_info_title.trim().isNotEmpty, isTrue);
        expect(lt.xcard_accept_terms.trim().isNotEmpty, isTrue);
        expect(lt.xcard_terms_conditions_full.trim().isNotEmpty, isTrue);
        expect(lt.xcard_kyc_basic_info.trim().isNotEmpty, isTrue);
        expect(lt.xcard_frozen.trim().isNotEmpty, isTrue);
        expect(lt.jccard_entity_card.trim().isNotEmpty, isTrue);
        expect(lt.xcard_error_birthdate_required.trim().isNotEmpty, isTrue);
        expect(
          lt.xcard_error_field_required(lt.xcard_label_first_name).isNotEmpty,
          isTrue,
        );

        if (locale == const Locale('zh', 'TW') ||
            locale == const Locale('ja') ||
            locale == const Locale('ko')) {
          expect(lt.xcard_apply_title, isNot(equals(enApplyTitle)));
          expect(
            lt.xcard_error_birthdate_required,
            isNot(equals(enBirthdateErr)),
          );
          expect(lt.xcard_accept_terms, isNot(equals(enAcceptTerms)));
        }

        // 非中日语言不应残留汉字
        if (!const {'zh', 'ja'}.contains(locale.languageCode)) {
          expect(_cjkRegExp.hasMatch(lt.xcard_apply_title), isFalse);
          expect(
            _cjkRegExp.hasMatch(lt.xcard_view_sensitive_info_title),
            isFalse,
          );
          expect(_cjkRegExp.hasMatch(lt.xcard_accept_terms), isFalse);
        }

        // 新增六语种法律正文保持英文原文
        if (const {'es', 'tr', 'id', 'vi', 'ms', 'th'}
            .contains(locale.languageCode)) {
          expect(lt.xcard_terms_modal_intro, enLegalIntro);
          expect(lt.xcard_terms_usage_li_8, enLegalUsageLi8);
        }
      }
    });
  });
}
