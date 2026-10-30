import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData, MultipartFile, Response;
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_compliance_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 捕获 Dio 请求的内存适配器，用于验证 `/ex/user/file/upload` 网关路径、`FormData(type=XCARD, file)` 与响应解包契约
class _CapturingHttpClientAdapter implements HttpClientAdapter {
  RequestOptions? lastOptions;
  int statusCode = 200;
  Map<String, dynamic> responseJson = <String, dynamic>{
    'code': 200,
    'msg': 'Success.',
    'msgInfo': <String, dynamic>{
      'template': 'Success.',
      'args': null,
      'code': null,
    },
    'data': <String>[
      'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/e278a8cf-1793102558032.png',
    ],
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return ResponseBody.fromString(
      jsonEncode(responseJson),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// 隔离系统相册/相机的测试桩 ImagePicker，按顺序返回内存 XFile
class _FakeImagePicker extends ImagePicker {
  final List<XFile?> queue;

  _FakeImagePicker(this.queue);

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    if (queue.isEmpty) return null;
    return queue.removeAt(0);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 1x1 合法 PNG 字节（魔数 89 50 4E 47）
  final Uint8List samplePngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );

  // 最小 JPEG 魔数字节头（FF D8 FF E0）
  final Uint8List sampleJpegBytes =
      Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]);

  group('MSXGlobalTransferRepository.uploadXCardFile 网关上传契约测试', () {
    test(
        '默认通过 MSXRequest.upload 发送 POST /ex/user/file/upload (type=XCARD) 并解包 data[0]',
        () async {
      final adapter = _CapturingHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final request = MSXRequest.forTesting(dio, host: 'demo.msxzcun.click');
      final repo = MSXGlobalTransferRepository(request: request);

      final url = await repo.uploadXCardFile(
        bytes: samplePngBytes,
        fileName: 'test.png',
        mimeType: 'image/png',
      );

      expect(
        url,
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/e278a8cf-1793102558032.png',
      );
      expect(adapter.lastOptions?.method, 'POST');
      expect(
        adapter.lastOptions?.uri.toString(),
        'https://demo.msxzcun.click/ex/user/file/upload',
      );

      final sentData = adapter.lastOptions?.data;
      expect(sentData, isA<FormData>());
      final formData = sentData as FormData;
      expect(
        formData.fields.any((e) => e.key == 'type' && e.value == 'XCARD'),
        isTrue,
      );
      expect(formData.files.length, 1);
      expect(formData.files.first.key, 'file');
      expect(formData.files.first.value.filename, 'test.png');
      expect(
        formData.files.first.value.contentType.toString(),
        'image/png',
      );
    });

    test('normalizeUploadFileName 自动补齐缺失后缀、修正已转码 HEIC 并拦截非白名单扩展名', () {
      // 1. 无后缀文件名：根据 PNG 魔数补齐 .png，避免后端无后缀空值报错
      expect(
        MSXGlobalTransferRepository.normalizeUploadFileName(
          'content_uri_12345',
          bytes: samplePngBytes,
        ),
        'content_uri_12345.png',
      );

      // 2. 空文件名或尾随点号：根据 MIME 或默认补齐后缀
      expect(
        MSXGlobalTransferRepository.normalizeUploadFileName(
          'scan_doc.',
          mimeType: 'application/pdf',
        ),
        'scan_doc.pdf',
      );
      final emptyNormalized =
          MSXGlobalTransferRepository.normalizeUploadFileName('');
      expect(emptyNormalized.endsWith('.jpg'), isTrue);
      expect(emptyNormalized.indexOf('.'), greaterThan(0));

      // 3. 以点开头的隐藏文件名：自动补齐非空文件名前缀
      final dotOnlyExt =
          MSXGlobalTransferRepository.normalizeUploadFileName('.webp');
      expect(dotOnlyExt.endsWith('.webp'), isTrue);
      expect(dotOnlyExt.indexOf('.'), greaterThan(0));

      // 4. iOS 相册文件名保留 .HEIC 但字节已由 ImagePicker 转码为 JPEG 时自动修正为 .jpg
      expect(
        MSXGlobalTransferRepository.normalizeUploadFileName(
          '/var/mobile/Containers/Data/tmp/IMG_2099.HEIC',
          bytes: sampleJpegBytes,
          mimeType: 'image/heic',
        ),
        'IMG_2099.jpg',
      );

      // 5. 未转码的裸 HEIC 或非白名单扩展名（.exe / .svg）：直接抛出 upload_invalid_file_type
      expect(
        () => MSXGlobalTransferRepository.normalizeUploadFileName(
          'raw_unconverted.heic',
          bytes: Uint8List.fromList(<int>[0x00, 0x00, 0x00, 0x18]),
          mimeType: 'image/heic',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_invalid_file_type'),
        ),
      );
      expect(
        () =>
            MSXGlobalTransferRepository.normalizeUploadFileName('payload.exe'),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_invalid_file_type'),
        ),
      );

      // 6. 白名单大小写扩展名正常放行
      expect(
        MSXGlobalTransferRepository.normalizeUploadFileName('ID_CARD.JPEG'),
        'ID_CARD.JPEG',
      );
    });

    test('前置拦截空文件与超过 50MB 文件，不发起网络请求且不消耗服务端频率配额', () async {
      bool networkCalled = false;
      final repo = MSXGlobalTransferRepository(
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) async {
          networkCalled = true;
          return const <String>[];
        },
      );

      await expectLater(
        () => repo.uploadXCardFile(
          bytes: Uint8List(0),
          fileName: 'empty.png',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_file_empty'),
        ),
      );

      final oversized =
          Uint8List(MSXGlobalTransferRepository.maxUploadFileBytes + 1);
      await expectLater(
        () => repo.uploadXCardFile(
          bytes: oversized,
          fileName: 'huge.jpg',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_file_too_large'),
        ),
      );

      expect(networkCalled, isFalse);
    });

