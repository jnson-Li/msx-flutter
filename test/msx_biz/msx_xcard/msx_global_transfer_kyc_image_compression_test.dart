import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData, MultipartFile, Response;
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_image_compression_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';

/// 记录选图参数并按队列返回模拟文件的 ImagePicker 测试桩
class _RecordingImagePicker extends ImagePicker {
  final List<XFile?> queue;
  double? lastMaxWidth;
  double? lastMaxHeight;
  int? lastImageQuality;

  _RecordingImagePicker(this.queue);

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    lastMaxWidth = maxWidth;
    lastMaxHeight = maxHeight;
    lastImageQuality = imageQuality;
    if (queue.isEmpty) return null;
    return queue.removeAt(0);
  }
}

/// 生成超过 2MB（900x800 24-bit = 2,160,054 字节）的合法未压缩 BMP 图像用于真实解码压缩测试
Uint8List _buildOversizedBmpBytes({int width = 900, int height = 800}) {
  final int rowStride = ((width * 3 + 3) ~/ 4) * 4;
  final int pixelBytes = rowStride * height;
  final int fileSize = 54 + pixelBytes;
  final bytes = Uint8List(fileSize);
  final header = ByteData.sublistView(bytes, 0, 54);

  // BITMAPFILEHEADER (14 bytes)
  bytes[0] = 0x42; // 'B'
  bytes[1] = 0x4D; // 'M'
  header.setUint32(2, fileSize, Endian.little);
  header.setUint32(10, 54, Endian.little);

  // BITMAPINFOHEADER (40 bytes)
  header.setUint32(14, 40, Endian.little);
  header.setInt32(18, width, Endian.little);
  header.setInt32(22, height, Endian.little);
  header.setUint16(26, 1, Endian.little);
  header.setUint16(28, 24, Endian.little);
  header.setUint32(30, 0, Endian.little);
  header.setUint32(34, pixelBytes, Endian.little);

  for (int y = 0; y < height; y++) {
    final int rowOffset = 54 + y * rowStride;
    for (int x = 0; x < width; x++) {
      final int px = rowOffset + x * 3;
      bytes[px] = (x + y) & 0xFF;
      bytes[px + 1] = (x * 2) & 0xFF;
      bytes[px + 2] = (y * 2) & 0xFF;
    }
  }
  return bytes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Uint8List samplePngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  );

  group('MSXKycImageCompressionHelper 4080px + 2MB 压缩单元测试', () {
    test('不超过 2MB 的合法图片原样放行，不触发重编码', () async {
      final prepared = await MSXKycImageCompressionHelper.prepareImageForUpload(
        bytes: samplePngBytes,
        fileName: 'id_front.png',
        mimeType: 'image/png',
      );
      expect(prepared.wasCompressed, isFalse);
      expect(prepared.fileName, 'id_front.png');
      expect(prepared.mimeType, 'image/png');
      expect(prepared.bytes.length, samplePngBytes.length);
    });

    test('超过 2MB 的图片自动按比例压缩至 2MB 以内并输出合法 PNG 字节流', () async {
      final oversizedBmp = _buildOversizedBmpBytes();
      expect(
        oversizedBmp.length,
        greaterThan(MSXKycImageCompressionHelper.maxTargetImageBytes),
      );

      final prepared = await MSXKycImageCompressionHelper.prepareImageForUpload(
        bytes: oversizedBmp,
        fileName: 'large_scan.bmp',
        mimeType: 'image/bmp',
      );
      expect(prepared.wasCompressed, isTrue);
      expect(prepared.fileName, 'compressed.png');
      expect(prepared.mimeType, 'image/png');
      expect(
        prepared.bytes.length,
        lessThanOrEqualTo(MSXKycImageCompressionHelper.maxTargetImageBytes),
      );
      expect(prepared.bytes.sublist(0, 4), const <int>[0x89, 0x50, 0x4E, 0x47]);
    });

    test('拦截空文件及非 image/* 类型（PDF/视频）', () async {
      await expectLater(
        () => MSXKycImageCompressionHelper.prepareImageForUpload(
          bytes: Uint8List(0),
          fileName: 'empty.jpg',
          mimeType: 'image/jpeg',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_file_empty'),
        ),
      );

      final pdfBytes = Uint8List.fromList(<int>[0x25, 0x50, 0x44, 0x46, 0x2D]);
      await expectLater(
        () => MSXKycImageCompressionHelper.prepareImageForUpload(
          bytes: pdfBytes,
          fileName: 'statement.pdf',
          mimeType: 'application/pdf',
        ),
        throwsA(
          isA<MSXXCardFileUploadException>()
              .having((e) => e.trKey, 'trKey', 'upload_invalid_file_type'),
        ),
      );
    });
  });

  group('全球速汇付款人/收款人 KYC 页面 4080px + 2MB 压缩与失败回滚测试', () {
    late Directory tempDir;

    setUp(() {
      Get.reset();
      tempDir = Directory.systemTemp.createTempSync('msx_gt_kyc_compress_');
    });

    tearDown(() {
      Get.reset();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    testWidgets(
        'MSXGlobalTransferPayerKycPage 选图传入 4080px 上限，超 2MB 自动压缩上传，重传失败清空已存地址',
        (tester) async {
      final uploadedSizes = <int>[];
      final uploadedNames = <String>[];
      bool shouldFailUpload = false;
      bool upsertCalled = false;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/kyc/upsertClientSender') {
            upsertCalled = true;
            return <String, dynamic>{'id': 1};
          }
          return null;
        },
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) async {
          if (shouldFailUpload) {
            throw const MSXXCardFileUploadException(
              message: 'System error',
              trKey: 'upload_failed_retry',
            );
          }
          final file = formData.files.first.value;
          uploadedSizes.add(file.length);
          uploadedNames.add(file.filename ?? '');
          return <String>[
            'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/${file.filename}',
          ];
        },
      );

      final oversizedDummy =
          Uint8List(MSXKycImageCompressionHelper.maxTargetImageBytes + 512)
            ..[0] = 0xFF
            ..[1] = 0xD8
            ..[2] = 0xFF;
      final largeFile = File('${tempDir.path}/payer_large.jpg')
        ..writeAsBytesSync(oversizedDummy);
      final personFile = File('${tempDir.path}/payer_person.png')
        ..writeAsBytesSync(samplePngBytes);

      final picker = _RecordingImagePicker(<XFile?>[
        XFile.fromData(
          oversizedDummy,
          name: 'payer_large.jpg',
          mimeType: 'image/jpeg',
          path: largeFile.path,
        ),
        XFile.fromData(
          samplePngBytes,
          name: 'payer_person.png',
          mimeType: 'image/png',
          path: personFile.path,
        ),
        XFile.fromData(
          samplePngBytes,
          name: 'payer_reupload_fail.png',
          mimeType: 'image/png',
          path: personFile.path,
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
          home: MSXGlobalTransferPayerKycPage(
            repository: repo,
            imagePicker: picker,
            imagePrepareHandler: ({
              required bytes,
              required fileName,
              mimeType,
            }) async {
              MSXKycImageCompressionHelper.validateIsImageFile(
                bytes: bytes,
                fileName: fileName,
                mimeType: mimeType,
              );
              if (bytes.length >
                  MSXKycImageCompressionHelper.maxTargetImageBytes) {
                return MSXPreparedKycUploadImage(
                  bytes: samplePngBytes,
                  fileName: 'compressed.png',
                  mimeType: 'image/png',
                  wasCompressed: true,
                );
              }
              return MSXPreparedKycUploadImage(
                bytes: bytes,
                fileName: fileName,
                mimeType: mimeType,
              );
            },
            arguments: const <String, dynamic>{
              'payer': <String, dynamic>{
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
              },
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      // 1. 选择超 2MB 护照图：校验传入 4080px 上限并上传压缩后的 compressed.png
      await tester.tap(find.text('选择照片').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();

      expect(picker.lastMaxWidth, 4080);
      expect(picker.lastMaxHeight, 4080);
      expect(picker.lastImageQuality, 70);
      expect(uploadedNames, const <String>['compressed.png']);
      expect(
        uploadedSizes.single,
        lessThanOrEqualTo(MSXKycImageCompressionHelper.maxTargetImageBytes),
      );

      // 2. 上传人像图成功
      await tester.scrollUntilVisible(find.text('选择照片'), 120);
      await tester.tap(find.text('选择照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();
      expect(find.text('选择照片'), findsNothing);

      // 3. 点击已上传卡片触发重新上传且服务端失败：应同时清除预览与已存 URL，阻止提交
      shouldFailUpload = true;
      await tester.tap(find.byIcon(Icons.close).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('选择照片').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('提交'));
      await tester.pumpAndSettle();
      expect(upsertCalled, isFalse);
    });

    testWidgets(
        'MSXGlobalTransferPayeeKycPage 选图传入 4080px 上限并支持超 2MB 图片自动压缩后上传',
        (tester) async {
      final uploadedNames = <String>[];
      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async =>
            <String, dynamic>{'id': 99},
        uploadHandler: ({
          required path,
          required formData,
          apiErrorHandler,
        }) async {
          final file = formData.files.first.value;
          expect(
            file.length,
            lessThanOrEqualTo(MSXKycImageCompressionHelper.maxTargetImageBytes),
          );
          uploadedNames.add(file.filename ?? '');
          return <String>[
            'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/${file.filename}',
          ];
        },
      );

      final oversizedDummy =
          Uint8List(MSXKycImageCompressionHelper.maxTargetImageBytes + 1024)
            ..[0] = 0xFF
            ..[1] = 0xD8
            ..[2] = 0xFF;
      final largePayeeFile = File('${tempDir.path}/payee_large.jpg')
        ..writeAsBytesSync(oversizedDummy);

      final picker = _RecordingImagePicker(<XFile?>[
        XFile.fromData(
          oversizedDummy,
          name: 'payee_large.jpg',
          mimeType: 'image/jpeg',
          path: largePayeeFile.path,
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
          home: MSXGlobalTransferPayeeKycPage(
            repository: repo,
            imagePicker: picker,
            imagePrepareHandler: ({
              required bytes,
              required fileName,
              mimeType,
            }) async {
              if (bytes.length >
                  MSXKycImageCompressionHelper.maxTargetImageBytes) {
                return MSXPreparedKycUploadImage(
                  bytes: samplePngBytes,
                  fileName: 'compressed.png',
                  mimeType: 'image/png',
                  wasCompressed: true,
                );
              }
              return MSXPreparedKycUploadImage(
                bytes: bytes,
                fileName: fileName,
                mimeType: mimeType,
              );
            },
            arguments: const <String, dynamic>{
              'payee': <String, dynamic>{
                'id': 99,
                'firstName': 'John',
                'lastName': 'Doe',
                'extData': <String, dynamic>{
                  'receiverBankAccountNumber': '6222029999',
                  'receiverBankName': 'BOC',
                  'receiverIdType': 'PASSPORT',
                  'cardPassportUrl':
                      'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/existing_pass.png',
                },
              },
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('选择照片'), 120);
      await tester.tap(find.text('选择照片'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('从相册选择'));
      await tester.pumpAndSettle();

      expect(picker.lastMaxWidth, 4080);
      expect(picker.lastMaxHeight, 4080);
      expect(picker.lastImageQuality, 70);
      expect(uploadedNames, const <String>['compressed.png']);
    });
  });
}
