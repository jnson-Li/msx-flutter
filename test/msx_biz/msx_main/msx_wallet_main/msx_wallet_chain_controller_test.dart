// 链上控制器替身跳过真实 onInit：它会发起网络请求，这里只验证退出登录时的数据清理。
// ignore_for_file: must_call_super

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_onchain_list_model.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/assets/msx_model/msx_asset_position_list_model.dart';

/// 不触网的链上控制器。
class _Chain extends MSXWalletChainController {
  @override
  void onInit() {}
  @override
  void onClose() {}
}

/// 挂载最小 Riverpod 环境，让 [kGlobalRef] 可用于余额模型的零值文案初始化。
Future<void> _mountRef(WidgetTester tester) async {
  await tester.pumpWidget(ProviderScope(
    child: MaterialApp(
      home: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return const SizedBox();
      }),
    ),
  ));
}

void main() {
  group('clearData', () {
    testWidgets('清空资产、持仓和总资产，回到等待加载', (tester) async {
      await _mountRef(tester);
      final controller = _Chain();
      controller.isWaitingLoad.value = false;
      controller.onChainAssetList.add(MSXWalletOnchainListModel(symbol: 'SOL'));
      controller.onChainPositionList
          .add(XCMAssetPositionListModel.fromJson({'symbol': 'SOL'}));
      controller.blanceModel.value.totalAssetsAmount.value = '123.45';
      controller.blanceModel.value.totalAssetsConvertAmount.value = '999.00';

      controller.clearData();

      expect(controller.isWaitingLoad.value, isTrue);
      expect(controller.onChainAssetList, isEmpty);
      expect(controller.onChainPositionList, isEmpty);
      expect(controller.blanceModel.value.totalAssetsAmount.value, '0.00');
      expect(
          controller.blanceModel.value.totalAssetsConvertAmount.value, '0.00');
    });

    testWidgets('尚无数据时重复清理不抛异常', (tester) async {
      await _mountRef(tester);
      final controller = _Chain();

      controller.clearData();

      expect(controller.clearData, returnsNormally);
      expect(controller.onChainAssetList, isEmpty);
    });
  });
}
