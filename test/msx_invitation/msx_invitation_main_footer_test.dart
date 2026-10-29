import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/msx_invitation/msx_widget/msx_common_faq_widget.dart';
import 'package:msx/msx_invitation/msx_widget/msx_main/msx_main_bottom_widget.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

Widget _buildTestApp({required Widget child}) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
}

final _faqList = [
  MSXBodyWidgetBean(title: 'Q1', content: 'A1'),
  MSXBodyWidgetBean(title: 'Q2', content: 'A2'),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  group('邀请返佣主页底部区域按登录态切换', () {
    testWidgets('未登录时展示“立即赚取佣金”按钮并隐藏 FAQ', (tester) async {
      MSXUserInfoCase().setUserInfoCase = null;

      await tester.pumpWidget(_buildTestApp(
        child:
            MSXInvitationMainFooterSection(isLogin: false, faqList: _faqList),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(MSXMainBottomWidget), findsOneWidget);
      expect(find.byType(MSXCommonButton), findsOneWidget);
      expect(find.text('立即赚取佣金'), findsOneWidget);
      expect(find.byType(MSXCommonFaqWidget), findsNothing);
      expect(find.text('FAQ'), findsNothing);
    });

    testWidgets('已登录时隐藏底部按钮并展示 FAQ', (tester) async {
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
        ..userId = 9527
        ..token = 'test-token';

      await tester.pumpWidget(_buildTestApp(
        child: MSXInvitationMainFooterSection(isLogin: true, faqList: _faqList),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(MSXCommonFaqWidget), findsOneWidget);
      expect(find.text('FAQ'), findsOneWidget);
      expect(find.byType(MSXMainBottomWidget), findsNothing);
      expect(find.text('立即赚取佣金'), findsNothing);
    });
  });
}
