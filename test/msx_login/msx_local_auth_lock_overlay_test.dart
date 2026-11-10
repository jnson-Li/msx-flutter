import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

class _FakeAuthentication extends LocalAuthentication {
  Object result = false;

  @override
  Future<bool> authenticate({
    required String localizedReason,
    Iterable<Object> authMessages = const [],
    AuthenticationOptions options = const AuthenticationOptions(),
  }) async {
    final value = result;
    if (value is bool) return value;
    if (value is Future<bool>) return value;
    throw value;
  }
}

void main() {
  setUp(() async => Lokalise.initMock());

  for (final failure in <Object>[false, PlatformException(code: 'LockedOut')]) {
    testWidgets('认证取消或锁定时保留遮罩，重试成功后恢复操作 ($failure)', (tester) async {
      final auth = MSXLocalAuth();
      final original = auth.localAuth;
      final originalError = auth.lastErrorCode;
      final fake = _FakeAuthentication()..result = failure;
      auth.localAuth = fake;
      addTearDown(() {
        auth.dismissBackground();
        auth.localAuth = original;
        auth.lastErrorCode = originalError;
      });

      late BuildContext pageContext;
      var taps = 0;
      await tester.pumpWidget(MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp(
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            home: Scaffold(
              body: Center(
                child: Builder(builder: (context) {
                  pageContext = context;
                  return TextButton(
                    onPressed: () => taps++,
                    child: const Text('受保护操作'),
                  );
                }),
              ),
            ),
          )));

      await tester.pumpAndSettle();
      final action = find.text('受保护操作');
      final position = tester.getCenter(action);
      Future<bool> authenticate() => auth.authenticate(
            pageContext,
            showBackground: true,
            background: const MSXLocalAuthPage(isFaceId: true),
          );

      expect(await authenticate(), isFalse);
      await tester.pump();
      expect(auth.entry?.mounted, isTrue);
      await tester.tapAt(position);
      expect(taps, 0);

      final retry = Completer<bool>();
      fake.result = retry.future;
      await tester.tap(find.byKey(const ValueKey('local-auth-verify-btn')));
      await tester.pump();
      expect(find.byType(MSXLocalAuthPage), findsOneWidget);
      retry.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(MSXLocalAuthPage), findsNothing);
      await tester.tapAt(position);
      expect(taps, 1);
    });
  }
}
