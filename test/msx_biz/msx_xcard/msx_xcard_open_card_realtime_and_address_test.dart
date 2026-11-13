import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_open_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_page.dart';

Widget _buildLocaleApp(Widget home,
    {Locale locale = const Locale('zh', 'CN')}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: home,
  );
}

Future<MSXXCardOpenCardController> _createStep2Controller({
  String nationality = 'HK',
  String residence = 'HK',
}) async {
  final repo = MSXXCardRepository(
    postHandler: ({required String path, Map<String, dynamic>? data}) async {
      if (path == '/api/xcard/card/v2/nationality-list') {
        return ['HK', 'SG', 'US'];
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
      return const <dynamic>[];
    },
  );
  final ctrl = MSXXCardOpenCardController(
    initialCardNumber: '8172121225629191',
    repository: repo,
  );
  await ctrl.loadInitialRegions();
  ctrl.setCountryCode(nationality);
  ctrl.setResidenceCountry(residence);
  final matchedArea =
      ctrl.areaCountries.firstWhereOrNull((e) => e.code == nationality);
  if (matchedArea != null) {
    ctrl.setAreaCountry(matchedArea);
  }
  ctrl.step.value = 1;
  return ctrl;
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

  group('MSXXCardOpenCardPage 实时输入校验、账单地址顺序与 11 语种渲染测试', () {
    testWidgets('输入与清空各表单项时无需点击提交即实时展示与消除 Web 对齐错误文案及红框', (tester) async {
      final ctrl = await _createStep2Controller();

      await tester.pumpWidget(
        _buildLocaleApp(MSXXCardOpenCardPage(controller: ctrl)),
      );
      await tester.pumpAndSettle();

      // 1. 姓氏与名字实时校验
      final lastNameInput =
          find.byKey(const Key('xcard_open_card_input_lastName'));
      await tester.enterText(lastNameInput, '123');
      await tester.pump();
      expect(
        find.text("姓氏（英文）需以字母开头，仅支持字母、空格、'、-，且不超过50位"),
        findsOneWidget,
      );
      final lastNameBox = tester.widget<Container>(
        find
            .ancestor(of: lastNameInput, matching: find.byType(Container))
            .first,
      );
      expect(
        (lastNameBox.decoration as BoxDecoration).border?.top.color,
        const Color(0xFFEF4444),
      );

      await tester.enterText(lastNameInput, "O'Connor");
      await tester.pump();
      expect(
        find.text("姓氏（英文）需以字母开头，仅支持字母、空格、'、-，且不超过50位"),
        findsNothing,
      );

      final firstNameInput =
          find.byKey(const Key('xcard_open_card_input_firstName'));
      await tester.enterText(firstNameInput, 'Alex');
      await tester.pump();
      await tester.enterText(firstNameInput, '');
      await tester.pump();
      expect(find.text('请输入名字（英文）'), findsOneWidget);
      await tester.enterText(firstNameInput, 'Alex');
      await tester.pump();
      expect(find.text('请输入名字（英文）'), findsNothing);

      // 2. 手机号实时校验（HK 区号下 4 位数字立即报无效手机号，8 位有效香港手机号立即消除）
      final mobileInput = find.byKey(const Key('xcard_open_card_input_mobile'));
      await tester.ensureVisible(mobileInput);
      await tester.enterText(mobileInput, '1234');
      await tester.pump();
      expect(find.text('请输入有效的手机号'), findsOneWidget);
      await tester.enterText(mobileInput, '91234567');
      await tester.pump();
      expect(find.text('请输入有效的手机号'), findsNothing);

      // 3. 账单地址各输入框实时校验（州/省、城市、街道长度 > 40、邮编 4-10 位字母数字）
      final stateInput =
          find.byKey(const Key('xcard_open_card_input_stateName'));
      await tester.ensureVisible(stateInput);
      await tester.enterText(stateInput, '九龙');
      await tester.pump();
      expect(find.text('州/省请使用英文填写，且不超过100位'), findsOneWidget);
      await tester.enterText(stateInput, 'Kowloon');
      await tester.pump();
      expect(find.text('州/省请使用英文填写，且不超过100位'), findsNothing);

      final cityInput = find.byKey(const Key('xcard_open_card_input_city'));
      await tester.ensureVisible(cityInput);
      await tester.enterText(cityInput, '旺角');
      await tester.pump();
      expect(find.text('城市请使用英文填写，且不超过100位'), findsOneWidget);
      await tester.enterText(cityInput, 'Mong Kok');
      await tester.pump();
      expect(find.text('城市请使用英文填写，且不超过100位'), findsNothing);

      final streetInput = find.byKey(const Key('xcard_open_card_input_street'));
      await tester.ensureVisible(streetInput);
      await tester.enterText(streetInput, 'S' * 41);
      await tester.pump();
      expect(find.text('地址长度要 1-40'), findsOneWidget);
      await tester.enterText(streetInput, '123 Nathan Road');
      await tester.pump();
      expect(find.text('地址长度要 1-40'), findsNothing);

      final zipInput = find.byKey(const Key('xcard_open_card_input_zip'));
      await tester.ensureVisible(zipInput);
      await tester.enterText(zipInput, '123');
      await tester.pump();
      expect(find.text('邮编需为4-10位字母或数字'), findsOneWidget);
      await tester.enterText(zipInput, '999077');
      await tester.pump();
      expect(find.text('邮编需为4-10位字母或数字'), findsNothing);

      // 4. 初始未选证件类型展示“请选择证件类型”占位，证件号清空实时报“请输入证件号”
      expect(find.text('请选择证件类型'), findsOneWidget);
      final certInput =
          find.byKey(const Key('xcard_open_card_input_certificateNumber'));
      await tester.ensureVisible(certInput);
      await tester.enterText(certInput, 'E1234567');
      await tester.pump();
      await tester.enterText(certInput, '');
      await tester.pump();
      expect(find.text('请输入证件号'), findsOneWidget);
    });

    testWidgets('账单地址填写顺序严格对齐 Web：国家/地区 -> 州/省 -> 城市 -> 街道地址 -> 邮政编码 -> 红区 POA',
        (tester) async {
      // 放大测试视口高度以便同屏测量账单地址全部字段自上而下的垂直坐标顺序
      tester.view.physicalSize = const Size(1170, 3200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final ctrl = await _createStep2Controller(
        nationality: 'US',
        residence: 'HK',
      );
      ctrl.setStateName('Kowloon');
      ctrl.updateField('city', 'Mong Kok');

      await tester.pumpWidget(
        _buildLocaleApp(MSXXCardOpenCardPage(controller: ctrl)),
      );
      await tester.pumpAndSettle();

      final residenceFinder =
          find.byKey(const Key('xcard_open_card_residence_selector'));
      final stateFinder =
          find.byKey(const Key('xcard_open_card_input_stateName'));
      final cityFinder = find.byKey(const Key('xcard_open_card_input_city'));
      final streetFinder =
          find.byKey(const Key('xcard_open_card_input_street'));
      final zipFinder = find.byKey(const Key('xcard_open_card_input_zip'));
      final poaPhotoFinder = find.byKey(const Key('xcard_open_card_photo_poa'));
      final poaDateFinder =
          find.byKey(const Key('xcard_open_card_poa_issue_date_selector'));

      final residenceDy = tester.getTopLeft(residenceFinder).dy;
      final stateDy = tester.getTopLeft(stateFinder).dy;
      final cityDy = tester.getTopLeft(cityFinder).dy;
      final streetDy = tester.getTopLeft(streetFinder).dy;
      final zipDy = tester.getTopLeft(zipFinder).dy;
      final poaPhotoDy = tester.getTopLeft(poaPhotoFinder).dy;
      final poaDateDy = tester.getTopLeft(poaDateFinder).dy;

      expect(residenceDy, lessThan(stateDy));
      expect(stateDy, lessThan(cityDy));
      expect(cityDy, lessThan(streetDy));
      expect(streetDy, lessThan(zipDy));
      expect(zipDy, lessThan(poaPhotoDy));
      expect(poaPhotoDy, lessThan(poaDateDy));

      // 切换居住国家/地区后自动清空下级州/省与城市输入框文本
      await tester.tap(residenceFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('xcard_country_option_SG')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('xcard_country_confirm_btn')));
      await tester.pumpAndSettle();

      expect(ctrl.residenceCountry.value, 'SG');
      expect(ctrl.stateName.value, isEmpty);
      expect(ctrl.city.value, isEmpty);
      expect(
          tester.widget<TextFormField>(stateFinder).controller?.text, isEmpty);
      expect(
          tester.widget<TextFormField>(cityFinder).controller?.text, isEmpty);
    });

    testWidgets('日语、韩语、印尼语、土耳其语等非中英 Locale 下页面标题、上传按钮与实时报错均按对应语种展示',
        (tester) async {
      final ctrl = await _createStep2Controller();

      // 日语 (ja)
      await tester.pumpWidget(
        _buildLocaleApp(
          MSXXCardOpenCardPage(controller: ctrl),
          locale: const Locale('ja'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('本人確認書類を提出'), findsOneWidget);
      expect(find.text('請求先住所'), findsOneWidget);
      expect(find.text('写真を選択'), findsNWidgets(3));

      final zipInput = find.byKey(const Key('xcard_open_card_input_zip'));
      await tester.ensureVisible(zipInput);
      await tester.enterText(zipInput, '12');
      await tester.pump();
      expect(find.text('郵便番号は4〜10文字の英字または数字にしてください'), findsOneWidget);

      // 韩语 (ko)
      await tester.pumpWidget(
        _buildLocaleApp(
          MSXXCardOpenCardPage(controller: ctrl),
          locale: const Locale('ko'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('신원 증명 서류 제출'), findsOneWidget);
      expect(find.text('우편번호는 4-10자의 영문 또는 숫자여야 합니다'), findsOneWidget);

      // 印尼语 (id)
      await tester.pumpWidget(
        _buildLocaleApp(
          MSXXCardOpenCardPage(controller: ctrl),
          locale: const Locale('id'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kirim Dokumen Identitas'), findsOneWidget);
      expect(find.text('Kode pos harus terdiri dari 4-10 huruf atau angka'),
          findsOneWidget);

      // 土耳其语 (tr)
      await tester.pumpWidget(
        _buildLocaleApp(
          MSXXCardOpenCardPage(controller: ctrl),
          locale: const Locale('tr'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Kimlik Belgelerini Gönderin'), findsOneWidget);
      expect(find.text('Posta kodu 4-10 harf veya rakamdan oluşmalıdır'),
          findsOneWidget);
    });

    testWidgets('第 1 步未选国籍点击继续弹出提示并停留，第 2 步图片上传期间禁用底部确认提交按钮', (tester) async {
      final uploadCompleter = Completer<dynamic>();
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/nationality-list') {
            return ['SG', 'HK'];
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

      await tester.pumpWidget(
        _buildLocaleApp(
          MSXXCardOpenCardPage(
            controller: ctrl,
            onPickPhoto: (key) async => MSXXCardPickedPhoto(
              bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10]),
              fileName: 'front.jpg',
              mimeType: 'image/jpeg',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. 第 1 步未选国籍时「继续」按钮可点击，点击后拦截停留在第 1 步并提示“请选择国籍”
      final nextBtnFinder =
          find.byKey(const Key('xcard_open_card_next_step_btn'));
      expect(tester.widget<ElevatedButton>(nextBtnFinder).onPressed, isNotNull);
      await tester.tap(nextBtnFinder);
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(ctrl.step.value, 0);

      // 选择国籍后点击「继续」正常进入第 2 步，区号未选时默认展示“区号”占位
      ctrl.setCountryCode('SG');
      await tester.pump();
      await tester.tap(nextBtnFinder);
      await tester.pumpAndSettle();
      expect(ctrl.step.value, 1);
      expect(find.text('区号'), findsOneWidget);

      // 2. 触发证件正面上传且在途未完成时，底部「确认提交」按钮置灰禁用，上传完成后恢复可点
      final frontSlot = find.byKey(const Key('xcard_open_card_photo_front'));
      await tester.ensureVisible(frontSlot);
      await tester.tap(frontSlot);
      await tester.pump();

      final submitBtn = find.byKey(const Key('xcard_open_card_submit_btn'));
      expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNull);

      uploadCompleter.complete(['https://s3.msx.com/user/xcard/front.jpg']);
      await tester.pumpAndSettle();
      expect(tester.widget<ElevatedButton>(submitBtn).onPressed, isNotNull);
    });
  });
}