    test('正确解析后端失败响应（msg / msgInfo.template / 空 data 数组）并映射多语言提示', () async {
      final adapter = _CapturingHttpClientAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final request = MSXRequest.forTesting(dio, host: 'demo.msxzcun.click');
      final repo = MSXGlobalTransferRepository(request: request);

      // 场景 1：后端通过 msgInfo.template 返回限流错误（msg 为空，data 为空数组）
      adapter.responseJson = <String, dynamic>{
        'code': 500,
        'msg': '',
        'msgInfo': <String, dynamic>{
          'template': 'The operation is too frequent, please try again later',
          'args': null,
          'code': null,
        },
        'data': const <String>[],
      };

      MSXXCardFileUploadException? rateLimitErr;
      try {
        await repo.uploadXCardFile(
          bytes: samplePngBytes,
          fileName: 'id.png',
        );
      } on MSXXCardFileUploadException catch (e) {
        rateLimitErr = e;
      }
      expect(rateLimitErr, isNotNull);
      expect(rateLimitErr!.trKey, 'upload_too_frequent');
      expect(
        MSXGlobalTransferStrings.resolveUploadErrorToast(null, rateLimitErr),
        '操作过于频繁，请稍后再试',
      );

      // 场景 2：即使 code=200 但 data 为空数组，也必须判定为上传失败而不能静默返回空字符串
      adapter.responseJson = <String, dynamic>{
        'code': 200,
        'msg': 'Success.',
        'data': const <String>[],
      };
      await expectLater(
        () => repo.uploadXCardFile(
          bytes: samplePngBytes,
          fileName: 'id.png',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_failed_retry'),
        ),
      );
    });

