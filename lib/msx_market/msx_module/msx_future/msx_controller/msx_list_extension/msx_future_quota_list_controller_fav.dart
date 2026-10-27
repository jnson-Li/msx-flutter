import 'package:msx/msx_common/msx_events/msx_collect_event.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/cex_copy_trade/msx_copy_trade_enum.dart';
import 'package:msx/cex_copy_trade/msx_utils/msx_copy_trade_utils.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_list_controller.dart';
import 'package:msx/msx_market/msx_module/msx_future/msx_future_debug.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 处理收藏逻辑
extension MSXFav on MSXFutureQuotaListController {
  /// 添加自选
  void addFavorite({
    required BuildContext context,
    required String symbol,
    String? contractType,
    String? cnName,
    String? enName,
  }) {
    final successText = context.l10n().collect_success;
    void add() {
      apiRepo
          .setOptional(
        symbol,
        type: 0,
        marketType: marketType,
        contractType: contractType,
        cnName: cnName,
        enName: enName,
      )
          .then((_) {
        XCMToast.success(successText);
        for (var element in listData) {
          if (element.symbol == symbol) {
            element.isOptional = true;
          }
        }
        eventBus.fire(MSXCollectEvent(page: 'futureList'));
        eventBus.fire(MSXCollectEvent(page: 'drawer'));
        refreshData();
      });
    }

    // 合约开通判断，开通后执行添加自选
    if (MSXUserInfoManager().isLogin()) {
      doNextIfFuturesOpened(
        context,
        copyTradeType: MSXCopyTradeType.futures,
        doNext: () => add(),
      );
    } else {
      add();
    }
  }

  /// 删除自选
  /// 是否仅更新收藏状态，true：不删除item   false：删除item
  void deleteFavorite(
      {required BuildContext context,
      required String symbol,
      String? contractType,
      String? cnName,
      String? enName}) {
    final successText = context.l10n().cancel_collect_success;
    apiRepo
        .setOptional(
      symbol,
      type: 1,
      marketType: marketType,
      contractType: contractType,
      cnName: cnName,
      enName: enName,
    )
        .then((value) {
      XCMToast.success(successText);
      for (var element in listData) {
        if (element.symbol == symbol) {
          element.isOptional = false;
        }
      }
      eventBus.fire(MSXCollectEvent(page: 'futureList'));
      eventBus.fire(MSXCollectEvent(page: 'drawer'));
      refreshData();
    }).onError((error, stackTrace) {});
  }

  /// 处理收藏事件
  void handleCollectEvent() async {
    try {
      futureApiLog('[FutureQuotaList] MSXAPI 开始处理收藏事件 [${tabBean.name ?? tabBean.id}]');
      await apiRepo.refreshFavoriteLists(
        List<MSXFuturesQuotaListBean>.from(listData),
        tabBean,
      );
      // // 找出收藏状态变化的条目
      // final changedSymbols = <String>[];
      // final collectChanges = <String>[];
      // for (int i = 0; i < listData.length && i < updatedList.length; i++) {
      //   if (listData[i].symbol == updatedList[i].symbol &&
      //       listData[i].isOptional != updatedList[i].isOptional) {
      //     final symbol = listData[i].symbol;
      //     if (symbol != null && symbol.isNotEmpty) {
      //       changedSymbols.add(symbol);
      //       final oldStatus = listData[i].isOptional == true ? '已收藏' : '未收藏';
      //       final newStatus =
      //           updatedList[i].isOptional == true ? '已收藏' : '未收藏';
      //       collectChanges.add('$symbol: $oldStatus → $newStatus');
      //     }
      //     // 更新数据
      //     listData[i] = updatedList[i];
      //   }
      // }
      //
      // futureApiLog(
      //     '[FutureQuotaList] MSXAPI 收藏事件处理完成 [${tabBean.name ?? tabBean.id}] - 变化的symbols: [${changedSymbols.join(', ')}]');
      // if (collectChanges.isNotEmpty) {
      //   futureApiLog(
      //       '[FutureQuotaList] MSXAPI 收藏状态变化 [${tabBean.name ?? tabBean.id}]: ${collectChanges.join(', ')}');
      // }
      //
      // // 仅更新变化的条目 - 使用基于symbol的ID
      // if (changedSymbols.isNotEmpty) {
      //   for (final symbol in changedSymbols) {
      //     update([getQuotaItemUpdateId(symbol)]);
      //   }
      //   futureApiLog(
      //       '[FutureQuotaList] MSXAPI 收藏UI更新完成 [${tabBean.name ?? tabBean.id}] - 更新了${changedSymbols.length}个条目');
      // }
      triggerQuotaListUpdate(reason: 'collectEvent');
    } catch (e, s) {
      futureError('[FutureQuotaList] MSXAPI 收藏事件处理失败 [${tabBean.name ?? tabBean.id}]', error: e, stackTrace: s);
      // 失败时才全量更新
      triggerQuotaListUpdate(reason: 'collectEvent failed');
    }
  }
}
