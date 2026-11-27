import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _SignupRequestRecord {
  const _SignupRequestRecord({required this.uniqueId, required this.lang});

  final String uniqueId;
  final String lang;
}

class _SignupDetailRepository extends MSXNotificationsRepository {
  _SignupDetailRepository({
    this.detailId = '7523709018646505472',
    this.detailContent = '<p><a href="sign-up">立即报名</a></p>',
  });

  final String? detailId;
  final String detailContent;
  final List<_SignupRequestRecord> signupRequests = [];
  int reportClickCalls = 0;

  MSXActivitySignupResult signupResult =
      const MSXActivitySignupResult(success: true);
  Completer<MSXActivitySignupResult>? pendingSignup;
  Object? signupError;

  @override
  Future<MSXUserLetterModel?> getUserLetterDetail({required String id}) async {
    return MSXUserLetterModel(
      id: detailId,
      title: '活动站内信',
      content: detailContent,
      groupCode: 'grp-signup',
      createTime: 1700000000000,
    );
  }

  @override
  Future<bool?> reportUserLetterClick({required String groupCode}) async {
    reportClickCalls++;
    return true;
  }

  @override
  Future<MSXActivitySignupResult> submitActivitySignup({
    required String uniqueId,
    required String lang,
  }) async {
    signupRequests.add(_SignupRequestRecord(uniqueId: uniqueId, lang: lang));
    if (pendingSignup != null) {
      return pendingSignup!.future;
    }
    if (signupError != null) {
      throw signupError!;
    }
    return signupResult;
  }
}

