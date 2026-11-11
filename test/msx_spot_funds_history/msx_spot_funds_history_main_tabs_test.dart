import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_spot_funds_history/msx_spot_funds_history_main.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

void main() {
  group('资金历史记录 Tab', () {
    test('旧买币记录链接回退到首个仍可见的记录', () {
      for (final includeDepositWithdraw in [true, false]) {
        final tabs = spotFundsHistoryTabs(
          showFinancial: true,
          includeDepositWithdraw: includeDepositWithdraw,
        );
        expect(tabs, isNot(contains(MSXSpotFundsHistoryTag.OTCBuy)));
        final index =
            spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.OTCBuy);
        expect(
          tabs[index],
          includeDepositWithdraw
              ? MSXSpotFundsHistoryTag.Deposit
              : MSXSpotFundsHistoryTag.MSXTransfer,
        );
      }
    });

    test('不展示分发 Tab，其余 Tab 顺序保持不变', () {
      expect(spotFundsHistoryTabs(showFinancial: true), [
        MSXSpotFundsHistoryTag.Deposit,
        MSXSpotFundsHistoryTag.Withdraw,
        MSXSpotFundsHistoryTag.MSXTransfer,
        MSXSpotFundsHistoryTag.Trade,
        MSXSpotFundsHistoryTag.Financial,
        MSXSpotFundsHistoryTag.launchpad,
      ]);
    });

    test('渠道隐藏理财时不展示理财 Tab', () {
      final tabs = spotFundsHistoryTabs(showFinancial: false);

      expect(tabs, isNot(contains(MSXSpotFundsHistoryTag.Financial)));
      expect(tabs, isNot(contains(MSXSpotFundsHistoryTag.Distribute)));
      expect(tabs.last, MSXSpotFundsHistoryTag.launchpad);
    });

    test('初始 Tab 定位到路由指定的已展示 Tab', () {
      final tabs = spotFundsHistoryTabs(showFinancial: true);

      expect(
          spotFundsHistoryInitialIndex(
              tabs, MSXSpotFundsHistoryTag.MSXTransfer),
          2);
      expect(
          spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.launchpad),
          5);
    });

    test('路由指定分发或被隐藏的理财时回退到第一个 Tab', () {
      final withFinancial = spotFundsHistoryTabs(showFinancial: true);
      final withoutFinancial = spotFundsHistoryTabs(showFinancial: false);

      expect(
          spotFundsHistoryInitialIndex(
              withFinancial, MSXSpotFundsHistoryTag.Distribute),
          0);
      expect(
          spotFundsHistoryInitialIndex(
              withoutFinancial, MSXSpotFundsHistoryTag.Financial),
          0);
    });

    test('币币现货入口隐藏充值、提现，其余 Tab 顺序不变', () {
      expect(
          spotFundsHistoryTabs(
              showFinancial: true, includeDepositWithdraw: false),
          [
            MSXSpotFundsHistoryTag.MSXTransfer,
            MSXSpotFundsHistoryTag.Trade,
            MSXSpotFundsHistoryTag.Financial,
            MSXSpotFundsHistoryTag.launchpad,
          ]);
    });

    test('隐藏充提后路由指定充值也回到划转', () {
      final tabs = spotFundsHistoryTabs(
          showFinancial: false, includeDepositWithdraw: false);

      expect(tabs.first, MSXSpotFundsHistoryTag.MSXTransfer);
      expect(
          spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.Deposit),
          0);
      expect(
          spotFundsHistoryInitialIndex(tabs, MSXSpotFundsHistoryTag.Withdraw),
          0);
      expect(
          spotFundsHistoryInitialIndex(
              tabs, MSXSpotFundsHistoryTag.MSXTransfer),
          0);
    });
  });

  group('资金历史记录路由参数', () {
    test('只有 depositWithdraw=0 才隐藏充提，缺失或非法值都展示', () {
      expect(spotFundsHistoryIncludeDepositWithdraw('0'), isFalse);
      expect(spotFundsHistoryIncludeDepositWithdraw(null), isTrue);
      expect(spotFundsHistoryIncludeDepositWithdraw(''), isTrue);
      expect(spotFundsHistoryIncludeDepositWithdraw('1'), isTrue);
      expect(spotFundsHistoryIncludeDepositWithdraw('false'), isTrue);
    });

    test('默认链接不带隐藏参数，隐藏时追加 depositWithdraw=0', () {
      expect(
        MSXRouterManifest.spotFundsHistoryMain(MSXSpotFundsHistoryTag.Deposit),
        '/spot_funds_history_main?type=Deposit',
      );
      expect(
        MSXRouterManifest.spotFundsHistoryMain(
            MSXSpotFundsHistoryTag.MSXTransfer,
            includeDepositWithdraw: false),
        '/spot_funds_history_main?type=MCMTransfer&depositWithdraw=0',
      );
    });

    test('RWA 入口追加 product=rwa，币币入口不带产品参数', () {
      expect(
        MSXRouterManifest.spotFundsHistoryMain(MSXSpotFundsHistoryTag.Trade,
            product: MSXSpotProduct.rwa),
        '/spot_funds_history_main?type=Trade&product=rwa',
      );
      expect(
        MSXRouterManifest.spotFundsHistoryMain(MSXSpotFundsHistoryTag.Trade,
            product: MSXSpotProduct.spot),
        '/spot_funds_history_main?type=Trade',
      );
    });

    test('只有 product=rwa 解析为 RWA，缺失或非法值都回到币币', () {
      expect(msxSpotProductFromTradeQuery('rwa'), MSXSpotProduct.rwa);
      expect(msxSpotProductFromTradeQuery(null), MSXSpotProduct.spot);
      expect(msxSpotProductFromTradeQuery(''), MSXSpotProduct.spot);
      expect(msxSpotProductFromTradeQuery('spot'), MSXSpotProduct.spot);
      expect(msxSpotProductFromTradeQuery('RWA'), MSXSpotProduct.spot);
    });
  });
}
