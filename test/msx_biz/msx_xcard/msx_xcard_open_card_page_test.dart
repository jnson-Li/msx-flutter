import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_open_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_validators.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_kyc_step_widgets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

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
      ctrl.setAreaCountry(
        ctrl.areaCountries.singleWhere((e) => e.code == 'SG'),
      );
      ctrl.updateField('documentType', 'PASSPORT');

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

      // 2. 国籍接口未返回前：展示通用 MSXLogoLoadingIndicator，国家选择器本身不展示转圈，继续按钮置灰禁用
      final step1LoadingFinder =
          find.byKey(const Key('xcard_open_card_step1_loading'));
      final nationalitySelectorFinder =
          find.byKey(const Key('xcard_open_card_nationality_selector'));
      expect(step1LoadingFinder, findsOneWidget);
      expect(
        find.descendant(
          of: step1LoadingFinder,
          matching: find.byType(MSXLogoLoadingIndicator),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byType(MSXLogoLoadingIndicator)),
        const Size(36, 36),
      );
      expect(
        find.descendant(
          of: nationalitySelectorFinder,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: nationalitySelectorFinder,
          matching: find.byIcon(Icons.keyboard_arrow_down),
        ),
        findsOneWidget,
      );
      final nextBtnBefore = tester.widget<ElevatedButton>(nextBtnFinder);
      expect(nextBtnBefore.onPressed, isNull);

      await tester.tap(
        nationalitySelectorFinder,
        warnIfMissed: false,
      );
      await tester.pump();
      expect(find.text('选择国籍'), findsNothing);

      await tester.tap(nextBtnFinder, warnIfMissed: false);
      await tester.pump();
      expect(ctrl.step.value, 0);

      // 3. 国籍接口返回（即使省市慢接口仍在加载）：通用 loading 立即消失、显示国家并允许点击继续进入第二步，且第二步国家选择器同样无转圈
      natCompleter.complete(['SG']);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(step1LoadingFinder, findsNothing);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expect(find.text('请选择国籍'), findsOneWidget);

      ctrl.setCountryCode('SG');
      await tester.pump();
      expect(find.text('新加坡'), findsOneWidget);
      final nextBtnAfter = tester.widget<ElevatedButton>(nextBtnFinder);
      expect(nextBtnAfter.onPressed, isNotNull);

      await tester.tap(nextBtnFinder);
      await tester.pump();
      expect(ctrl.step.value, 1);
      expect(
        find.descendant(
          of: find.byKey(const Key('xcard_open_card_residence_selector')),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );

      // 收尾完成后台省市请求避免残留未决 Future
      townCompleter.complete(const <dynamic>[]);
      await tester.pumpAndSettle();
    });

    testWidgets('第二步提交申请过程中展示通用 Logo loading、去除按钮内 loading，锁定返回与重复提交并在返回后恢复',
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
      ctrl.setAreaCountry(
        ctrl.areaCountries.singleWhere((e) => e.code == 'SG'),
      );
      ctrl.updateField('documentType', 'PASSPORT');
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
      final step2LoadingFinder =
          find.byKey(const Key('xcard_open_card_step2_loading'));
      expect(step2LoadingFinder, findsNothing);

      // 1. 点击提交后接口未返回：展示通用 MSXLogoLoadingIndicator，按钮内无转圈且保持“确认提交”文案，锁定返回与重复点击
      await tester.tap(submitBtnFinder);
      await tester.pump();

      expect(ctrl.isSubmitting.value, isTrue);
      expect(createCallCount, 1);
      expect(step2LoadingFinder, findsOneWidget);
      expect(
        find.descendant(
          of: step2LoadingFinder,
          matching: find.byType(MSXLogoLoadingIndicator),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSize(find.byType(MSXLogoLoadingIndicator)),
        const Size(36, 36),
      );
      expect(
        find.descendant(
          of: submitBtnFinder,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      expect(find.text('确认提交'), findsOneWidget);
      expect(find.text('提交中'), findsNothing);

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

      // 2. 首次接口返回业务错误（如手机号格式 2001）：通用 loading 立即解除，按钮恢复可点击以便修改重试
      firstSubmitCompleter.complete({
        'code': 2001,
        'msg': 'Please enter the correct mobile phone number format',
      });
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      expect(ctrl.isSubmitting.value, isFalse);
      expect(step2LoadingFinder, findsNothing);
      expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
      expect(
          tester.widget<ElevatedButton>(submitBtnFinder).onPressed, isNotNull);
      expect(submittedCard, isNull);

      // 3. 再次点击提交并成功返回：loading 结束后触发成功回调
      await tester.tap(submitBtnFinder);
      await tester.pump();
      expect(step2LoadingFinder, findsOneWidget);
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);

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

    testWidgets('第二步仅在红区国籍（如 US/CN）展示 POA 地址证明材料，HK 等非红区国籍不展示', (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['HK', 'US'];
          }
          return const <dynamic>[];
        },
      );
      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '4096360800347564',
        repository: repo,
      );
      await ctrl.loadInitialRegions();
      ctrl.setCountryCode('HK');
      expect(ctrl.countryCode.value, 'HK');
      ctrl.step.value = 1;

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardPage(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 默认 HK 国籍不属于红区，不渲染 POA 上传框和签发日期选择框
      expect(find.byKey(const Key('xcard_open_card_photo_poa')), findsNothing);
      expect(
        find.byKey(const Key('xcard_open_card_poa_issue_date_selector')),
        findsNothing,
      );

      // 切换为红区国籍 US 后，渲染 POA 上传框和签发日期选择框
      ctrl.setCountryCode('US');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('xcard_open_card_photo_poa')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('xcard_open_card_poa_issue_date_selector')),
        findsOneWidget,
      );
    });

    testWidgets('证件到期时间右侧“长期”勾选支持浅色/深色双主题样式、禁用日期选择并顺延 30 年提交', (tester) async {
      Map<String, dynamic>? capturedPayload;
      String? submittedCard;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['SG'];
          }
          if (path == '/api/xcard/card/v2/created') {
            capturedPayload = data;
            return {'code': 0, 'msg': 'success'};
          }
          return const <dynamic>[];
        },
      );

      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        initialEmail: 'bind@example.com',
        repository: repo,
      );
      await ctrl.loadInitialRegions();
      ctrl.setCountryCode('SG');
      ctrl.setResidenceCountry('SG');
      ctrl.setAreaCountry(
        ctrl.areaCountries.singleWhere((e) => e.code == 'SG'),
      );
      ctrl.updateField('documentType', 'PASSPORT');
      ctrl.step.value = 1;
      ctrl.updateField('lastName', 'Lee');
      ctrl.updateField('firstName', 'Alex');
      ctrl.updateField('gender', 'M');
      ctrl.updateField('birthday', '1992-08-15');
      ctrl.updateField('certificateNumber', 'E1234567A');
      ctrl.updateField('issueDate', '2021-03-01');
      ctrl.updateField('mobile', '81234567');
      ctrl.updateField('stateName', 'Central');
      ctrl.updateField('city', 'Singapore');
      ctrl.updateField('street', '10 Bayfront Avenue');
      ctrl.updateField('zip', '018956');
      ctrl.photoUrls['front'] = 'https://s3.msx.com/user/xcard/front.jpg';
      ctrl.photoUrls['back'] = 'https://s3.msx.com/user/xcard/back.jpg';
      ctrl.photoUrls['face'] = 'https://s3.msx.com/user/xcard/face.jpg';

      Widget buildThemedApp({required bool isDark}) {
        return MSXAppTheme(
          theme: isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
          child: MaterialApp(
            theme: isDark ? MSXJCThemeData.dark : MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MSXXCardOpenCardPage(
              controller: ctrl,
              onSubmittedSuccess: (cardNo) => submittedCard = cardNo,
            ),
          ),
        );
      }

      // 1. 浅色未勾选态：16x16 透明底 + #BAC0CA 边框 + “长期”文案
      await tester.pumpWidget(buildThemedApp(isDark: false));
      await tester.pumpAndSettle();

      final toggleFinder =
          find.byKey(MSXXCardOpenCardPage.expiryLongTermToggleKey);
      final boxFinder = find.byKey(MSXXCardOpenCardPage.expiryLongTermBoxKey);
      final expirySelectorFinder =
          find.byKey(const Key('xcard_open_card_expiry_date_selector'));
      await tester.ensureVisible(toggleFinder);
      expect(find.text('证件到期时间'), findsOneWidget);
      expect(find.text('长期'), findsOneWidget);
      expect(tester.getSize(boxFinder), const Size(16, 16));

      final lightUncheckedBox =
          tester.widget<Container>(boxFinder).decoration as BoxDecoration;
      expect(lightUncheckedBox.color, Colors.transparent);
      expect(
        lightUncheckedBox.border?.top.color,
        const Color(0xFFBAC0CA),
      );
      expect(
        find.descendant(of: boxFinder, matching: find.byType(SvgPicture)),
        findsNothing,
      );

      // 2. 点击勾选“长期”（浅色选中态：#000000 黑底边框 + #FFFFFF 白色对勾），禁用手动选日并展示 +30 年 DD/MM/YYYY
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      final expectedIsoExpiry = ctrl.resolveEffectiveExpiryDate();
      final expectedDisplayExpiry =
          MSXXCardOpenCardValidators.formatDateForDisplay(expectedIsoExpiry);
      expect(find.text(expectedDisplayExpiry), findsOneWidget);

      final lightCheckedBox =
          tester.widget<Container>(boxFinder).decoration as BoxDecoration;
      expect(lightCheckedBox.color, const Color(0xFF000000));
      expect(lightCheckedBox.border?.top.color, const Color(0xFF000000));
      final lightTickSvg = tester.widget<SvgPicture>(
        find.descendant(of: boxFinder, matching: find.byType(SvgPicture)),
      );
      expect(
        lightTickSvg.colorFilter,
        const ColorFilter.mode(Color(0xFFFFFFFF), BlendMode.srcIn),
      );

      // 勾选期间点击左侧到期时间框不会弹出 DatePickerDialog
      await tester.tap(expirySelectorFinder, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsNothing);

      // 3. 切换为深色主题：深色选中态为 #FFFFFF 纯白底边框 + #000000 黑色对勾（黑白双主题反色，不使用荧光绿）
      await tester.pumpWidget(buildThemedApp(isDark: true));
      await tester.pumpAndSettle();

      final darkCheckedBox =
          tester.widget<Container>(boxFinder).decoration as BoxDecoration;
      expect(darkCheckedBox.color, const Color(0xFFFFFFFF));
      expect(darkCheckedBox.border?.top.color, const Color(0xFFFFFFFF));
      final darkTickSvg = tester.widget<SvgPicture>(
        find.descendant(of: boxFinder, matching: find.byType(SvgPicture)),
      );
      expect(
        darkTickSvg.colorFilter,
        const ColorFilter.mode(Color(0xFF000000), BlendMode.srcIn),
      );

      // 取消勾选验证深色未勾选边框（#3C4047）且日期框恢复可点击弹窗，随后重新勾选提交
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();
      final darkUncheckedBox =
          tester.widget<Container>(boxFinder).decoration as BoxDecoration;
      expect(darkUncheckedBox.color, Colors.transparent);
      expect(darkUncheckedBox.border?.top.color, const Color(0xFF3C4047));

      await tester.tap(expirySelectorFinder);
      await tester.pumpAndSettle();
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.tap(find.byType(TextButton).first);
      await tester.pumpAndSettle();

      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      final submitBtnFinder =
          find.byKey(const Key('xcard_open_card_submit_btn'));
      await tester.ensureVisible(submitBtnFinder);
      await tester.tap(submitBtnFinder);
      await tester.pumpAndSettle();

      expect(submittedCard, '8172121225629191');
      expect(capturedPayload!['idNoExpiryDate'], expectedIsoExpiry);
      expect(capturedPayload!.containsKey('expiryLongTerm'), isFalse);
    });

    testWidgets('选择中国台湾(TW)国籍与居住国后，表单选择框使用内置 TW.png 展示国旗图标', (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['TW', 'HK'];
          }
          return const <dynamic>[];
        },
      );
      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        repository: repo,
      );
      await ctrl.loadInitialRegions();
      ctrl.setCountryCode('TW');
      ctrl.setResidenceCountry('TW');

      await tester.pumpWidget(
        MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardOpenCardPage(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 第一步国籍选择框展示中国台湾与 TW.png 静态国旗
      final natSelector =
          find.byKey(const Key('xcard_open_card_nationality_selector'));
      expect(
        find.descendant(of: natSelector, matching: find.text('中国台湾')),
        findsOneWidget,
      );
      final natFlagImg = tester.widget<Image>(
        find.descendant(
          of: find.descendant(
            of: natSelector,
            matching: find.byType(MSXCountryFlagWidget),
          ),
          matching: find.byType(Image),
        ),
      );
      expect(
        natFlagImg.image,
        const AssetImage('assets/images/country/TW.png'),
      );

      // 进入第二步后居住国选择框同样展示中国台湾与 TW.png 静态国旗
      ctrl.step.value = 1;
      await tester.pumpAndSettle();
      final resSelector =
          find.byKey(const Key('xcard_open_card_residence_selector'));
      await tester.ensureVisible(resSelector);
      final resFlagImg = tester.widget<Image>(
        find.descendant(
          of: find.descendant(
            of: resSelector,
            matching: find.byType(MSXCountryFlagWidget),
          ),
          matching: find.byType(Image),
        ),
      );
      expect(
        resFlagImg.image,
        const AssetImage('assets/images/country/TW.png'),
      );
    });

    testWidgets(
        '选择 Kosovo(XK) 与 Mayotte(YT) 后，开卡页国籍与居住国选择框均挂载 Web 同源 flagcdn 国旗兜底',
        (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['XK', 'YT'];
          }
          return const <dynamic>[];
        },
      );
      final ctrl = MSXXCardOpenCardController(
        initialCardNumber: '8172121225629191',
        repository: repo,
      );
      await ctrl.loadInitialRegions();
      ctrl.setCountryCode('XK');
      ctrl.setResidenceCountry('YT');

      await tester.pumpWidget(
        MaterialApp(
          theme: MSXJCThemeData.light,
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXXCardOpenCardPage(controller: ctrl),
        ),
      );
      await tester.pumpAndSettle();

      // 第一步国籍选择框展示 Kosovo 与 https://flagcdn.com/w40/xk.png 兜底地址
      final natSelector =
          find.byKey(const Key('xcard_open_card_nationality_selector'));
      expect(
        find.descendant(of: natSelector, matching: find.text('Kosovo')),
        findsOneWidget,
      );
      final natFlagWidget = tester.widget<MSXCountryFlagWidget>(
        find.descendant(
          of: natSelector,
          matching: find.byType(MSXCountryFlagWidget),
        ),
      );
      expect(natFlagWidget.shortName, 'XK');
      expect(natFlagWidget.flagUrl, 'https://flagcdn.com/w40/xk.png');
      expect(
        tester
            .widget<CachedNetworkImage>(
              find.descendant(
                of: natSelector,
                matching: find.byType(CachedNetworkImage),
              ),
            )
            .imageUrl,
        'https://flagcdn.com/w40/xk.png',
      );

      // 第二步居住国选择框展示 Mayotte 与 https://flagcdn.com/w40/yt.png 兜底地址
      ctrl.step.value = 1;
      await tester.pumpAndSettle();
      final resSelector =
          find.byKey(const Key('xcard_open_card_residence_selector'));
      await tester.ensureVisible(resSelector);
      expect(
        find.descendant(of: resSelector, matching: find.text('Mayotte')),
        findsOneWidget,
      );
      final resFlagWidget = tester.widget<MSXCountryFlagWidget>(
        find.descendant(
          of: resSelector,
          matching: find.byType(MSXCountryFlagWidget),
        ),
      );
      expect(resFlagWidget.shortName, 'YT');
      expect(resFlagWidget.flagUrl, 'https://flagcdn.com/w40/yt.png');
    });
  });
}
