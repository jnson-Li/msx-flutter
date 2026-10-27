import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_agreement/msx_agreement_data.dart';

void main() {
  const supportedLangs = ['zh', 'zh_TW', 'en', 'ja', 'ko', 'ru', 'es', 'pt'];

  // 与 RN 源文件中每种语言的章节数量保持一致，防止迁移过程中内容丢失
  const expectedSectionCount = {
    MSXAgreementType.userAgreement: 10,
    MSXAgreementType.privacyProtection: 13,
  };

  group('协议数据完整性', () {
    for (final type in MSXAgreementType.values) {
      test('${type.name} 覆盖 8 种语言且章节数量一致', () {
        final dataMap = type == MSXAgreementType.userAgreement
            ? msxUserAgreementData
            : msxPrivacyProtectionData;
        for (final lang in supportedLangs) {
          expect(dataMap.containsKey(lang), isTrue, reason: '$type 缺少语言 $lang');
          expect(dataMap[lang], hasLength(expectedSectionCount[type]));
        }
      });

      test('${type.name} 各语言首个章节为主标题信息', () {
        final dataMap = type == MSXAgreementType.userAgreement
            ? msxUserAgreementData
            : msxPrivacyProtectionData;
        for (final lang in supportedLangs) {
          final first = dataMap[lang]!.first;
          expect(first.isMainTitle, isTrue, reason: '$lang 首个章节应为主标题');
          expect(first.mainTitle?.isNotEmpty, isTrue, reason: '$lang 主标题为空');
          expect(first.updateTime?.isNotEmpty, isTrue, reason: '$lang 更新时间为空');
        }
      });

      test('${type.name} 各语言章节标题与正文非空', () {
        final dataMap = type == MSXAgreementType.userAgreement
            ? msxUserAgreementData
            : msxPrivacyProtectionData;
        for (final lang in supportedLangs) {
          for (final section in dataMap[lang]!.skip(1)) {
            expect(section.isMainTitle, isFalse);
            expect(section.title?.isNotEmpty, isTrue, reason: '$lang 章节标题为空');
            expect(section.content, isNotEmpty, reason: '$lang 章节正文为空');
          }
        }
      });
    }
  });

  group('语言解析与回退', () {
    test('zh_CN 解析为 zh 数据', () {
      final sections =
          agreementSectionsByLang(MSXAgreementType.userAgreement, 'zh_CN');
      expect(sections.first.mainTitle, 'MSX 服务条款');
    });

    test('zh_TW 解析为繁体数据', () {
      final sections =
          agreementSectionsByLang(MSXAgreementType.userAgreement, 'zh_TW');
      expect(sections.first.mainTitle, 'MSX 服務條款');
    });

    test('ja/ko/ru/es/pt 解析为对应语言数据', () {
      final expectedMainTitle = {
        'ja': 'MSX 利用規約',
        'ko': 'MSX 서비스 이용약관',
        'ru': 'Условия обслуживания MSX',
        'es': 'Términos de Servicio de MSX',
        'pt': 'Termos de Serviço da MSX',
      };
      expectedMainTitle.forEach((lang, mainTitle) {
        final sections =
            agreementSectionsByLang(MSXAgreementType.userAgreement, lang);
        expect(sections.first.mainTitle, mainTitle, reason: lang);
      });
    });

    test('en 解析为英文数据', () {
      final sections =
          agreementSectionsByLang(MSXAgreementType.userAgreement, 'en');
      expect(sections.first.mainTitle, 'MSX Terms of Service');
    });

    test('未覆盖语言与 null 回退英文数据', () {
      const fallbackLangs = [null, 'vi', 'th', 'id', 'tr', 'hi', 'ms'];
      for (final lang in fallbackLangs) {
        final sections =
            agreementSectionsByLang(MSXAgreementType.userAgreement, lang);
        expect(sections.first.mainTitle, 'MSX Terms of Service',
            reason: 'lang=$lang 应回退英文');
      }
    });

    test('隐私条款按语言解析正确', () {
      final zh =
          agreementSectionsByLang(MSXAgreementType.privacyProtection, 'zh_CN');
      expect(zh.first.mainTitle, 'MSX 隐私保护协议');
      expect(zh.first.subTitle?.isNotEmpty, isTrue);

      final en =
          agreementSectionsByLang(MSXAgreementType.privacyProtection, 'en');
      expect(en.first.mainTitle, 'MSX Privacy Protection Agreement');
    });
  });

  group('内容一致性抽查', () {
    test('中文服务条款章节内容与 RN 一致', () {
      final sections =
          agreementSectionsByLang(MSXAgreementType.userAgreement, 'zh');
      final serviceSection = sections[1];
      expect(serviceSection.title, '1. 接受条款与主体说明');
      expect(serviceSection.content.first, startsWith('1.1 协议达成：'));
      expect(serviceSection.content[1],
          startsWith('1.2 本平台 MSX Fintech Holding limited(MSX)'));
    });

    test('中文隐私条款章节内容与 RN 一致', () {
      final sections =
          agreementSectionsByLang(MSXAgreementType.privacyProtection, 'zh');
      final dataSection = sections[2];
      expect(dataSection.title, '2. 用户资格与受限司法管辖区');
      expect(
          dataSection.content.any((text) => text.contains('禁入区域声明')), isTrue);
    });
  });
}
