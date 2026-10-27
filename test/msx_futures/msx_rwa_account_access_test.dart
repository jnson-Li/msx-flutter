import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_futures/msx_services/msx_rwa_futures_account_access.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  test('anonymous entry redirects to login without requesting or opening',
      () async {
    final h = _Harness()..account = null;
    expect(await h.guard().ensure(), isFalse);
    expect(h.logins, 1);
    expect(h.requests, 0);
    expect(h.dialogs, 0);
    expect(h.updates, isEmpty);
  });

  test('logged in and opened returns true without an opening dialog', () async {
    final h = _Harness()..response = {'open': true};
    expect(await h.guard().ensure(), isTrue);
    expect(h.requests, 1);
    expect(h.dialogs, 0);
    expect(h.updates, [true]);
  });

  for (final response in <dynamic>[
    null,
    {'open': false}
  ]) {
    test(
        'unopened response $response opens the dialog and continues on success',
        () async {
      final h = _Harness()..response = response;
      expect(await h.guard().ensure(), isTrue);
      expect(h.dialogs, 1);
      expect(h.updates, [false, true]);
    });
  }

  test('cancelled or unsuccessful opening does not allow the business action',
      () async {
    final h = _Harness()..completed = false;
    expect(await h.guard().ensure(), isFalse);
    expect(h.dialogs, 1);
    expect(h.updates, [false]);
  });

  test('login and later refresh recheck the server rather than cached status',
      () async {
    final h = _Harness()..account = null;
    expect(await h.guard().ensure(), isFalse);
    h.account = 'session-a';
    h.completed = false;
    expect(await h.guard().ensure(), isFalse);
    h.response = {'open': true};
    expect(await h.guard().ensure(), isTrue);
    expect(h.requests, 2);
    h.account = null;
    expect(await h.guard().ensure(), isFalse);
    expect(h.requests, 2);
  });

  for (final next in <String?>[null, 'session-b']) {
    test('logout or account switch during lookup rejects old response: $next',
        () async {
      final h = _Harness();
      final response = Completer<dynamic>();
      h.response = response.future;
      final pending = h.guard().ensure();
      h.account = next;
      response.complete({'open': true});
      expect(await pending, isFalse);
      expect(h.dialogs, 0);
      expect(h.updates, isEmpty);
    });
  }

  test('leaving the business page during opening prevents continuing',
      () async {
    final h = _Harness();
    h.beforeOpeningCompletes = () => h.active = false;
    expect(await h.guard().ensure(), isFalse);
    expect(h.updates, [false]);
  });

  test('switching accounts during opening prevents continuing', () async {
    final h = _Harness();
    h.beforeOpeningCompletes = () => h.account = 'session-b';
    expect(await h.guard().ensure(), isFalse);
    expect(h.updates, [false]);
  });

  test('invalid open value is treated as unopened and prompts to open account',
      () async {
    final h = _Harness()..response = {'open': 'invalid'};
    expect(await h.guard().ensure(), isTrue);
    expect(h.errors, isEmpty);
    expect(h.dialogs, 1);
    expect(h.updates, [false, true]);
  });

  test('disposed entry makes no login, account or dialog calls', () async {
    final h = _Harness()..active = false;
    expect(await h.guard().ensure(), isFalse);
    expect(h.logins, 0);
    expect(h.requests, 0);
    expect(h.dialogs, 0);
  });
}

// 使用真实账户响应解析与会话校验，仅替换网络、导航和弹窗结果。
class _Harness {
  String? account = 'session-a';
  bool active = true;
  dynamic response = <String, dynamic>{'open': false};
  bool completed = true;
  void Function()? beforeOpeningCompletes;
  int requests = 0;
  int logins = 0;
  int dialogs = 0;
  final updates = <bool>[];
  final errors = <Object>[];

  MSXRwaFuturesAccountAccess guard() {
    final repository = MSXFuturesAccountRepository(
      MSXKlineMarketType.rwaFutures,
      account: () => account,
      request: (method, path, domain, params) async {
        requests++;
        expect(path, '/ex/future-u/user/rwa/account/info');
        return response;
      },
    );
    return MSXRwaFuturesAccountAccess(
      currentAccount: () => account,
      isActive: () => active,
      requestLogin: () => logins++,
      loadIsOpen: repository.isOpen,
      showOpening: () async {
        dialogs++;
        beforeOpeningCompletes?.call();
        return completed;
      },
      updateOpenState: updates.add,
      onError: errors.add,
    );
  }
}
