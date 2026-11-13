import 'package:flutter_test/flutter_test.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_model/msx_copy_trade_model.dart';

void main() {
  test('settlement summary preserves precise text and normalizes the timestamp',
      () {
    const amounts = {
      'totalProfitShare': '120.00000001',
      'lastProfitShare': '2.5000',
      'totalExpectProfitShare': '0.00000001',
      'leaderProfitRate': '0.1250',
    };
    final summary = MSXProfitShareSummaryModel.fromJson({
      ...amounts,
      'nextProfitShareSettlementTime': '1700000000000',
    });
    expect(summary.toJson(),
        {...amounts, 'nextProfitShareSettlementTime': 1700000000000});
  });

  test('settlement history preserves pagination and negative or zero amounts',
      () {
    const payload = {
      'hasPrev': true,
      'hasNext': false,
      'items': [
        {'statTime': 1700000000000, 'amount': '-0.00000001'},
        {'statTime': 1700000001000, 'amount': '0.00'},
      ],
    };
    final history = MSXProfitShareHistoryModel.fromJson(payload);
    expect(history.items!.map((item) => item.amount), ['-0.00000001', '0.00']);
    expect(history.toJson(), payload);
    expect(MSXProfitShareHistoryModel.fromJson({'items': []}).items, isEmpty);
    expect(MSXProfitShareHistoryModel.fromJson({}).items, isNull);
  });

  test('pending and historical details decode follower IDs and amounts', () {
    const item = {
      'id': '12',
      'avatar': 'avatar-a',
      'nickName': 'Follower',
      'userId': '3',
      'accountId': '5',
      'amount': '0.00000004',
    };
    final expectedItem = {...item, 'id': 12, 'userId': 3, 'accountId': 5};
    const pendingFields = {
      'firstFollowTime': '1700000000000',
      'followDays': '17'
    };
    final pending = MSXProfitShareExpectModel.fromJson(
      {
        'hasPrev': false,
        'hasNext': true,
        'items': [
          {...item, ...pendingFields}
        ]
      },
      copyTradeType: MSXCopyTradeType.futures,
    );
    expect(pending.toJson(), {
      'hasPrev': false,
      'hasNext': true,
      'items': [
        {...expectedItem, 'firstFollowTime': 1700000000000, 'followDays': 17}
      ],
    });

    final history = MSXProfitShareHistoryDetailModel.fromJson(
      {
        'hasPrev': true,
        'hasNext': false,
        'items': [item]
      },
      copyTradeType: MSXCopyTradeType.spot,
    );
    expect(history.toJson(), {
      'hasPrev': true,
      'hasNext': false,
      'items': [expectedItem],
    });
  });

  test('follower and leader summaries retain the sign and precision of amounts',
      () {
    const follower = {
      'todayProfit': '-0.00000001',
      'floatProfit': '0.00',
      'totalProfit': '12.12345678',
      'fundAmount': '100.00',
      'frozenAmount': '18.50',
      'availableAmount': '81.50',
    };
    const futuresProfit = {
      'todayProfit': '-0.00000001',
      'availableBalance': '81.50'
    };
    const leader = {
      'totalExpectProfitShare': '12.12345678',
      'manageAssets': '100.00'
    };
    expect(MSXMyFollowerStatsModel.fromJson(follower).toJson(), follower);
    expect(
        MSXMyFollowProfitModel.fromJson(futuresProfit).toJson(), futuresProfit);
    expect(MSXMyLeaderStatsModel.fromJson(leader).toJson(), leader);
  });
}
