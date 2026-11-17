import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_macro_controller.dart';

void main() {
  test('精选宏观只 POST 公开路径，不带请求体', () async {
    final calls = <String>[];
    final repo = MSXQuotaMacroRepository(
      post: ({required String path}) {
        calls.add(path);
        return Future.value({
          'cpi': [
            {'date': '2026-03', 'previous_amout': 1, 'forecast_amout': 2},
          ],
        });
      },
    );

    final group = await repo.fetchFeatured();

    expect(calls, ['/ex/spot/market/public/macro/featured']);
    expect(msxQuotaMacroFeaturedPath, contains('/public/'));
    expect(group.cpi.single.left.toString(), '1');
  });

  test('第一次失败后再刷新成功，清掉失败并留下新数据', () async {
    var fail = true;
    final errors = <String>[];
    final controller = MSXQuotaMacroController(
      source: _ScriptedSource(() async {
        if (fail) {
          throw StateError('macro');
        }
        return MSXQuotaMacroGroup.parse({
          'cpi': [
            {
              'date': '2026-03',
              'previous_amout': '3.26',
              'forecast_amout': '3.4'
            },
          ],
        });
      }),
      onError: (message, _) => errors.add(message),
    );
    addTearDown(controller.dispose);

    await controller.reload();
    expect(controller.failed, isTrue);
    expect(controller.group, isNull);
    expect(controller.loading, isFalse);
    expect(errors, ['宏观数据加载失败 type=StateError']);

    fail = false;
    await controller.reload();

    expect(controller.failed, isFalse);
    expect(controller.loading, isFalse);
    expect(controller.group?.cpi.single.date, '2026-03');
    expect(errors, hasLength(1));
  });

  test('销毁后才返回的失败不再改状态也不再上报', () async {
    final gate = Completer<MSXQuotaMacroGroup>();
    final errors = <String>[];
    final controller = MSXQuotaMacroController(
      source: _ScriptedSource(() => gate.future),
      onError: (message, _) => errors.add(message),
    );
    var notes = 0;
    controller.addListener(() => notes++);
    final pending = controller.reload();
    final before = notes;

    controller.dispose();
    gate.completeError(StateError('late'));
    await pending;

    expect(notes, before);
    expect(errors, isEmpty);
    expect(controller.failed, isFalse);
  });
}

class _ScriptedSource implements MSXQuotaMacroSource {
  _ScriptedSource(this._next);

  final Future<MSXQuotaMacroGroup> Function() _next;

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() => _next();
}
