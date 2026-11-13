import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_new_funding_history_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

MSXNewFundingRecord _record(String? id) {
  return MSXNewFundingRecord(
    id: id,
    currency: 'USDT',
    amount: '1',
    side: 'ADD',
    type: 'TRANSFER_IN',
    bizType: 'SPOT',
    toBizType: 'FUND',
    timestamp: 1792489600000,
  );
}

List<MSXNewFundingRecord> _records(int from, int count) {
  return [for (var i = 0; i < count; i++) _record('${from + i}')];
}

/// 按调用顺序返回预设结果，并记录每次请求的查询参数。
class _FakeFundRecordsRepository extends MSXWalletRepository {
  final queries = <MSXNewFundingRecordQuery>[];
  final responses = <Object?>[];

  @override
  Future<MSXNewFundingRecordPage?> getFundRecords(
    MSXNewFundingRecordQuery query,
  ) async {
    queries.add(query);
    final response = responses.removeAt(0);
    if (response is Error) {
      throw response;
    }
    return response as MSXNewFundingRecordPage?;
  }
}

void main() {
  group('资金流水查询参数', () {
    test('首页只带 page=1 和 size=20，不再带游标参数', () {
      expect(
        const MSXNewFundingRecordQuery().toParameters(),
        {'page': 1, 'size': 20},
      );
    });

    test('翻页和筛选时带上页码、收支和起止时间', () {
      const query = MSXNewFundingRecordQuery(
        side: MSXNewFundingRecordSideFilter.income,
        startTime: 1000,
        endTime: 2000,
        page: 3,
      );
      expect(query.toParameters(), {
        'page': 3,
        'size': 20,
        'side': 'ADD',
        'startTime': 1000,
        'endTime': 2000,
      });
    });

    test('服务端没给 hasNext 时，满 20 条才认为还有下一页', () {
      List<Map<String, Object>> items(int count) => [
            for (var i = 0; i < count; i++) {'id': '$i'},
          ];
      expect(
        MSXNewFundingRecordPage.tryParse({'items': items(20)})!.hasNext,
        isTrue,
      );
      expect(
        MSXNewFundingRecordPage.tryParse({'items': items(19)})!.hasNext,
        isFalse,
      );
    });
  });

  group('资金流水按 id 去重', () {
    List<String?> ids(List<MSXNewFundingRecord> records) =>
        records.map((record) => record.id).toList();

    test('过滤已加载过的 id，保留顺序', () {
      final result = MSXNewFundingRecordPage.excludeLoaded(
        [_record('1'), _record('2')],
        [_record('2'), _record('3'), _record('4')],
      );
      expect(ids(result), ['3', '4']);
    });

    test('同一页内重复的 id 只保留第一条', () {
      final result = MSXNewFundingRecordPage.excludeLoaded(
        const [],
        [_record('1'), _record('1'), _record('2')],
      );
      expect(ids(result), ['1', '2']);
    });

    test('没有 id 的记录无法判断重复，原样保留', () {
      final result = MSXNewFundingRecordPage.excludeLoaded(
        [_record(null)],
        [_record(null), _record(''), _record('1')],
      );
      expect(ids(result), [null, '', '1']);
    });
  });

  group('资金流水页码翻页', () {
    late MSXUserInfoModel? previousUser;
    late _FakeFundRecordsRepository repository;
    late MSXWalletNewFundingHistoryController controller;

    List<int> requestedPages() =>
        repository.queries.map((query) => query.page).toList();

    setUp(() {
      previousUser = MSXUserInfoCase().getUserInfoCase;
      MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel()
        ..userId = 1
        ..token = 'mock-token';
      repository = _FakeFundRecordsRepository();
      controller = MSXWalletNewFundingHistoryController(repository: repository);
    });

    tearDown(() {
      MSXUserInfoCase().setUserInfoCase = previousUser;
    });

    test('刷新请求第 1 页，上拉依次请求第 2、3 页，没有下一页后不再请求', () async {
      repository.responses.addAll([
        MSXNewFundingRecordPage(hasNext: true, items: _records(1, 10)),
        MSXNewFundingRecordPage(hasNext: true, items: _records(11, 10)),
        MSXNewFundingRecordPage(hasNext: false, items: _records(21, 3)),
      ]);

      await controller.reload(replaceWithLoading: true);
      await controller.loadMore();
      final last = await controller.loadMore();
      final afterEnd = await controller.loadMore();

      expect(requestedPages(), [1, 2, 3]);
      expect(controller.records, hasLength(23));
      expect(last.hasMore, isFalse);
      expect(afterEnd.hasMore, isFalse);
      expect(controller.hasMore.value, isFalse);
    });

    test('上拉时下一页开头与已加载记录重复，只保留一条', () async {
      repository.responses.addAll([
        MSXNewFundingRecordPage(hasNext: true, items: _records(1, 10)),
        // 翻页期间新增了一条流水，第 1 页最后一条被挤到第 2 页开头。
        MSXNewFundingRecordPage(hasNext: true, items: _records(10, 10)),
      ]);

      await controller.reload(replaceWithLoading: true);
      await controller.loadMore();

      final ids = controller.records.map((record) => record.id).toList();
      expect(ids, hasLength(19));
      expect(ids.toSet(), hasLength(19));
      expect(ids.last, '19');
    });

    test('整页都重复时页码照常推进，下次上拉请求再下一页', () async {
      repository.responses.addAll([
        MSXNewFundingRecordPage(hasNext: true, items: _records(1, 10)),
        MSXNewFundingRecordPage(hasNext: true, items: _records(1, 10)),
        MSXNewFundingRecordPage(hasNext: false, items: _records(11, 2)),
      ]);

      await controller.reload(replaceWithLoading: true);
      final duplicated = await controller.loadMore();
      await controller.loadMore();

      expect(duplicated.hasMore, isTrue);
      expect(requestedPages(), [1, 2, 3]);
      expect(controller.records, hasLength(12));
    });

    test('上拉失败保留列表和页码，再次上拉重试同一页', () async {
      repository.responses.addAll([
        MSXNewFundingRecordPage(hasNext: true, items: _records(1, 10)),
        null,
        StateError('network'),
        MSXNewFundingRecordPage(hasNext: false, items: _records(11, 5)),
      ]);

      await controller.reload(replaceWithLoading: true);
      final parseFailed = await controller.loadMore();
      final thrown = await controller.loadMore();
      await controller.loadMore();

      expect(parseFailed.success, isFalse);
      expect(thrown.success, isFalse);
      expect(requestedPages(), [1, 2, 2, 2]);
      expect(controller.records, hasLength(15));
    });

    test('切换筛选后从第 1 页重新开始，并带上筛选参数', () async {
      repository.responses.addAll([
        MSXNewFundingRecordPage(hasNext: true, items: _records(1, 10)),
        MSXNewFundingRecordPage(hasNext: true, items: _records(11, 10)),
        MSXNewFundingRecordPage(hasNext: true, items: _records(101, 10)),
        MSXNewFundingRecordPage(hasNext: false, items: _records(111, 1)),
      ]);

      await controller.reload(replaceWithLoading: true);
      await controller.loadMore();
      await controller.changeSide(MSXNewFundingRecordSideFilter.expense);
      await controller.loadMore();

      expect(requestedPages(), [1, 2, 1, 2]);
      expect(repository.queries[2].toParameters()['side'], 'SUB');
      expect(controller.records.first.id, '101');
      expect(controller.records, hasLength(11));
    });
  });
}
