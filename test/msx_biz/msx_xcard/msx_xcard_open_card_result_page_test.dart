import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_result_page.dart';

Widget _buildHostApp(Widget home, {Locale locale = const Locale('zh', 'CN')}) {
  return MaterialApp(
    locale: locale,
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

  group('MSXXCardOpenCardResultPage 审核结果页与 5 秒轮询测试', () {
    testWidgets('审核中状态每 5 秒轮询 b2c-auth-status 并在切换为 approved 后自动停止轮询',
        (tester) async {
      int pollCount = 0;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            pollCount++;
            if (pollCount < 3) {
              return {'status': 'reviewing', 'needAuth': false, 'reason': ''};
            }
            return {'status': 'approved', 'needAuth': false, 'reason': ''};
          }
          return null;
        },
      );

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            initialCardNumber: '8172121225629191',
            initialStatus: 'reviewing',
            repository: repo,
          ),
        ),
      );
      await tester.pump();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.centerTitle, isTrue);
      expect(find.byKey(const Key('xcard_result_nav_title')), findsOneWidget);
      expect(find.text('开卡申请'), findsOneWidget);
      expect(find.text('审核中'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_result_status_svg_reviewing')),
        findsOneWidget,
      );
      expect(pollCount, 1);

      await tester.pump(const Duration(seconds: 5));
      expect(pollCount, 2);
      expect(find.text('审核中'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      expect(pollCount, 3);
      expect(find.text('开卡申请'), findsOneWidget);
      expect(find.text('审核通过'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_result_status_svg_approved')),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 10));
      expect(pollCount, 3);
    });

    testWidgets('审核未通过状态渲染 error.svg 图标、驳回原因并支持点击重新提交', (tester) async {
      String? resubmittedCard;
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          if (path == '/api/xcard/card/v2/b2c-auth-status') {
            return {
              'status': 'rejected',
              'needAuth': false,
              'reason': '证件照片模糊，请重新拍摄上传',
            };
          }
          return null;
        },
      );

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            initialCardNumber: '8172121225629191',
            initialStatus: 'rejected',
            repository: repo,
            onResubmit: (cardNo) => resubmittedCard = cardNo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('开卡申请'), findsOneWidget);
      expect(find.text('审核未通过'), findsOneWidget);
      expect(
        find.byKey(const Key('xcard_result_status_svg_rejected')),
        findsOneWidget,
      );
      expect(find.text('失败原因：证件照片模糊，请重新拍摄上传'), findsOneWidget);

      await tester.tap(find.byKey(const Key('xcard_result_resubmit_btn')));
      await tester.pump();

      expect(resubmittedCard, '8172121225629191');
    });

    testWidgets('审核通过页面顶部居中展示多语言 page_title 标题', (tester) async {
      final repo = MSXXCardRepository(
        postHandler: (
            {required String path, Map<String, dynamic>? data}) async {
          return {'status': 'passed', 'needAuth': false, 'reason': ''};
        },
      );

      await tester.pumpWidget(
        _buildHostApp(
          MSXXCardOpenCardResultPage(
            initialCardNumber: '8172121225629191',
            initialStatus: 'approved',
            repository: repo,
          ),
          locale: const Locale('en', 'US'),
        ),
      );
      await tester.pumpAndSettle();

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.centerTitle, isTrue);
      expect(find.text('Card Application'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
    });
  });
}