Future<void> _pumpSignupPage(
  WidgetTester tester, {
  required _SignupDetailRepository repository,
  String letterId = 'unique-from-route',
  bool isLoggedIn = true,
  VoidCallback? onNeedLogin,
  void Function(BuildContext, String)? onJumpUri,
  List<String>? successToasts,
  List<String>? errorToasts,
  String Function(BuildContext)? resolveApiLang,
}) async {
  await tester.pumpWidget(
    MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: MSXNotificationDetailPage(
          letterId: letterId,
          pageTitle: '活动通知',
          repository: repository,
          isLoggedIn: () => isLoggedIn,
          onNeedLogin: onNeedLogin,
          onJumpUri: onJumpUri,
          onShowSuccessToast: successToasts?.add,
          onShowErrorToast: errorToasts?.add,
          resolveApiLang: resolveApiLang,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapHtmlLink(WidgetTester tester, String label) async {
  final finder = find.textContaining(label, findRichText: true);
  expect(finder, findsOneWidget);
  await tester.tapAt(tester.getTopLeft(finder) + const Offset(8, 8));
}

void main() {
  setUp(() async => Lokalise.initMock());

  test('isSignupHref 仅严格匹配 sign-up 与 /sign-up', () {
    expect(MSXNotificationDetailPage.isSignupHref('sign-up'), isTrue);
    expect(MSXNotificationDetailPage.isSignupHref('/sign-up'), isTrue);

    for (final other in <String?>[
      null,
      '',
      ' ',
      ' sign-up ',
      'Sign-Up',
      '/SIGN-UP',
      'sign-up/',
      '/sign-up/',
      'sign-up?id=1',
      '/sign-up#top',
      'https://msx.com/sign-up',
      'msxpro://app.com/sign-up',
    ]) {
      expect(
        MSXNotificationDetailPage.isSignupHref(other),
        isFalse,
        reason: 'Expected false for $other',
      );
    }
  });

  for (final href in const ['sign-up', '/sign-up']) {
    testWidgets('已登录点击 href="$href" 提交详情 id 与语言码并提示成功且停留当前页', (tester) async {
      final repository = _SignupDetailRepository(
        detailId: '7523709018646505472',
        detailContent: '<p><a href="$href">立即报名</a></p>',
      );
      final successToasts = <String>[];
      final errorToasts = <String>[];
      var loginCalls = 0;
      String? jumpedUri;

      await _pumpSignupPage(
        tester,
        repository: repository,
        letterId: 'route-unique-999',
        onNeedLogin: () => loginCalls++,
        onJumpUri: (_, uri) => jumpedUri = uri,
        successToasts: successToasts,
        errorToasts: errorToasts,
      );

      await _tapHtmlLink(tester, '立即报名');
      await tester.pumpAndSettle();

      expect(loginCalls, 0);
      expect(repository.reportClickCalls, 0);
      expect(jumpedUri, isNull);
      expect(repository.signupRequests, hasLength(1));
      expect(
        repository.signupRequests.single.uniqueId,
        '7523709018646505472',
      );
      expect(repository.signupRequests.single.lang, 'cn');
      expect(successToasts, ['报名成功']);
      expect(errorToasts, isEmpty);
      expect(find.byType(MSXNotificationDetailPage), findsOneWidget);
    });
  }

  testWidgets('未登录点击报名链接唤起原生登录且不发起报名请求', (tester) async {
    final repository = _SignupDetailRepository();
    final successToasts = <String>[];
    final errorToasts = <String>[];
    var loginCalls = 0;

    await _pumpSignupPage(
      tester,
      repository: repository,
      isLoggedIn: false,
      onNeedLogin: () => loginCalls++,
      successToasts: successToasts,
      errorToasts: errorToasts,
    );

    await _tapHtmlLink(tester, '立即报名');
    await tester.pumpAndSettle();

    expect(loginCalls, 1);
    expect(repository.signupRequests, isEmpty);
    expect(successToasts, isEmpty);
    expect(errorToasts, isEmpty);
  });

  testWidgets('详情缺失有效 id 时提示失败且不回退使用路由 letterId 提交', (tester) async {
    for (final emptyId in <String?>[null, '', '   ']) {
      final repository = _SignupDetailRepository(detailId: emptyId);
      final errorToasts = <String>[];

      await _pumpSignupPage(
        tester,
        repository: repository,
        letterId: 'route-unique-should-not-use',
        errorToasts: errorToasts,
      );

      await _tapHtmlLink(tester, '立即报名');
      await tester.pumpAndSettle();

      expect(repository.signupRequests, isEmpty);
      expect(errorToasts, ['报名失败，请稍后重试']);
    }
  });

  testWidgets('报名请求进行中重复点击仅发送一次请求且结束后释放锁', (tester) async {
    final completer = Completer<MSXActivitySignupResult>();
    final repository = _SignupDetailRepository()..pendingSignup = completer;
    final successToasts = <String>[];

    await _pumpSignupPage(
      tester,
      repository: repository,
      successToasts: successToasts,
    );

    await _tapHtmlLink(tester, '立即报名');
    await tester.pump();
    await _tapHtmlLink(tester, '立即报名');
    await tester.pump();

    expect(repository.signupRequests, hasLength(1));

    completer.complete(const MSXActivitySignupResult(success: true));
    await tester.pumpAndSettle();

    expect(successToasts, ['报名成功']);
  });

  testWidgets('业务失败优先展示 data.message，失败后允许重新点击重试', (tester) async {
    final repository = _SignupDetailRepository()
      ..signupResult = const MSXActivitySignupResult(
        success: false,
        message: '活动已结束',
      );
    final successToasts = <String>[];
    final errorToasts = <String>[];

    await _pumpSignupPage(
      tester,
      repository: repository,
      successToasts: successToasts,
      errorToasts: errorToasts,
    );

    await _tapHtmlLink(tester, '立即报名');
    await tester.pumpAndSettle();

    expect(errorToasts, ['活动已结束']);
    expect(successToasts, isEmpty);

    repository.signupResult = const MSXActivitySignupResult(success: true);
    await _tapHtmlLink(tester, '立即报名');
    await tester.pumpAndSettle();

    expect(repository.signupRequests, hasLength(2));
    expect(successToasts, ['报名成功']);
  });

  testWidgets('无服务端文案失败与异常时兜底提示通用文案且可重试', (tester) async {
    final repository = _SignupDetailRepository()
      ..signupError = StateError('network timeout');
    final errorToasts = <String>[];
    final successToasts = <String>[];

    await _pumpSignupPage(
      tester,
      repository: repository,
      errorToasts: errorToasts,
      successToasts: successToasts,
    );

    await _tapHtmlLink(tester, '立即报名');
    await tester.pumpAndSettle();

    expect(errorToasts, ['报名失败，请稍后重试']);

    repository.signupError = null;
    repository.signupResult = const MSXActivitySignupResult(success: false);
    await _tapHtmlLink(tester, '立即报名');
    await tester.pumpAndSettle();

    expect(errorToasts, ['报名失败，请稍后重试', '报名失败，请稍后重试']);
    expect(repository.signupRequests, hasLength(2));
  });

  testWidgets('同正文内非报名链接仍走既有点击上报与跳转而不触发报名', (tester) async {
    final repository = _SignupDetailRepository(
      detailContent:
          '<p><a href="https://msx.com/sign-up">查看活动详情</a> | <a href="sign-up">立即报名</a></p>',
    );
    String? jumpedUri;

    await _pumpSignupPage(
      tester,
      repository: repository,
      onJumpUri: (_, uri) => jumpedUri = uri,
    );

    await _tapHtmlLink(tester, '查看活动详情');
    await tester.pumpAndSettle();

    expect(repository.reportClickCalls, 1);
    expect(jumpedUri, 'https://msx.com/sign-up');
    expect(repository.signupRequests, isEmpty);
  });
}
