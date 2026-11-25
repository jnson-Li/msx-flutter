import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_validators.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';

void main() {
  group('MSXXCardOpenCardValidators 字段格式化与校验单元测试', () {
    test(
        'englishNameError、asciiTextError、streetError、mobileError、zipError 与证件号严格对齐 Web',
        () {
      // 1. 英文姓/名：必填 + 字母开头 + 字母/空格/'/- + 最长 50 位
      expect(
        MSXXCardOpenCardValidators.englishNameError('', fieldKey: 'lastName'),
        'error_last_name_required',
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError(
          '   ',
          fieldKey: 'firstName',
        ),
        'error_first_name_required',
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError(
          "O'Connor-Smith Jr",
          fieldKey: 'lastName',
        ),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError(
          'A' * 50,
          fieldKey: 'firstName',
        ),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError(
          'A' * 51,
          fieldKey: 'firstName',
        ),
        'error_first_name_english',
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError(
          '-LeadingHyphen',
          fieldKey: 'lastName',
        ),
        'error_last_name_english',
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError(
          '张三',
          fieldKey: 'lastName',
        ),
        'error_last_name_english',
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError(
          'A123',
          fieldKey: 'firstName',
        ),
        'error_first_name_english',
      );

      // 2. 州/省与城市：必填 + 英文可见 ASCII + 最长 100 位
      expect(
        MSXXCardOpenCardValidators.asciiTextError('', fieldKey: 'stateName'),
        'error_state_required',
      );
      expect(
        MSXXCardOpenCardValidators.asciiTextError('', fieldKey: 'city'),
        'error_city_required',
      );
      expect(
        MSXXCardOpenCardValidators.asciiTextError(
          'Kowloon',
          fieldKey: 'stateName',
        ),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.asciiTextError(
          '九龙',
          fieldKey: 'stateName',
        ),
        'error_state_ascii',
      );
      expect(
        MSXXCardOpenCardValidators.asciiTextError(
          'C' * 101,
          fieldKey: 'city',
        ),
        'error_city_ascii',
      );

      // 3. 街道地址：必填 + 长度 1-40 位
      expect(
          MSXXCardOpenCardValidators.streetError(''), 'error_street_required');
      expect(MSXXCardOpenCardValidators.streetError('Short'), isNull);
      expect(
        MSXXCardOpenCardValidators.streetError('123 Nathan Road Kowloon'),
        isNull,
      );
      expect(MSXXCardOpenCardValidators.streetError('A' * 40), isNull);
      expect(
        MSXXCardOpenCardValidators.streetError('A' * 41),
        'error_street_format',
      );

      // 4. 手机区号与国家/地区手机号格式
      expect(
          MSXXCardOpenCardValidators.areaCodeError(''), 'error_area_required');
      expect(
        MSXXCardOpenCardValidators.areaCodeError('+12345'),
        'error_area_format',
      );
      expect(MSXXCardOpenCardValidators.areaCodeError('+852'), isNull);

      expect(
          MSXXCardOpenCardValidators.mobileError(''), 'error_mobile_required');
      expect(
        MSXXCardOpenCardValidators.mobileError('91234567', phoneRegion: 'HK'),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.mobileError('12345678', phoneRegion: 'HK'),
        'error_mobile_format',
      );
      expect(
        MSXXCardOpenCardValidators.mobileError('2025550123', phoneRegion: 'US'),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.mobileError('91234567', phoneRegion: 'US'),
        'error_mobile_format',
      );
      expect(
        MSXXCardOpenCardValidators.mobileError(
          '13800138000',
          phoneRegion: 'CN',
        ),
        isNull,
      );
      // 未选择有效两位国家码 phoneRegion 时，输入阶段纯数字暂不报格式错（由提交阶段统一拦截）
      expect(
        MSXXCardOpenCardValidators.mobileError('1234'),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.mobileError('1234', phoneRegion: 'AR'),
        'error_mobile_format',
      );
      expect(
        MSXXCardOpenCardValidators.mobileError('1234abc'),
        'error_mobile_format',
      );

      // 5. 邮政编码：必填 + 4-10 位字母或数字
      expect(MSXXCardOpenCardValidators.zipError(''), 'error_zip_required');
      expect(MSXXCardOpenCardValidators.zipError('999077'), isNull);
      expect(MSXXCardOpenCardValidators.zipError('SW1A1AA'), isNull);
      expect(MSXXCardOpenCardValidators.zipError('123'), 'error_zip_format');
      expect(
        MSXXCardOpenCardValidators.zipError('SW1A 1AA'),
        'error_zip_format',
      );
      expect(
        MSXXCardOpenCardValidators.zipError('ZIP@123'),
        'error_zip_format',
      );

      // 6. 证件号码：必填 + 不超过 64 位
      expect(
        MSXXCardOpenCardValidators.certificateNumberError(''),
        'error_certificate_required',
      );
      expect(
        MSXXCardOpenCardValidators.certificateNumberError('A123456(7)'),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.certificateNumberError('123'),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.certificateNumberError('X' * 64),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.certificateNumberError('X' * 65),
        'error_certificate_length',
      );
    });

    test(
        'birthdayError、issueDateError、expiryDateError 与 poaIssueDateError 边界严格对齐 Web',
        () {
      final fixedNow = DateTime(2026, 11, 10);

      // 出生日期：必选，18-79 周岁（1946-11-11 至 2008-11-10 合法，满 80 岁当天及未满 18 岁报错）
      expect(
        MSXXCardOpenCardValidators.birthdayError('', now: fixedNow),
        'error_birthday_required',
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('1995-06-15', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('2008-11-10', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('2008-11-11', now: fixedNow),
        'error_birthday_age',
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('1955-01-01', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('1946-11-11', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('1946-11-10', now: fixedNow),
        'error_birthday_age',
      );

      // 证件办理时间：必选 + 不能晚于今天 + 早于到期时间
      expect(
        MSXXCardOpenCardValidators.issueDateError('', now: fixedNow),
        'error_issue_required',
      );
      expect(
        MSXXCardOpenCardValidators.issueDateError('2026-11-10', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.issueDateError('2026-11-11', now: fixedNow),
        'error_issue_future',
      );
      expect(
        MSXXCardOpenCardValidators.issueDateError(
          '2026-11-10',
          expiryValue: '2026-11-10',
          now: fixedNow,
        ),
        'error_issue_before_expiry',
      );
      expect(
        MSXXCardOpenCardValidators.issueDateError(
          '2026-11-10',
          expiryValue: '2056-11-10',
          now: fixedNow,
        ),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.computeLongTermExpiryDate(now: fixedNow),
        '2056-11-10',
      );
      expect(
        MSXXCardOpenCardValidators.computeLongTermExpiryDate(
          now: DateTime(2024, 2, 29),
        ),
        '2054-02-28',
      );
      expect(
        MSXXCardOpenCardValidators.formatDateForDisplay('2056-11-10'),
        '10/11/2056',
      );
      expect(MSXXCardOpenCardValidators.formatDateForDisplay(''), isEmpty);

      // 证件到期时间：必选 + 需晚于今天（明天即合法，今天或更早报错）
      expect(
        MSXXCardOpenCardValidators.expiryDateError('', now: fixedNow),
        'error_expiry_required',
      );
      expect(
        MSXXCardOpenCardValidators.expiryDateError('2026-11-10', now: fixedNow),
        'error_expiry_future',
      );
      expect(
        MSXXCardOpenCardValidators.expiryDateError('2026-11-11', now: fixedNow),
        isNull,
      );

      // 红区地址证明签发日期：必选 + 不能晚于今天
      expect(
        MSXXCardOpenCardValidators.poaIssueDateError(
          '2026-11-10',
          now: fixedNow,
        ),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.poaIssueDateError(
          '2026-06-01',
          now: fixedNow,
        ),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.poaIssueDateError(
          '2025-01-15',
          now: fixedNow,
        ),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.poaIssueDateError('', now: fixedNow),
        'error_poa_issue_required',
      );
      expect(
        MSXXCardOpenCardValidators.poaIssueDateError(
          '2026-11-11',
          now: fixedNow,
        ),
        'error_poa_issue_future',
      );
    });

    test('normalizeFieldValue 对齐 Web：仅清洗手机号数字与截断证件号 64 位，其余字段保留原输入供实时报错', () {
      expect(
        MSXXCardOpenCardValidators.normalizeFieldValue(
          'mobile',
          '+852 9123-4567',
        ),
        '85291234567',
      );
      expect(
        MSXXCardOpenCardValidators.normalizeFieldValue(
          'certificateNumber',
          'a123456(7)-#',
        ),
        'a123456(7)-#',
      );
      expect(
        MSXXCardOpenCardValidators.normalizeFieldValue(
          'certificateNumber',
          'Z' * 70,
        ).length,
        64,
      );
      expect(
        MSXXCardOpenCardValidators.normalizeFieldValue('zip', 'sw1a 1aa!'),
        'sw1a 1aa!',
      );
      expect(
        MSXXCardOpenCardValidators.normalizeFieldValue('street', 'S' * 45),
        'S' * 45,
      );
    });

    test('validateAndNormalizeOpenCardImage 严格限制 JPG/PNG 格式与 2MB 体积上限', () {
      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]);
      final jpegBytes =
          Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);

      final pngNormalized =
          MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
        bytes: pngBytes,
        fileName: '/tmp/holder_photo.PNG',
        mimeType: 'image/png',
      );
      expect(pngNormalized.fileName, 'holder_photo.png');
      expect(pngNormalized.contentType, 'image/png');

      // iOS 相册已转码为 JPEG 魔数但原文件名仍为 .HEIC 时，自动修正为 .jpg 与 image/jpeg
      final heicTranscoded =
          MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
        bytes: jpegBytes,
        fileName: 'IMG_0012.HEIC',
        mimeType: 'image/heic',
      );
      expect(heicTranscoded.fileName, 'IMG_0012.jpg');
      expect(heicTranscoded.contentType, 'image/jpeg');

      // 拒绝空文件
      expect(
        () => MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
          bytes: Uint8List(0),
          fileName: 'empty.jpg',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_file_empty'),
        ),
      );

      // 拒绝 PDF / GIF / WebP 等非 JPG/PNG 文件（对齐 Web isJpgOrPng）
      final pdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]);
      expect(
        () => MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
          bytes: pdfBytes,
          fileName: 'poa.pdf',
          mimeType: 'application/pdf',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'msg_image_only'),
        ),
      );

      final gifBytes = Uint8List.fromList([0x47, 0x49, 0x46, 0x38, 0x39, 0x61]);
      expect(
        () => MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
          bytes: gifBytes,
          fileName: 'anim.gif',
          mimeType: 'image/gif',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'msg_image_only'),
        ),
      );

      // 恰好等于 2MB 的有效 JPEG 允许通过，超过 2MB (2 * 1024 * 1024 + 1) 被拦截
      final exact2MbJpeg =
          Uint8List(MSXXCardOpenCardValidators.maxOpenCardImageBytes);
      exact2MbJpeg[0] = 0xFF;
      exact2MbJpeg[1] = 0xD8;
      exact2MbJpeg[2] = 0xFF;
      final exactRes =
          MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
        bytes: exact2MbJpeg,
        fileName: 'exact.jpeg',
        mimeType: 'image/jpeg',
      );
      expect(exactRes.fileName, 'exact.jpeg');
      expect(exactRes.contentType, 'image/jpeg');

      final over2MbJpeg =
          Uint8List(MSXXCardOpenCardValidators.maxOpenCardImageBytes + 1);
      over2MbJpeg[0] = 0xFF;
      over2MbJpeg[1] = 0xD8;
      over2MbJpeg[2] = 0xFF;
      expect(
        () => MSXXCardOpenCardValidators.validateAndNormalizeOpenCardImage(
          bytes: over2MbJpeg,
          fileName: 'holder.jpg',
          mimeType: 'image/jpeg',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'msg_image_exceed_2mb'),
        ),
      );
    });
  });
}
