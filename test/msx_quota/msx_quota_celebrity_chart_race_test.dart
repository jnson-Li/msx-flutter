import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_celebrity_controller.dart';

MSXQuotaCelebrity _person(int id) {
  return MSXQuotaCelebrity(
    id: id,
    avatar: '',
    name: 'p$id',
    rate250d: Decimal.one,
  );
}

MSXQuotaCelebrityChart _chart(List<String> rates) {
  return MSXQuotaCelebrityChart(
    points: [
      for (final rate in rates)
        MSXQuotaCelebrityChartPoint(
            date: rate, changeRate: Decimal.parse(rate)),
    ],
  );
}

/// 名单和曲线都挂起，按调用顺序完成，用来制造新旧两轮交错。
class _RaceSource implements MSXQuotaCelebritySource {
  final List<Completer<List<MSXQuotaCelebrity>>> tops = [];
  final List<Completer<MSXQuotaCelebrityChart>> charts = [];

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() {
    final gate = Completer<List<MSXQuotaCelebrity>>();
    tops.add(gate);
    return gate.future;
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) {
    final gate = Completer<MSXQuotaCelebrityChart>();
    charts.add(gate);
    return gate.future;
  }
}

/// 第一轮曲线立即返回，第二轮曲线挂起。
class _SecondChartHeld implements MSXQuotaCelebritySource {
  _SecondChartHeld(this.items);

  final List<MSXQuotaCelebrity> items;
  int tops = 0;
  final Completer<MSXQuotaCelebrityChart> secondChart =
      Completer<MSXQuotaCelebrityChart>();

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    tops++;
    return items;
  }

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) {
    if (tops == 1) {
      return Future.value(_chart(['1', '2']));
    }
    return secondChart.future;
  }
}

Future<void> _until(bool Function() ready) async {
  for (var i = 0; i < 20 && !ready(); i++) {
    await Future<void>.delayed(Duration.zero);
  }
  expect(ready(), isTrue);
}

void main() {
  group('MSXQuotaCelebrityController 曲线竞态', () {
    test('先发起的曲线在新一轮开始后不能写回 sparks', () async {
      final source = _RaceSource();
      final errors = <String>[];
      final controller = MSXQuotaCelebrityController(
        source: source,
        onError: (message, _) => errors.add(message),
      );
      addTearDown(controller.dispose);

      final first = controller.reload();
      await _until(() => source.tops.isNotEmpty);
      source.tops[0].complete([_person(28)]);
      await _until(() => source.charts.isNotEmpty);

      final second = controller.reload();
      await _until(() => source.tops.length == 2);
      source.tops[1].complete([_person(31)]);
      await _until(() => source.charts.length == 2);

      // 第一轮曲线更晚返回，不能覆盖第二轮已经清空的曲线表。
      source.charts[0].complete(_chart(['9', '8']));
      await Future<void>.delayed(Duration.zero);
      expect(controller.sparks.containsKey(28), isFalse);
      expect(controller.items.single.id, 31);

      source.charts[1].complete(_chart(['3', '4']));
      await Future.wait([first, second]);

      expect(controller.sparks.keys, [31]);
      expect(controller.sparks[31], [3, 4]);
      expect(errors, isEmpty);
    });

    test('先发起的曲线失败时，新一轮已经开始就不再上报', () async {
      final source = _RaceSource();
      final errors = <String>[];
      final controller = MSXQuotaCelebrityController(
        source: source,
        onError: (message, _) => errors.add(message),
      );
      addTearDown(controller.dispose);

      final first = controller.reload();
      await _until(() => source.tops.isNotEmpty);
      source.tops[0].complete([_person(28)]);
      await _until(() => source.charts.isNotEmpty);
      final second = controller.reload();
      source.charts[0].completeError(StateError('old-chart'));
      await _until(() => source.tops.length == 2);
      source.tops[1].complete(const <MSXQuotaCelebrity>[]);
      await Future.wait([first, second]);

      expect(errors, isEmpty);
      expect(controller.failed, isFalse);
      expect(controller.sparks, isEmpty);
    });

    test('名单返回后先清空曲线，新曲线回来再写回', () async {
      final source = _SecondChartHeld([_person(28)]);
      final controller = MSXQuotaCelebrityController(source: source);
      addTearDown(controller.dispose);

      await controller.reload();
      expect(controller.sparks[28], [1, 2]);

      final second = controller.reload();
      await _until(() => source.tops == 2);

      expect(controller.items.single.id, 28);
      expect(controller.sparks, isEmpty);
      expect(controller.loading, isFalse);

      source.secondChart.complete(_chart(['5', '6']));
      await second;

      expect(controller.sparks[28], [5, 6]);
    });

    test('曲线还没回来时销毁，不再通知也不再上报', () async {
      final source = _RaceSource();
      final errors = <String>[];
      final controller = MSXQuotaCelebrityController(
        source: source,
        onError: (message, _) => errors.add(message),
      );
      var notes = 0;
      controller.addListener(() => notes++);

      final pending = controller.reload();
      await _until(() => source.tops.isNotEmpty);
      source.tops[0].complete([_person(28)]);
      await _until(() => source.charts.isNotEmpty);
      final before = notes;
      controller.dispose();
      source.charts[0].completeError(StateError('late'));
      await pending;

      expect(notes, before);
      expect(errors, isEmpty);
    });
  });
}
