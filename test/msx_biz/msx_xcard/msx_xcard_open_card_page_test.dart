import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_open_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_page.dart';

final Uint8List _samplePngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
);

class _FakeImagePicker extends ImagePicker {
  final List<XFile?> queue;
  double? lastMaxWidth;
  double? lastMaxHeight;
  int? lastImageQuality;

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
    lastMaxWidth = maxWidth;
    lastMaxHeight = maxHeight;
    lastImageQuality = imageQuality;
    if (queue.isEmpty) return null;
    return queue.removeAt(0);
  }
}

Widget _buildHostApp(Widget home) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: home,
  );
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    Get.reset();
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('MSXXCardOpenCardPage B2C 开卡分步表单页面测试', () {
    testWidgets('第一步选择国家与证件后点击下一步进入第二步并支持上传照片与提交申请', (tester) async {
      String? submittedCard;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['SG', 'HK'];
          }
          if (path == '/api/xcard/card/v2/region-options') {
            return [
              {
                'code': 'SG-01',
                'name': 'Central',
                'country': 'SG',
                'parentCode': '0',
                'children': [],
              },
            ];
          }
          if (path == '/api/xcard/card/v2/created') {
            return {'code': 0, 'msg': 'success'};
          }
          return null;
        },
      );
      final uploadRepo = MSXGlobalTransferRepository(
        uploadHandler: ({
          required String path,
          required dynamic formData,
          dynamic apiErrorHandler,
        }) async {
          return ['https://s3.msx.com/user/xcard/doc.png'];
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        repository: repo,
        uploadRepository: uploadRepo,
      );
      await ctrl.loadInitialRegions();
      ctrl.setCountryCode('SG');
      ctrl.setResidenceCountry('SG');

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardPage(
            controller: ctrl,
            onPickPhoto: (slotKey) async => MSXXCardPickedPhoto(
              bytes: _samplePngBytes,
              fileName: '$slotKey.png',
            ),
            onSubmittedSuccess: (cardNo) => submittedCard = cardNo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('选择国家或地区'), findsOneWidget);
      expect(find.text('新加坡'), findsWidgets);

      await tester.tap(find.byKey(const Key('xcard_open_card_next_step_btn')));
      await tester.pumpAndSettle();

      expect(find.text('提交身份证明材料'), findsOneWidget);
      expect(find.text('请选择性别'), findsOneWidget);

      final genderSelector =
          find.byKey(const Key('xcard_open_card_gender_selector'));
      await tester.ensureVisible(genderSelector);
      await tester.tap(genderSelector);
      await tester.pumpAndSettle();

      expect(find.text('男'), findsOneWidget);
      expect(find.text('女'), findsOneWidget);
      await tester.tap(find.text('男'));
      await tester.pumpAndSettle();
      expect(ctrl.gender.value, 'M');

      final birthdaySelector =
          find.byKey(const Key('xcard_open_card_birthday_selector'));
      await tester.ensureVisible(birthdaySelector);
      await tester.tap(birthdaySelector);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();
      expect(ctrl.birthday.value, isNotEmpty);

      final frontSlot = find.byKey(const Key('xcard_open_card_photo_front'));
      await tester.ensureVisible(frontSlot);

      // 校验复用 MSXDocumentUploadCard 且“选择照片”胶囊按钮宽度自适应不撑满卡片
      expect(find.byType(MSXDocumentUploadCard), findsNWidgets(3));
      expect(find.text('选择照片'), findsNWidgets(3));
      final cardWidth = tester.getSize(frontSlot).width;
      final chooseBtnContainer = find
          .ancestor(
            of: find.text('选择照片').first,
            matching: find.byType(Container),
          )
          .first;
      final btnWidth = tester.getSize(chooseBtnContainer).width;
      expect(btnWidth, lessThan(cardWidth * 0.55));
      expect(tester.getSize(chooseBtnContainer).height, 36);

      // 上传正面照片后展示图片缩略图预览与右上角删除按钮，并支持删除后重传
      await tester.tap(frontSlot);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: frontSlot, matching: find.byType(Image)),
        findsOneWidget,
      );
      final deleteFrontBtn =
          find.byKey(const Key('xcard_open_card_photo_delete_front'));
      expect(deleteFrontBtn, findsOneWidget);
      expect(find.text('选择照片'), findsNWidgets(2));

      await tester.tap(deleteFrontBtn);
      await tester.pumpAndSettle();
      expect(ctrl.photoUrls['front'], isEmpty);
      expect(find.text('选择照片'), findsNWidgets(3));

      await tester.tap(frontSlot);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: frontSlot, matching: find.byType(Image)),
        findsOneWidget,
      );

      final backSlot = find.byKey(const Key('xcard_open_card_photo_back'));
      await tester.ensureVisible(backSlot);
      await tester.tap(backSlot);
      await tester.pumpAndSettle();

      final faceSlot = find.byKey(const Key('xcard_open_card_photo_face'));
      await tester.ensureVisible(faceSlot);
      await tester.tap(faceSlot);
      await tester.pumpAndSettle();
      expect(find.text('选择照片'), findsNothing);

      ctrl.updateField('lastName', 'Lee');
      ctrl.updateField('firstName', 'Alex');
      ctrl.updateField('birthday', '1992-08-15');
      ctrl.updateField('certificateNumber', 'E1234567A');
      ctrl.updateField('issueDate', '2021-03-01');
      ctrl.updateField('expiryDate', '2031-03-01');
      ctrl.updateField('mobile', '81234567');
      ctrl.updateField('stateName', 'Central');
      ctrl.updateField('city', 'Singapore');
      ctrl.updateField('street', '10 Bayfront Avenue');
      ctrl.updateField('zip', '018956');
      await tester.pumpAndSettle();

      final submitBtn = find.byKey(const Key('xcard_open_card_submit_btn'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(submittedCard, '8172121225629191');
    });

    testWidgets('默认选图唤起与全球速汇一致的拍照与相册弹窗并展示上传中 loading 与图片预览', (tester) async {
      final uploadCompleter = Completer<dynamic>();
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['SG'];
          }
          return const <dynamic>[];
        },
      );
      final uploadRepo = MSXGlobalTransferRepository(
        uploadHandler: ({
          required String path,
          required dynamic formData,
          dynamic apiErrorHandler,
        }) {
          return uploadCompleter.future;
        },
      );
      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        repository: repo,
        uploadRepository: uploadRepo,
      );
      await ctrl.loadInitialRegions();
      ctrl.step.value = 1;

      final fakePicker = _FakeImagePicker(<XFile?>[
        XFile.fromData(
          _samplePngBytes,
          name: 'front_doc.png',
          mimeType: 'image/png',
        ),
      ]);

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardPage(
            controller: ctrl,
            imagePicker: fakePicker,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final frontSlot = find.byKey(const Key('xcard_open_card_photo_front'));
      await tester.ensureVisible(frontSlot);
      await tester.tap(frontSlot);
      await tester.pumpAndSettle();

      expect(find.text('拍照'), findsOneWidget);
      expect(find.text('从相册选择'), findsOneWidget);
      expect(find.text('取消'), findsOneWidget);

      await tester.tap(find.text('从相册选择'));
      await tester.pump();
      expect(
        find.descendant(
          of: frontSlot,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      uploadCompleter.complete(['https://s3.msx.com/user/xcard/front_doc.png']);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: frontSlot,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: frontSlot, matching: find.byType(Image)),
        findsOneWidget,
      );
      expect(
        ctrl.photoUrls['front'],
        'https://s3.msx.com/user/xcard/front_doc.png',
      );
      expect(fakePicker.lastMaxWidth, 2048);
      expect(fakePicker.lastMaxHeight, 2048);
      expect(fakePicker.lastImageQuality, 75);
    });

    testWidgets('聚焦输入框后拖动滚动列表会自动失焦且松手后保持滚动偏移不跳回', (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['SG'];
          }
          return const <dynamic>[];
        },
      );
      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        repository: repo,
      );
      await ctrl.loadInitialRegions();
      ctrl.step.value = 1;

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardPage(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      final lastNameField =
          find.byKey(const Key('xcard_open_card_input_lastName'));
      await tester.tap(lastNameField);
      await tester.enterText(lastNameField, 'Lee');
      await tester.pumpAndSettle();

      final editableBefore = tester.widget<EditableText>(
        find.descendant(of: lastNameField, matching: find.byType(EditableText)),
      );
      expect(editableBefore.focusNode.hasFocus, isTrue);

      // 向下滚动列表：应立即触发 onDrag 失焦，且手指松开后不会滚回顶部输入框
      final scrollViewFinder = find.byType(SingleChildScrollView);
      await tester.drag(scrollViewFinder, const Offset(0, -420));
      await tester.pumpAndSettle();

      expect(editableBefore.focusNode.hasFocus, isFalse);
      final scrollableState = tester.state<ScrollableState>(
        find
            .descendant(
              of: scrollViewFinder,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scrollableState.position.pixels, greaterThan(300));
    });

    testWidgets('第一步继续按钮常驻固定在底部，且国家接口未返回前展示 loading 并禁止点击国籍与继续按钮',
        (tester) async {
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
        initialCardNumber: '8172121225629191',
        repository: repo,
      );

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardPage(controller: ctrl),
        ),
      );
      await tester.pump();

      // 1. 继续按钮不在 SingleChildScrollView 内，而是固定在屏幕底部
      final nextBtnFinder =
          find.byKey(const Key('xcard_open_card_next_step_btn'));
      expect(nextBtnFinder, findsOneWidget);
      expect(
        find.ancestor(
          of: nextBtnFinder,
          matching: find.byType(SingleChildScrollView),
        ),
        findsNothing,
      );
      final screenHeight =
          tester.view.physicalSize.height / tester.view.devicePixelRatio;
      final btnBottom = tester.getBottomLeft(nextBtnFinder).dy;
      expect(btnBottom, greaterThan(screenHeight - 40));

      // 2. 国籍接口未返回前：展示页面 loading，继续按钮置灰禁用，点击国籍框或继续均不响应
      expect(
        find.byKey(const Key('xcard_open_card_step1_loading')),
        findsOneWidget,
      );
      final nextBtnBefore = tester.widget<ElevatedButton>(nextBtnFinder);
      expect(nextBtnBefore.onPressed, isNull);

      await tester.tap(
        find.byKey(const Key('xcard_open_card_nationality_selector')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(find.text('选择国籍'), findsNothing);

      await tester.tap(nextBtnFinder, warnIfMissed: false);
      await tester.pump();
      expect(ctrl.step.value, 0);

      // 3. 国籍接口返回（即使省市慢接口仍在加载）：loading 立即消失、显示国家并允许点击继续进入第二步
      natCompleter.complete(['SG']);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byKey(const Key('xcard_open_card_step1_loading')),
        findsNothing,
      );
      expect(find.text('新加坡'), findsOneWidget);
      final nextBtnAfter = tester.widget<ElevatedButton>(nextBtnFinder);
      expect(nextBtnAfter.onPressed, isNotNull);

      await tester.tap(nextBtnFinder);
      await tester.pump();
      expect(ctrl.step.value, 1);

      // 收尾完成后台省市请求避免残留未决 Future
      townCompleter.complete(const <dynamic>[]);
      await tester.pumpAndSettle();
    });

    testWidgets('第二步提交申请过程中展示页面与按钮 loading 效果、锁定返回与重复提交，并在接口返回后恢复或跳转',
        (tester) async {
      final firstSubmitCompleter = Completer<dynamic>();
      final secondSubmitCompleter = Completer<dynamic>();
      var createCallCount = 0;
      String? submittedCard;

      final repo = MSXXCardRepository(
        postHandler: ({required String path, Map<String, dynamic>? data}) {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return Future<dynamic>.value(['SG']);
          }
          if (path == '/api/xcard/card/v2/created') {
            createCallCount += 1;
            return createCallCount == 1
                ? firstSubmitCompleter.future
                : secondSubmitCompleter.future;
          }
          return Future<dynamic>.value(const <dynamic>[]);
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '4096360800347564',
        initialEmail: 'bind@example.com',
        repository: repo,
      );
      await ctrl.loadInitialRegions();
      ctrl.setCountryCode('SG');
      ctrl.setResidenceCountry('SG');
      ctrl.step.value = 1;
      ctrl.updateField('lastName', 'Lee');
      ctrl.updateField('firstName', 'Alex');
      ctrl.updateField('gender', 'M');
      ctrl.updateField('birthday', '1992-08-15');
      ctrl.updateField('certificateNumber', 'E1234567A');
      ctrl.updateField('issueDate', '2021-03-01');
      ctrl.updateField('expiryDate', '2031-03-01');
      ctrl.updateField('mobile', '81234567');
      ctrl.updateField('stateName', 'Central');
      ctrl.updateField('city', 'Singapore');
      ctrl.updateField('street', '10 Bayfront Avenue');
      ctrl.updateField('zip', '018956');
      ctrl.photoUrls['front'] = 'https://s3.msx.com/user/xcard/front.jpg';
      ctrl.photoUrls['back'] = 'https://s3.msx.com/user/xcard/back.jpg';
      ctrl.photoUrls['face'] = 'https://s3.msx.com/user/xcard/face.jpg';

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardPage(
            controller: ctrl,
            onSubmittedSuccess: (cardNo) => submittedCard = cardNo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitBtnFinder =
          find.byKey(const Key('xcard_open_card_submit_btn'));
      await tester.ensureVisible(submitBtnFinder);
      expect(
        find.byKey(const Key('xcard_open_card_step2_loading')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('xcard_open_card_submit_btn_spinner')),
        findsNothing,
      );

      // 1. 点击提交后接口未返回：展示页面遮罩 loading 与按钮 spinner +“提交中...”，锁定返回与重复点击
      await tester.tap(submitBtnFinder);
      await tester.pump();

      expect(ctrl.isSubmitting.value, isTrue);
      expect(createCallCount, 1);
      expect(
        find.byKey(const Key('xcard_open_card_step2_loading')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('xcard_open_card_submit_btn_spinner')),
        findsOneWidget,
      );
      expect(find.text('提交中'), findsOneWidget);

      final submitBtnInFlight = tester.widget<ElevatedButton>(submitBtnFinder);
      expect(submitBtnInFlight.onPressed, isNull);
      final backBtnFinder = find.byKey(const Key('xcard_open_card_back_btn'));
      final backBtnInFlight = tester.widget<IconButton>(backBtnFinder);
      expect(backBtnInFlight.onPressed, isNull);

      await tester.tap(submitBtnFinder, warnIfMissed: false);
      await tester.tap(backBtnFinder, warnIfMissed: false);
      await tester.pump();
      expect(createCallCount, 1);
      expect(ctrl.step.value, 1);

      // 2. 首次接口返回业务错误（如手机号格式 2001）：loading 立即解除，按钮恢复可点击以便修改重试
      firstSubmitCompleter.complete({
        'code': 2001,
        'msg': 'Please enter the correct mobile phone number format',
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      expect(ctrl.isSubmitting.value, isFalse);
      expect(
        find.byKey(const Key('xcard_open_card_step2_loading')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('xcard_open_card_submit_btn_spinner')),
        findsNothing,
      );
      expect(tester.widget<ElevatedButton>(submitBtnFinder).onPressed, isNotNull);
      expect(submittedCard, isNull);

      // 3. 再次点击提交并成功返回：loading 结束后触发成功回调
      await tester.tap(submitBtnFinder);
      await tester.pump();
      expect(
        find.byKey(const Key('xcard_open_card_step2_loading')),
        findsOneWidget,
      );

      secondSubmitCompleter.complete({'code': 0, 'msg': 'success'});
      await tester.pumpAndSettle();

      expect(createCallCount, 2);
      expect(ctrl.isSubmitting.value, isFalse);
      expect(
        find.byKey(const Key('xcard_open_card_step2_loading')),
        findsNothing,
      );
      expect(submittedCard, '4096360800347564');
    });
  });
}
