import 'dart:async';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_open_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';

void main() {
  group('MSXXCardOpenCardController 开卡申请控制器测试', () {
    test('loadInitialRegions 加载国籍与省市树并支持切换国籍清理 HK_HKID 与红区 POA', () async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['HK', 'SG'];
          }
          if (path == '/api/xcard/card/v2/region-options') {
            return [
              {
                'code': 'HK-KLN',
                'name': 'Kowloon',
                'country': 'HK',
                'parentCode': '0',
                'children': [
                  {
                    'code': 'HK-KLN-01',
                    'name': 'Mong Kok',
                    'country': 'HK',
                    'parentCode': 'HK-KLN',
                  },
                ],
              },
              {
                'code': 'SG-01',
                'name': 'Central',
                'country': 'SG',
                'parentCode': '0',
                'children': [],
              },
            ];
          }
          return null;
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        initialEmail: 'bind@example.com',
        repository: repo,
      );
      await ctrl.loadInitialRegions();

      // 初始对齐 Web INITIAL_FORM：国籍、居住国、手机区号、证件类型均保持未选择空值
      expect(ctrl.countryCode.value, isEmpty);
      expect(ctrl.residenceCountry.value, isEmpty);
      expect(ctrl.phoneRegion.value, isEmpty);
      expect(ctrl.areaCode.value, isEmpty);
      expect(ctrl.documentType.value, isEmpty);
      expect(ctrl.gender.value, isEmpty);
      expect(ctrl.validateForm(), isFalse);
      expect(ctrl.errors['gender'], 'error_gender_required');
      expect(ctrl.errors['mobile'], 'error_area_required');
      expect(ctrl.errors['residenceCountry'], 'error_country_required');
      expect(ctrl.errors['documentType'], 'error_document_type_required');

      ctrl.setCountryCode('HK');
      ctrl.setResidenceCountry('HK');
      expect(ctrl.isRedMarketCountry, isFalse);
      expect(ctrl.stateOptions.single.name, 'Kowloon');

      ctrl.setStateName('Kowloon');
      expect(ctrl.cityOptions.single.name, 'Mong Kok');

      // 切换至红区国籍（如 US）时开启 POA，再切回 HK / SG 时自动清理 POA，切离 HK 时清空 HK_HKID
      ctrl.setCountryCode('US');
      expect(ctrl.isRedMarketCountry, isTrue);
      ctrl.photoUrls['poa'] = 'https://s3/poa.png';
      ctrl.updateField('poaIssueDate', '2026-03-15');

      ctrl.setCountryCode('HK');
      expect(ctrl.isRedMarketCountry, isFalse);
      expect(ctrl.photoUrls['poa'], isEmpty);
      expect(ctrl.poaIssueDate.value, isEmpty);

      ctrl.updateField('documentType', 'HK_HKID');
      ctrl.setCountryCode('SG');
      expect(ctrl.isRedMarketCountry, isFalse);
      expect(ctrl.documentType.value, isEmpty);
    });

    test('uploadPhoto 与 submitHolder 对红区国籍校验并携带 poa，对 HK 等非红区国籍不携带 poa',
        () async {
      Map<String, dynamic>? capturedPayload;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/created') {
            capturedPayload = data;
            return {'code': 0, 'msg': 'ok'};
          }
          return const <dynamic>[];
        },
      );
      final uploadRepo = MSXGlobalTransferRepository(
        uploadHandler: ({
          required String path,
          required dynamic formData,
          dynamic apiErrorHandler,
        }) async {
          return ['https://s3.msx.com/user/xcard/mock.png'];
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        initialEmail: 'user@msx.com',
        repository: repo,
        uploadRepository: uploadRepo,
      );
      ctrl.setCountryCode('US');
      ctrl.setResidenceCountry('HK');
      ctrl.setAreaCountry(
        MSXXCardOpenCardRegionHelper.findCountryByCode('US')!,
      );
      ctrl.updateField('firstName', 'San');
      ctrl.updateField('lastName', 'Zhang');
      ctrl.updateField('gender', 'M');
      ctrl.updateField('birthday', '1995-05-20');
      ctrl.updateField('mobile', '2025550123');
      ctrl.updateField('street', '123 Nathan Road Kowloon');
      ctrl.updateField('city', 'Mong Kok');
      ctrl.updateField('stateName', 'Kowloon');
      ctrl.updateField('zip', '999077');
      ctrl.updateField('documentType', 'GOVERNMENT_ISSUED_ID_CARD');
      ctrl.updateField('certificateNumber', 'A123456(7)');
      ctrl.updateField('issueDate', '2022-01-10');
      ctrl.updateField('expiryDate', '2030-01-10');
      // 超过 90 天的历史账单日期在对齐 Web 后同样通过校验
      ctrl.updateField('poaIssueDate', '2026-05-20');

      final pngBytes = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D]);
      await ctrl.uploadPhoto(
        key: 'front',
        bytes: pngBytes,
        fileName: 'front.png',
      );
      await ctrl.uploadPhoto(
        key: 'back',
        bytes: pngBytes,
        fileName: 'back.png',
      );
      await ctrl.uploadPhoto(
        key: 'face',
        bytes: pngBytes,
        fileName: 'face.png',
      );
      await ctrl.uploadPhoto(
        key: 'poa',
        bytes: pngBytes,
        fileName: 'poa.png',
      );

      final res = await ctrl.submitHolder(now: DateTime(2026, 11, 10));
      expect(res.isSuccess, isTrue);
      expect(capturedPayload, isNotNull);
      expect(capturedPayload!['cardNumber'], '8172121225629191');
      expect(capturedPayload!['idType'], 'GOVERNMENT_ISSUED_ID_CARD');
      expect(capturedPayload!['nationality'], 'US');
      expect(capturedPayload!['country'], 'HK');
      expect(capturedPayload!['obverse'],
          'https://s3.msx.com/user/xcard/mock.png');
      expect(capturedPayload!['poa'], 'https://s3.msx.com/user/xcard/mock.png');
      expect(capturedPayload!['poaIssueDate'], '2026-05-20');
      expect(capturedPayload!['email'], 'user@msx.com');

      // 切换为 HK 后（非红区），支持 HK_HKID 且提交请求体不再包含 poa / poaIssueDate
      ctrl.setCountryCode('HK');
      ctrl.setAreaCountry(
        MSXXCardOpenCardRegionHelper.findCountryByCode('HK')!,
      );
      ctrl.updateField('mobile', '91234567');
      ctrl.updateField('documentType', 'HK_HKID');
      final hkRes = await ctrl.submitHolder(now: DateTime(2026, 11, 10));
      expect(hkRes.isSuccess, isTrue);
      expect(capturedPayload!['nationality'], 'HK');
      expect(capturedPayload!['idType'], 'HK_HKID');
      expect(capturedPayload!.containsKey('poa'), isFalse);
      expect(capturedPayload!.containsKey('poaIssueDate'), isFalse);
    });

    test('uploadPhoto 继续复用 uploadXCardFile 并在上传前拦截超 2MB 或非 JPG/PNG 文件',
        () async {
      var uploadCallCount = 0;
      String? capturedUploadPath;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          return const <dynamic>[];
        },
      );
      final uploadRepo = MSXGlobalTransferRepository(
        uploadHandler: ({
          required String path,
          required dynamic formData,
          dynamic apiErrorHandler,
        }) async {
          uploadCallCount += 1;
          capturedUploadPath = path;
          return ['https://dfcj7of7f9kp5.cloudfront.net/1/user/xcard/face.jpg'];
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '4096360800347564',
        repository: repo,
        uploadRepository: uploadRepo,
      );

      // 超过 2MB 的 JPEG 在进入 uploadXCardFile 前即被拦截并清理本地缓存
      final over2MbJpeg = Uint8List(2 * 1024 * 1024 + 10);
      over2MbJpeg[0] = 0xFF;
      over2MbJpeg[1] = 0xD8;
      over2MbJpeg[2] = 0xFF;
      await expectLater(
        () => ctrl.uploadPhoto(
          key: 'face',
          bytes: over2MbJpeg,
          fileName: 'face_large.jpg',
          mimeType: 'image/jpeg',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'msg_image_exceed_2mb'),
        ),
      );
      expect(uploadCallCount, 0);
      expect(ctrl.localPhotoBytes.containsKey('face'), isFalse);
      expect(ctrl.photoUrls['face'], isEmpty);
      expect(ctrl.uploadingKeys.contains('face'), isFalse);

      // 非 JPG/PNG（如 PDF）同样在调用 uploadXCardFile 前拦截
      final pdfBytes = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]);
      await expectLater(
        () => ctrl.uploadPhoto(
          key: 'poa',
          bytes: pdfBytes,
          fileName: 'bill.pdf',
          mimeType: 'application/pdf',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'msg_image_only'),
        ),
      );
      expect(uploadCallCount, 0);

      // 合规 JPEG（或 iOS 已转码 HEIC）正常走 /ex/user/file/upload
      final validJpeg =
          Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);
      final uploadedUrl = await ctrl.uploadPhoto(
        key: 'face',
        bytes: validJpeg,
        fileName: 'IMG_0099.HEIC',
        mimeType: 'image/heic',
      );
      expect(uploadCallCount, 1);
      expect(capturedUploadPath, '/ex/user/file/upload');
      expect(
        uploadedUrl,
        'https://dfcj7of7f9kp5.cloudfront.net/1/user/xcard/face.jpg',
      );
      expect(ctrl.photoUrls['face'], uploadedUrl);
    });

    test('loadInitialRegions 在 nationality-list 先返回时立即填充国籍并解除第一步 loading，不等慢接口',
        () async {
      final natCompleter = Completer<dynamic>();
      final townCompleter = Completer<dynamic>();
      final repo = MSXXCardRepository(
        postHandler: ({required String path, Map<String, dynamic>? data}) {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return natCompleter.future;
          }
          if (path == '/api/xcard/card/v2/region-options') {
            return townCompleter.future;
          }
          return Future<dynamic>.value(const <dynamic>[]);
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '4096360800347564',
        repository: repo,
      );

      final loadFuture = ctrl.loadInitialRegions();
      expect(ctrl.isLoadingNationalities.value, isTrue);
      expect(ctrl.isLoadingRegions.value, isTrue);
      expect(ctrl.countries, isEmpty);

      // 快接口 nationality-list 先返回：国籍列表立即就绪且第一步 loading 解除，保持待选状态
      natCompleter.complete(['SG', 'HK']);
      await Future<void>.delayed(Duration.zero);
      expect(ctrl.isLoadingNationalities.value, isFalse);
      expect(ctrl.isLoadingRegions.value, isTrue);
      expect(ctrl.countryCode.value, isEmpty);
      expect(ctrl.countries.length, 2);

      // 慢接口 region-options 随后返回：整体加载结束
      townCompleter.complete(const <dynamic>[]);
      await loadFuture;
      expect(ctrl.isLoadingRegions.value, isFalse);
    });

    test('areaCountries 与 setAreaCountry 对齐 Web 端区号列表并支持独立切换 phoneRegion',
        () async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['AR', 'AT', 'AN'];
          }
          return const <dynamic>[];
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '4096360800347564',
        repository: repo,
      );
      await ctrl.loadInitialRegions();

      // 初始未选择任何国籍与手机区号，选择国籍不会强制覆写手机区号
      expect(ctrl.countryCode.value, isEmpty);
      expect(ctrl.phoneRegion.value, isEmpty);
      expect(ctrl.areaCode.value, isEmpty);
      ctrl.setCountryCode('AR');
      expect(ctrl.countryCode.value, 'AR');
      expect(ctrl.phoneRegion.value, isEmpty);
      expect(ctrl.areaCode.value, isEmpty);

      // areaCountries 仅保留带有效区号的国家（过滤无区号的 AN）
      expect(ctrl.areaCountries.map((e) => e.code).toList(), ['AR', 'AT']);

      // 独立切换手机区号时更新 phoneRegion 与 areaCode，不改动国籍 countryCode
      final austria = ctrl.areaCountries.singleWhere((e) => e.code == 'AT');
      ctrl.setAreaCountry(austria);
      expect(ctrl.countryCode.value, 'AR');
      expect(ctrl.phoneRegion.value, 'AT');
      expect(ctrl.areaCode.value, '+43');
    });

    test('setExpiryLongTerm 对齐 Web 顺延 30 年复用 idNoExpiryDate 提交且取消勾选恢复原到期日',
        () async {
      Map<String, dynamic>? capturedPayload;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/created') {
            capturedPayload = data;
            return {'code': 0, 'msg': 'ok'};
          }
          return const <dynamic>[];
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        initialEmail: 'user@msx.com',
        repository: repo,
      );
      ctrl.setCountryCode('HK');
      ctrl.setResidenceCountry('HK');
      ctrl.setAreaCountry(
        MSXXCardOpenCardRegionHelper.findCountryByCode('HK')!,
      );
      ctrl.updateField('firstName', 'San');
      ctrl.updateField('lastName', 'Zhang');
      ctrl.updateField('gender', 'M');
      ctrl.updateField('birthday', '1995-05-20');
      ctrl.updateField('mobile', '91234567');
      ctrl.updateField('street', '123 Nathan Road Kowloon');
      ctrl.updateField('city', 'Mong Kok');
      ctrl.updateField('stateName', 'Kowloon');
      ctrl.updateField('zip', '999077');
      ctrl.updateField('documentType', 'PASSPORT');
      ctrl.updateField('certificateNumber', 'A123456(7)');
      ctrl.updateField('issueDate', '2022-01-10');
      ctrl.photoUrls['front'] = 'https://s3/front.png';
      ctrl.photoUrls['back'] = 'https://s3/back.png';
      ctrl.photoUrls['face'] = 'https://s3/face.png';

      final fixedNow = DateTime(2026, 11, 12);

      // 未填 expiryDate 时校验失败并记录 expiryDate 错误
      expect(ctrl.validateForm(now: fixedNow), isFalse);
      expect(ctrl.errors['expiryDate'], 'error_expiry_required');

      // 勾选“长期”后立即清除 expiryDate 错误，顺延 30 年并通过校验，请求体复用 idNoExpiryDate 且无冗余字段
      ctrl.setExpiryLongTerm(true, now: fixedNow);
      expect(ctrl.expiryLongTerm.value, isTrue);
      expect(ctrl.errors.containsKey('expiryDate'), isFalse);
      expect(ctrl.resolveEffectiveExpiryDate(now: fixedNow), '2056-11-12');

      final longTermRes = await ctrl.submitHolder(now: fixedNow);
      expect(longTermRes.isSuccess, isTrue);
      expect(capturedPayload!['idNoExpiryDate'], '2056-11-12');
      expect(capturedPayload!.containsKey('expiryLongTerm'), isFalse);
      expect(capturedPayload!.containsKey('isLongTerm'), isFalse);

      // 未填手动日期直接取消勾选“长期”时立即恢复到期日必填报错
      ctrl.setExpiryLongTerm(false, now: fixedNow);
      expect(ctrl.expiryLongTerm.value, isFalse);
      expect(ctrl.errors['expiryDate'], 'error_expiry_required');

      // 先手动选择到期日，再勾选/取消勾选“长期”，应保留并恢复原手动日期
      ctrl.updateField('expiryDate', '2031-03-01', now: fixedNow);
      ctrl.setExpiryLongTerm(true, now: fixedNow);
      expect(ctrl.resolveEffectiveExpiryDate(now: fixedNow), '2056-11-12');
      ctrl.setExpiryLongTerm(false, now: fixedNow);
      expect(ctrl.errors.containsKey('expiryDate'), isFalse);
      expect(ctrl.resolveEffectiveExpiryDate(now: fixedNow), '2031-03-01');

      final manualRes = await ctrl.submitHolder(now: fixedNow);
      expect(manualRes.isSuccess, isTrue);
      expect(capturedPayload!['idNoExpiryDate'], '2031-03-01');
    });

    test('updateField、setAreaCountry 与 setStateName 在输入/选择时实时更新错误并联动省市与日期',
        () async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['HK', 'US'];
          }
          if (path == '/api/xcard/card/v2/region-options') {
            return [
              {
                'code': 'HK-KLN',
                'name': 'Kowloon',
                'country': 'HK',
                'parentCode': '0',
                'children': [
                  {
                    'code': 'HK-KLN-01',
                    'name': 'Mong Kok',
                    'country': 'HK',
                    'parentCode': 'HK-KLN',
                  },
                ],
              },
              {
                'code': 'HK-HKI',
                'name': 'Hong Kong Island',
                'country': 'HK',
                'parentCode': '0',
                'children': [
                  {
                    'code': 'HK-HKI-01',
                    'name': 'Central',
                    'country': 'HK',
                    'parentCode': 'HK-HKI',
                  },
                ],
              },
            ];
          }
          return const <dynamic>[];
        },
      );
      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        repository: repo,
      );
      await ctrl.loadInitialRegions();
      ctrl.setResidenceCountry('HK');
      ctrl.setAreaCountry(
        ctrl.areaCountries.singleWhere((e) => e.code == 'HK'),
      );
      final fixedNow = DateTime(2026, 11, 12);

      // 1. 姓名、街道、邮编输入非法字符时实时报错，修正后立即消除，清空后报必填
      ctrl.updateField('lastName', '123');
      expect(ctrl.errors['lastName'], 'error_last_name_english');
      ctrl.updateField('lastName', 'Chan');
      expect(ctrl.errors.containsKey('lastName'), isFalse);
      ctrl.updateField('lastName', '');
      expect(ctrl.errors['lastName'], 'error_last_name_required');

      ctrl.updateField('street', 'S' * 41);
      expect(ctrl.errors['street'], 'error_street_format');
      ctrl.updateField('street', '88 Queensway');
      expect(ctrl.errors.containsKey('street'), isFalse);

      ctrl.updateField('zip', '12');
      expect(ctrl.errors['zip'], 'error_zip_format');
      ctrl.updateField('zip', '999077');
      expect(ctrl.errors.containsKey('zip'), isFalse);

      // 2. 手机号输入与切换区号时实时按国家地区重验
      ctrl.updateField('mobile', '91234567');
      expect(ctrl.errors.containsKey('mobile'), isFalse);
      final usOption = ctrl.areaCountries.singleWhere((e) => e.code == 'US');
      ctrl.setAreaCountry(usOption);
      expect(ctrl.errors['mobile'], 'error_mobile_format');
      ctrl.updateField('mobile', '2025550123');
      expect(ctrl.errors.containsKey('mobile'), isFalse);

      // 3. 州/省输入中文实时报英文错误；从 Kowloon 切换至 Hong Kong Island 时自动清空已选城市
      ctrl.setStateName('Kowloon');
      ctrl.updateField('city', 'Mong Kok');
      expect(ctrl.city.value, 'Mong Kok');
      ctrl.updateField('stateName', '九龙');
      expect(ctrl.errors['stateName'], 'error_state_ascii');
      expect(ctrl.city.value, isEmpty);
      ctrl.setStateName('Hong Kong Island');
      expect(ctrl.errors.containsKey('stateName'), isFalse);

      // 4. 证件办理时间与到期时间双向实时联动
      ctrl.updateField('issueDate', '2026-11-10', now: fixedNow);
      expect(ctrl.errors.containsKey('issueDate'), isFalse);
      ctrl.updateField('expiryDate', '2026-11-10', now: fixedNow);
      expect(ctrl.errors['expiryDate'], 'error_expiry_future');
      expect(ctrl.errors['issueDate'], 'error_issue_before_expiry');
      ctrl.updateField('expiryDate', '2026-11-20', now: fixedNow);
      expect(ctrl.errors.containsKey('expiryDate'), isFalse);
      expect(ctrl.errors.containsKey('issueDate'), isFalse);
    });
  });
}
