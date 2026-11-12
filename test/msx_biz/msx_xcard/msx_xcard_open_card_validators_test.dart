import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_validators.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';

void main() {
  group('MSXXCardOpenCardValidators 字段格式化与校验单元测试', () {
    test('englishNameError、streetError、mobileError、zipError 与证件号校验', () {
      expect(MSXXCardOpenCardValidators.englishNameError('San Zhang'), isNull);
      expect(
        MSXXCardOpenCardValidators.englishNameError('张三'),
        'err_english_name_only',
      );
      expect(
        MSXXCardOpenCardValidators.englishNameError('A123'),
        'err_english_name_only',
      );

      expect(
        MSXXCardOpenCardValidators.streetError('123 Nathan Road Kowloon'),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.streetError('Short'),
        'err_street_length',
      );
      expect(
        MSXXCardOpenCardValidators.streetError('香港九龙弥敦道123号'),
        'err_ascii_only',
      );

      expect(MSXXCardOpenCardValidators.mobileError('91234567'), isNull);
      expect(
        MSXXCardOpenCardValidators.mobileError('1234'),
        'err_mobile_invalid',
      );

      expect(MSXXCardOpenCardValidators.zipError('999077'), isNull);
      expect(MSXXCardOpenCardValidators.zipError('SW1A 1AA'), isNull);
      expect(
        MSXXCardOpenCardValidators.zipError('ZIP@123'),
        'err_zip_invalid',
      );

      expect(
        MSXXCardOpenCardValidators.certificateNumberError('A123456(7)'),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.certificateNumberError('123'),
        'err_cert_invalid',
      );
    });

    test(
        'birthdayError、issueDateError、expiryDateError 与 poaIssueDateError 边界校验',
        () {
      final fixedNow = DateTime(2026, 11, 10);

      expect(
        MSXXCardOpenCardValidators.birthdayError('1995-06-15', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('2012-01-01', now: fixedNow),
        'err_age_range',
      );
      expect(
        MSXXCardOpenCardValidators.birthdayError('1955-01-01', now: fixedNow),
        'err_age_range',
      );

      expect(
        MSXXCardOpenCardValidators.issueDateError('2026-11-10', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.issueDateError('2026-11-11', now: fixedNow),
        'err_issue_after_today',
      );
      expect(
        MSXXCardOpenCardValidators.issueDateError(
          '2026-11-10',
          expiryValue: '2026-11-10',
          now: fixedNow,
        ),
        'err_issue_before_expiry',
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

      expect(
        MSXXCardOpenCardValidators.expiryDateError('2026-11-25', now: fixedNow),
        isNull,
      );
      expect(
        MSXXCardOpenCardValidators.expiryDateError('2026-11-15', now: fixedNow),
        'err_expiry_min_days',
      );

      expect(
        MSXXCardOpenCardValidators.poaIssueDateError(
          '2026-11-10',
          now: fixedNow,
        ),
        isNull,
      );
      // 对齐 Web poaIssueDateError：超过 90 天的历史日期同样合法，不设 90 天上限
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
        'err_poa_issue_required',
      );
      expect(
        MSXXCardOpenCardValidators.poaIssueDateError(
          '2026-11-11',
          now: fixedNow,
        ),
        'err_poa_issue_future',
      );
    });

    test('normalizeFieldValue 自动清洗手机号、证件号、邮编与姓名长度', () {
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
        'A123456(7)',
      );
      expect(
        MSXXCardOpenCardValidators.normalizeFieldValue('zip', 'sw1a 1aa!'),
        'SW1A 1AA',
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
