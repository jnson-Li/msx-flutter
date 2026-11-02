import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_add_address_inner_page.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

/// 可控的收款账号校验接口：记录调用参数，由测试决定何时返回结果
class _FakeAccountChecker {
  final List<String> names = [];
  final List<Completer<MSXUserInfoModel?>> pending = [];

  Future<MSXUserInfoModel?> call(
      String? countryCode, String name, ApiErrorHandler handle) {
    names.add(name);
    final completer = Completer<MSXUserInfoModel?>();
    pending.add(completer);
    return completer.future;
  }
}

const _debounce = Duration(milliseconds: 500);

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });

  Future<void> pumpPage(
      WidgetTester tester, _FakeAccountChecker checker) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MSXAppTheme(
          theme: MSXAppThemeData.dark(),
          // ignore: prefer_const_constructors
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: MSXWalletsAddAddressInnerPage(
              null,
              'CN',
              null,
              accountChecker: checker.call,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool addButtonEnabled(WidgetTester tester) {
    return tester.widget<MSXCommonButton>(find.byType(MSXCommonButton)).enable;
  }

  Finder accountInput() => find.byType(TextField).first;

  Lt l10n(WidgetTester tester) =>
      Lt.of(tester.element(find.byType(MSXWalletsAddAddressInnerPage)));

  /// 返回校验结果；页面在 await 之后才 setState，需 elapse 先执行微任务再绘制新帧
  Future<void> resolveCheck(
      WidgetTester tester, Completer<MSXUserInfoModel?> completer) async {
    completer.complete(MSXUserInfoModel(userId: 1));
    await tester.pump(Duration.zero);
  }

  testWidgets('未填写账号时添加地址按钮不可点', (tester) async {
    final checker = _FakeAccountChecker();
    await pumpPage(tester, checker);

    expect(addButtonEnabled(tester), isFalse);
    expect(checker.names, isEmpty);
  });

  testWidgets('邮箱格式错误时不请求校验接口且按钮不可点', (tester) async {
    final checker = _FakeAccountChecker();
    await pumpPage(tester, checker);

    await tester.enterText(accountInput(), 'not-an-email');
    await tester.pump(_debounce);
    await tester.pump();

    expect(checker.names, isEmpty);
    expect(addButtonEnabled(tester), isFalse);
  });

  testWidgets('邮箱通过后端校验后按钮才可点', (tester) async {
    final checker = _FakeAccountChecker();
    await pumpPage(tester, checker);

    await tester.enterText(accountInput(), 'user@example.com');
    await tester.pump();
    // 防抖未结束、校验未返回前不可点
    expect(addButtonEnabled(tester), isFalse);

    await tester.pump(_debounce);
    expect(checker.names, ['user@example.com']);
    expect(addButtonEnabled(tester), isFalse);

    await resolveCheck(tester, checker.pending.single);
    expect(addButtonEnabled(tester), isTrue);
  });

  testWidgets('校验通过后修改账号，按钮立即变为不可点直到重新校验通过', (tester) async {
    final checker = _FakeAccountChecker();
    await pumpPage(tester, checker);

    await tester.enterText(accountInput(), 'user@example.com');
    await tester.pump(_debounce);
    await resolveCheck(tester, checker.pending.single);
    expect(addButtonEnabled(tester), isTrue);

    await tester.enterText(accountInput(), 'other@example.com');
    await tester.pump();
    expect(addButtonEnabled(tester), isFalse);

    await tester.pump(_debounce);
    expect(checker.names.last, 'other@example.com');
    await resolveCheck(tester, checker.pending.last);
    expect(addButtonEnabled(tester), isTrue);
  });

  testWidgets('旧账号的校验结果晚到时不会清掉当前输入的错误提示', (tester) async {
    final checker = _FakeAccountChecker();
    await pumpPage(tester, checker);

    await tester.enterText(accountInput(), 'user@example.com');
    await tester.pump(_debounce);
    expect(checker.names, ['user@example.com']);

    // 旧请求未返回时用户改成格式错误的内容
    await tester.enterText(accountInput(), 'user@');
    await tester.pump(_debounce);
    await tester.pump();
    final formatWarning = l10n(tester).tfa_input_right_email;
    expect(find.text(formatWarning), findsOneWidget);

    await resolveCheck(tester, checker.pending.single);
    expect(find.text(formatWarning), findsOneWidget);
    expect(addButtonEnabled(tester), isFalse);
  });

  testWidgets('防抖期间切换账号类型，不再按新类型校验切换前输入的账号', (tester) async {
    final checker = _FakeAccountChecker();
    await pumpPage(tester, checker);
    final strings = l10n(tester);

    await tester.tap(find.text(strings.wallet_withdraw_user_id).first);
    await tester.pumpAndSettle();
    await tester.enterText(accountInput(), '12345');
    await tester.pump();

    // 防抖未结束时切回邮箱，输入框被清空，不应出现针对旧输入的邮箱格式提示
    await tester.tap(find.text(strings.wallet_withdraw_email).first);
    // Tab 组件在切换动画结束后才回调 tabValueChanged
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(_debounce);
    await tester.pump();

    expect(checker.names, isEmpty);
    expect(find.text(strings.tfa_input_right_email), findsNothing);
    expect(addButtonEnabled(tester), isFalse);
  });
}
