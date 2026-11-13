import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';

void main() {
  group('MSXXCardOpenCardStrings 多语言词条与状态图标测试', () {
    test('支持简体中文、繁体中文与英文三语关键文案解析', () {
      expect(
        MSXXCardOpenCardStrings.tr(null, 'page_title', langOverride: 'zh'),
        '开卡申请',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'page_title', langOverride: 'zh_TW'),
        '開卡申請',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'page_title', langOverride: 'en'),
        'Card Application',
      );

      expect(
        MSXXCardOpenCardStrings.tr(null, 'passport', langOverride: 'zh'),
        '护照',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'id_card', langOverride: 'zh'),
        '身份证',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'driver_license', langOverride: 'zh'),
        '驾照',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'hk_hkid', langOverride: 'zh'),
        'HKID',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'result_rejected_title',
          langOverride: 'en',
        ),
        'Not Approved',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'msg_image_only', langOverride: 'zh'),
        '请上传 JPG 或 PNG 图片',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'msg_image_only',
          langOverride: 'zh_TW',
        ),
        '請上傳 JPG 或 PNG 圖片',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'msg_image_only', langOverride: 'en'),
        'Please upload a JPG or PNG image',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'msg_image_exceed_2mb',
          langOverride: 'zh',
        ),
        '单个图片大小不能超过 2MB',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'msg_image_exceed_2mb',
          langOverride: 'zh_TW',
        ),
        '單個圖片大小不能超過 2MB',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'msg_image_exceed_2mb',
          langOverride: 'en',
        ),
        'Image size cannot exceed 2MB',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'err_poa_issue_required',
          langOverride: 'zh',
        ),
        '请选择地址证明签发日期',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'err_poa_issue_future',
          langOverride: 'zh_TW',
        ),
        '地址證明簽發日期不能晚於今天',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'err_poa_issue_future',
          langOverride: 'en',
        ),
        'POA issue date cannot be later than today',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'expiry_long_term',
          langOverride: 'zh',
        ),
        '长期',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'expiry_long_term',
          langOverride: 'zh_TW',
        ),
        '長期',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'expiry_long_term',
          langOverride: 'en',
        ),
        'Long-term',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'issue_date', langOverride: 'zh'),
        '证件办理时间',
      );
      expect(
        MSXXCardOpenCardStrings.tr(null, 'expiry_date', langOverride: 'zh'),
        '证件到期时间',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'err_issue_before_expiry',
          langOverride: 'zh',
        ),
        '证件办理时间需早于证件到期时间',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'back_to_card_home',
          langOverride: 'zh',
        ),
        '返回',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'result_bind_card_btn',
          langOverride: 'zh',
        ),
        '返回',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'back_to_card_home',
          langOverride: 'zh_TW',
        ),
        '返回',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'back_to_card_home',
          langOverride: 'en',
        ),
        'Back',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'result_bind_card_btn',
          langOverride: 'en',
        ),
        'Back',
      );
    });

    test('resolveUploadErrorToast 优先解析开卡图片格式与 2MB 提示并兼容全球速汇错误回退', () {
      expect(
        MSXXCardOpenCardStrings.resolveUploadErrorToast(
          null,
          const MSXXCardFileUploadException(
            message: 'Please upload a JPG or PNG image',
            trKey: 'msg_image_only',
          ),
          langOverride: 'zh',
        ),
        '请上传 JPG 或 PNG 图片',
      );
      expect(
        MSXXCardOpenCardStrings.resolveUploadErrorToast(
          null,
          const MSXXCardFileUploadException(
            message: 'Image size cannot exceed 2MB',
            trKey: 'msg_image_exceed_2mb',
          ),
          langOverride: 'en',
        ),
        'Image size cannot exceed 2MB',
      );
      expect(
        MSXXCardOpenCardStrings.resolveUploadErrorToast(
          null,
          const MSXXCardFileUploadException(
            message: 'The file content is empty',
            trKey: 'upload_file_empty',
          ),
        ),
        isNotEmpty,
      );
    });

    test('完整覆盖 App 全部 11 种语言且与 Web translater.json 错误提示文案一致', () {
      const parameterizedKeys = <String>[
        'error_last_name_required',
        'error_last_name_english',
        'error_first_name_required',
        'error_first_name_english',
        'error_state_required',
        'error_state_ascii',
        'error_city_required',
        'error_city_ascii',
        'error_street_required',
      ];
      final baseKeys = MSXXCardOpenCardStrings.allBaseKeys.toList();
      expect(baseKeys.length, greaterThanOrEqualTo(115));

      for (final lang in MSXXCardOpenCardStrings.appSupportedLanguageCodes) {
        for (final key in baseKeys) {
          final text = MSXXCardOpenCardStrings.tr(
            null,
            key,
            langOverride: lang,
          );
          expect(
            text.trim(),
            isNotEmpty,
            reason: 'lang=$lang key=$key 不得为空',
          );
          expect(
            text,
            isNot(equals(key)),
            reason: 'lang=$lang key=$key 未命中多语言词条',
          );
        }

        for (final paramKey in parameterizedKeys) {
          final expanded = MSXXCardOpenCardStrings.tr(
            null,
            paramKey,
            langOverride: lang,
          );
          expect(expanded.trim(), isNotEmpty);
          expect(expanded, isNot(equals(paramKey)));
          expect(
            expanded.contains('{field}'),
            isFalse,
            reason: 'lang=$lang paramKey=$paramKey 仍残留 {field} 占位符',
          );
        }
      }

      // 核验与 Web `open-card/translater.json` 逐字对齐的典型字段报错文案
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_last_name_required',
          langOverride: 'zh',
        ),
        '请输入姓氏（英文）',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_last_name_english',
          langOverride: 'zh',
        ),
        "姓氏（英文）需以字母开头，仅支持字母、空格、'、-，且不超过50位",
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_state_ascii',
          langOverride: 'zh',
        ),
        '州/省请使用英文填写，且不超过100位',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_street_format',
          langOverride: 'zh',
        ),
        '地址长度要 1-40',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_zip_format',
          langOverride: 'zh',
        ),
        '邮编需为4-10位字母或数字',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_birthday_age',
          langOverride: 'zh',
        ),
        '年龄需为18-79周岁',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_expiry_future',
          langOverride: 'zh',
        ),
        '证件到期时间需晚于今天',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'ja',
        ),
        '有効な携帯電話番号を入力してください',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'ko',
        ),
        '유효한 휴대폰 번호를 입력해 주세요',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'es',
        ),
        'Introduzca un número de móvil válido',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'id',
        ),
        'Silakan masukkan nomor ponsel yang valid',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'ms',
        ),
        'Sila masukkan nombor mudah alih yang sah',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'th',
        ),
        'โปรดกรอกหมายเลขโทรศัพท์ที่ถูกต้อง',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'tr',
        ),
        'Lütfen geçerli bir cep telefonu numarası girin',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'error_mobile_format',
          langOverride: 'vi',
        ),
        'Vui lòng nhập số điện thoại hợp lệ',
      );

      // 历史语言编码归一化（cn->zh, hk->zh_TW, in->id）
      expect(MSXXCardOpenCardStrings.normalizeLanguageTag('cn'), 'zh');
      expect(MSXXCardOpenCardStrings.normalizeLanguageTag('hk'), 'zh_TW');
      expect(MSXXCardOpenCardStrings.normalizeLanguageTag('in'), 'id');
      expect(MSXXCardOpenCardStrings.normalizeLanguageTag('ja-JP'), 'ja');
    });

    test('未知语言自动回退至英文且未知 key 原样返回', () {
      expect(
        MSXXCardOpenCardStrings.tr(null, 'next_step', langOverride: 'fr'),
        'Continue',
      );
      expect(
        MSXXCardOpenCardStrings.tr(
          null,
          'non_existent_key_xyz',
          langOverride: 'zh',
        ),
        'non_existent_key_xyz',
      );
    });

    test('审核中、审核通过与审核未通过 (error.svg) SVG 字符串结构完整', () {
      expect(MSXXCardOpenCardStrings.reviewingSvg, contains('#82CB2A'));
      expect(MSXXCardOpenCardStrings.approvedSvg, contains('#17B26A'));
      expect(MSXXCardOpenCardStrings.rejectedSvg, contains('#FEF2F2'));
      expect(MSXXCardOpenCardStrings.rejectedSvg, contains('#EF4444'));
      expect(
        MSXXCardOpenCardStrings.rejectedSvg,
        contains('viewBox="0 0 72 72"'),
      );
    });
  });
}