    test('401 Token 失效时保留 MSXJCBizError.unauthorized 供全局统一鉴权登出跳转', () async {
      bool? errorHandlerIntercepted;
      final repo = MSXGlobalTransferRepository(
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) async {
          final authErr = MSXJCBizError.unauthorized(
            requestOptions: RequestOptions(path: path),
            code: '401',
            reason: 'Token expire.',
          );
          errorHandlerIntercepted = apiErrorHandler?.call(authErr);
          throw authErr;
        },
      );

      Object? caught;
      try {
        await repo.uploadXCardFile(
          bytes: samplePngBytes,
          fileName: 'id.png',
        );
      } catch (e) {
        caught = e;
      }

      // apiErrorHandler 对 401 必须返回 false（交给全局鉴权处理），且异常保持 unauthorized 类型
      expect(errorHandlerIntercepted, isFalse);
      expect(caught, isA<MSXJCBizError>());
      expect(
        MSXGlobalTransferRepository.isUnauthorizedUploadError(caught!),
        isTrue,
      );
    });
  });

  group('全球速汇 KYC 与合规页面 /ex/user/file/upload (type=XCARD) 交互测试', () {
    late Directory tempDir;
    late File tempImgFile;

    setUp(() {
      Get.reset();
      tempDir = Directory.systemTemp.createTempSync('msx_xcard_upload_test_');
      tempImgFile = File('${tempDir.path}/sample_id.png')
        ..writeAsBytesSync(samplePngBytes);
    });

    tearDown(() {
      Get.reset();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets(
        'MSXGlobalTransferPayerKycPage 通过 /ex/user/file/upload (type=XCARD) 上传护照照片并提交 URL',
        (tester) async {
      final uploadedFileNames = <String>[];
      final uploadedTypes = <String>[];
      Map<String, dynamic>? submittedPayerPayload;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/kyc/upsertClientSender') {
            submittedPayerPayload = data;
            return <String, dynamic>{'id': 88};
          }
          return null;
        },
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) async {
          expect(path, '/ex/user/file/upload');
          final typeField =
              formData.fields.firstWhere((e) => e.key == 'type').value;
          final fileEntry = formData.files.firstWhere((e) => e.key == 'file');
          final filename = fileEntry.value.filename ?? '';
          uploadedTypes.add(typeField);
          uploadedFileNames.add(filename);
          return <String>[
            'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/$filename',
          ];
        },
      );

      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      ctrl.selectedCurrency.value = <String, dynamic>{'payoutCurrency': 'AUD'};

      final passportFrontFile = File('${tempDir.path}/passport_front.png')
        ..writeAsBytesSync(samplePngBytes);
      final selfiePersonFile = File('${tempDir.path}/selfie_person')
        ..writeAsBytesSync(samplePngBytes);

      final picker = _FakeImagePicker(<XFile?>[
        XFile.fromData(
          samplePngBytes,
          name: 'passport_front.png',
          mimeType: 'image/png',
          path: passportFrontFile.path,
        ),
        // 模拟部分 Android 机型返回无后缀文件名，验证自动补齐 .png 后再上传
        XFile.fromData(
          samplePngBytes,
          name: 'selfie_person',
          mimeType: 'image/png',
          path: selfiePersonFile.path,
        ),
      ]);

      final mockPayer = <String, dynamic>{
        'id': 88,
        'firstName': 'San',
        'lastName': 'Zhang',
        'email': 'zhangsan@example.com',
        'mobileAreaCode': '86',
        'mobileNumber': '13800138000',
        'extData': <String, dynamic>{
          'dateOfBirth': '1990-01-01',
          'nationality': 'CHN',
          'idType': 'PASSPORT',
          'idNumber': 'E12345678',
          'country': 'CHN',
          'cardFrontUrl': '',
        },
      };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const <Locale>[Locale('zh'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(
            repository: repo,
            imagePicker: picker,
            arguments: <String, dynamic>{'payer': mockPayer},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 进入步骤 2（照片上传）
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(find.text('选择照片'), findsNWidgets(2));

      // 上传护照正面
      await tester.tap(find.text('选择照片').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();

      // 上传无后缀名的人像照
      expect(find.text('选择照片'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('选择照片'), 120);
      await tester.tap(find.text('选择照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();

      expect(uploadedTypes, const <String>['XCARD', 'XCARD']);
      expect(
        uploadedFileNames,
        const <String>['passport_front.png', 'selfie_person.png'],
      );
      expect(find.text('选择照片'), findsNothing);

      await tester.tap(find.text('提交'));
      await tester.pumpAndSettle();

      expect(submittedPayerPayload, isNotNull);
      expect(
        submittedPayerPayload!['cardPassportUrl'],
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/passport_front.png',
      );
      expect(
        submittedPayerPayload!['cardPersonUrl'],
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/selfie_person.png',
      );
      expect(submittedPayerPayload!['payoutCurrency'], 'AUD');
    });

    testWidgets('MSXGlobalTransferPayerKycPage 上传失败或中途取消/重新上传时正确清理状态并防止迟到结果覆盖',
        (tester) async {
      bool upsertCalled = false;
      final firstUploadCompleter = Completer<dynamic>();
      int uploadCallCount = 0;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/kyc/upsertClientSender') {
            upsertCalled = true;
          }
          return null;
        },
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) {
          uploadCallCount++;
          if (uploadCallCount == 1) {
            return firstUploadCompleter.future;
          }
          return Future<dynamic>.error(
            const MSXXCardFileUploadException(
              message: 'The operation is too frequent, please try again later',
              trKey: 'upload_too_frequent',
            ),
          );
        },
      );

      final picker = _FakeImagePicker(<XFile?>[
        XFile.fromData(
          samplePngBytes,
          name: 'slow.png',
          mimeType: 'image/png',
          path: tempImgFile.path,
        ),
        XFile.fromData(
          samplePngBytes,
          name: 'rate_limited.png',
          mimeType: 'image/png',
          path: tempImgFile.path,
        ),
      ]);

      final mockPayer = <String, dynamic>{
        'firstName': 'San',
        'lastName': 'Zhang',
        'email': 'zhangsan@example.com',
        'mobileAreaCode': '86',
        'mobileNumber': '13800138000',
        'extData': <String, dynamic>{
          'dateOfBirth': '1990-01-01',
          'nationality': 'CHN',
          'idType': 'PASSPORT',
          'idNumber': 'E12345678',
          'country': 'CHN',
        },
      };

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const <Locale>[Locale('zh'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: MSXGlobalTransferPayerKycPage(
            repository: repo,
            imagePicker: picker,
            arguments: <String, dynamic>{'payer': mockPayer},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 第 1 次点击上传处于在途 loading 状态
      await tester.tap(find.text('选择照片').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // 第 1 次上传最终报错失败：loading 解除、卡片恢复为未上传状态
      firstUploadCompleter.completeError(
        const MSXXCardFileUploadException(
          message: 'System error',
          trKey: 'upload_failed_retry',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('选择照片'), findsNWidgets(2));

      // 第 2 次触发限流错误同样恢复未上传状态，且点击“提交”不会发起保存请求
      await tester.tap(find.text('选择照片').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();
      expect(find.text('选择照片'), findsNWidgets(2));

      await tester.tap(find.text('提交'));
      await tester.pumpAndSettle();
      expect(upsertCalled, isFalse);
    });

    testWidgets(
        'MSXGlobalTransferPayeeKycPage 编辑回显忽略空 cardFrontUrl 并通过 /ex/user/file/upload (type=XCARD) 补传人像照',
        (tester) async {
      final uploadedFiles = <String>[];
      Map<String, dynamic>? submittedPayeePayload;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/kyc/upsertClientReceiver') {
            submittedPayeePayload = data;
            return <String, dynamic>{'id': 99};
          }
          return <String, dynamic>{};
        },
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) async {
          expect(path, '/ex/user/file/upload');
          expect(
            formData.fields.any((e) => e.key == 'type' && e.value == 'XCARD'),
            isTrue,
          );
          final filename = formData.files.first.value.filename ?? 'doc.png';
          uploadedFiles.add(filename);
          return <String>[
            'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/$filename',
          ];
        },
      );

      final payeeSelfieFile = File('${tempDir.path}/payee_selfie.png')
        ..writeAsBytesSync(samplePngBytes);
      final payeePicker = _FakeImagePicker(<XFile?>[
        XFile.fromData(
          samplePngBytes,
          name: 'payee_selfie.png',
          mimeType: 'image/png',
          path: payeeSelfieFile.path,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const <Locale>[Locale('zh'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (navCtx) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(navCtx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MSXGlobalTransferPayeeKycPage(
                        repository: repo,
                        imagePicker: payeePicker,
                        arguments: const <String, dynamic>{
                          'payee': <String, dynamic>{
                            'id': 99,
                            'firstName': 'John',
                            'lastName': 'Doe',
                            'extData': <String, dynamic>{
                              'receiverBankAccountNumber': '6222029999',
                              'receiverBankName': 'BOC',
                              'receiverIdType': 'PASSPORT',
                              'cardFrontUrl': '',
                              'cardPassportUrl':
                                  'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/existing_pass.png',
                            },
                          },
                        },
                      ),
                    ),
                  );
                },
                child: const Text('打开收款人编辑'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开收款人编辑'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      // 护照正面已回显，仅人像照 1 个槽位显示“选择照片”
      expect(find.text('选择照片'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('选择照片'), 120);
      await tester.tap(find.text('选择照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('提交'));
      await tester.pumpAndSettle();
      expect(uploadedFiles, const <String>['payee_selfie.png']);
      expect(submittedPayeePayload, isNotNull);
      expect(
        submittedPayeePayload!['cardPassportUrl'],
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/existing_pass.png',
      );
      expect(
        submittedPayeePayload!['cardPersonUrl'],
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/payee_selfie.png',
      );
    });

    testWidgets(
        'MSXGlobalTransferCompliancePage 合规材料 file 字段复用 /ex/user/file/upload (type=XCARD) 并提交 URL',
        (tester) async {
      final uploadedFiles = <String>[];
      Map<String, dynamic>? submittedRfiPayload;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/submitRfi') {
            submittedRfiPayload = data;
            return <String, dynamic>{'code': 0, 'success': true};
          }
          return <String, dynamic>{};
        },
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) async {
          expect(path, '/ex/user/file/upload');
          expect(
            formData.fields.any((e) => e.key == 'type' && e.value == 'XCARD'),
            isTrue,
          );
          final filename = formData.files.first.value.filename ?? 'doc.png';
          uploadedFiles.add(filename);
          return <String>[
            'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/$filename',
          ];
        },
      );

      final rfiProofFile = File('${tempDir.path}/rfi_proof.png')
        ..writeAsBytesSync(samplePngBytes);
      final rfiPicker = _FakeImagePicker(<XFile?>[
        XFile.fromData(
          samplePngBytes,
          name: 'rfi_proof.png',
          mimeType: 'image/png',
          path: rfiProofFile.path,
        ),
      ]);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('zh'),
          supportedLocales: const <Locale>[Locale('zh'), Locale('en')],
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (navCtx) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  Navigator.of(navCtx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MSXGlobalTransferCompliancePage(
                        repository: repo,
                        imagePicker: rfiPicker,
                        arguments: const <String, dynamic>{
                          'orderNo': 'ORD_RFI_XCARD_01',
                          'rfiInfos': <Map<String, dynamic>>[
                            <String, dynamic>{
                              'rfiId': 501,
                              'customerType': 'sender',
                              'rfiFieldInfo': <String, dynamic>{
                                'fieldName': 'identityDocument',
                                'fieldTitle': '身份证明文件',
                                'fieldType': 'file',
                                'required': true,
                                'sorting': 1,
                              },
                            },
                          ],
                        },
                      ),
                    ),
                  );
                },
                child: const Text('打开合规资料页'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开合规资料页'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('选择照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();

      expect(uploadedFiles, const <String>['rfi_proof.png']);
      await tester.tap(find.byKey(const Key('compliance_submit_btn')));
      await tester.pumpAndSettle();

      expect(submittedRfiPayload, isNotNull);
      expect(submittedRfiPayload!['orderNo'], 'ORD_RFI_XCARD_01');
      expect(
        submittedRfiPayload!['rfiInfos'],
        const <Map<String, dynamic>>[
          <String, dynamic>{
            'rfiId': 501,
            'rfiValue':
                'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/rfi_proof.png',
          },
        ],
      );
    });
  });
}
