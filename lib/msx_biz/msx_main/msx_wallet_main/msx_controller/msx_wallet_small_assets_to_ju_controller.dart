import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_to_ju_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_ju_repository.dart';

class MSXWalletSmallAssetsToJuController extends GetxController {
  MSXSmallAssetToJuListModel? smallAssetToJuListModel;

  /// 选中的资产列表
  List<MSXSmallAssetToJuItemModel> selectedAssets = [];

  /// 最多限制数量
  int maxLimit = 0;

  int requestStatusNum = 0;
  final int requestStatusMax = 30;
  bool canTimer = true;
  int countdown = 10;

  Future<void> updateAssetList({bool showLoading = false}) {
    if (showLoading) {
      MSXLoading.show();
    }
    return MSXWalletSmallAssetsJuRepository.smallAssetsToJuLit().then((value) {
      if (value != null) {
        smallAssetToJuListModel = value;
        final balances = smallAssetToJuListModel!.balances ?? [];
        if (smallAssetToJuListModel!.maxSwapLimit > balances.length) {
          maxLimit = balances.length;
        } else {
          maxLimit = smallAssetToJuListModel!.maxSwapLimit;
        }

        if (selectedAssets.isNotEmpty) {
          final cpy = List.of(selectedAssets);
          selectedAssets.clear();
          for (var item in cpy) {
            if (balances.any((element) => element.currencyId == item.currencyId)) {
              selectedAssets.add(item);
            }
          }
        }
        countdown = 10;
        update();
      }
    }).catchError((err) {
      XCMToast.error(err.toString());
    }).whenComplete(() {
      MSXLoading.dismiss();
    });
  }

  /// 单选
  void toSingleSeleted(MSXSmallAssetToJuItemModel item) {
    if (selectedAssets.contains(item)) {
      selectedAssets.remove(item);
    } else {
      selectedAssets.add(item);
    }
    update();
  }

  /// delFee 扣除手续费
  String selectedAssetsAmount({bool delFee = true}) {
    double all = 0;
    double feeRateNum = smallAssetToJuListModel?.feeRate.decimal.toDouble() ?? 0.0;
    for (var value in selectedAssets) {
      String juAmount = value.convertJUAmount;
      all += juAmount.decimal.toDouble() ?? 0.0;
    }
    if (delFee) {
      all *= (1 - feeRateNum);
    }
    return all.toDecimalString(scale: 8) ?? '';
  }

  /// 计算手续费
  String calculateFee() {
    double all = 0;
    double fee = 0;
    double feeRateStr = smallAssetToJuListModel?.feeRate.decimal.toDouble() ?? 0.0;
    for (var value in selectedAssets) {
      String juAmount = value.convertJUAmount;
      all += juAmount.decimal.toDouble() ?? 0.0;
    }
    fee = all * feeRateStr;
    return fee.toDecimalString(scale: 8) ?? '';
  }

  // 兑换逻辑
  Future handleExchange(BuildContext context) async {
    try {
      if (selectedAssets.isNotEmpty) {
        MSXLoading.show();
        String id = await MSXWalletSmallAssetsJuRepository.smallAssetsToJu(
            selectedAssets.map((e) => e.currencyId).toList());
        requestStatusNum = 0;
        smallAssetsToJuStatus(context, id);
      }
    } catch (err) {
      XCMToast.error(err.toString());
    }
  }

  /// 轮询查询状态
  void smallAssetsToJuStatus(BuildContext context, String id) async {
    requestStatusNum++;
    MSXWalletSmallAssetsJuRepository.smallAssetsToJuStatus(id).then((isSucc) async {
      if (isSucc == true) {
        XCMToast.success(context.l10n().wallet_small_assets_to_ju_succ);
        selectedAssets.clear();
        updateAssetList();
      } else if (requestStatusNum >= requestStatusMax) {
        MSXLoading.dismiss();
        XCMToast.error(context.l10n().wallet_small_assets_to_ju_pending);
        return;
      } else {
        await Future.delayed(const Duration(seconds: 1));
        smallAssetsToJuStatus(context, id);
      }
    }).catchError((err) async {
      if (requestStatusNum >= requestStatusMax) {
        MSXLoading.dismiss();
        XCMToast.error(context.l10n().wallet_small_assets_to_ju_pending);
        return;
      } else {
        await Future.delayed(const Duration(seconds: 1));
        smallAssetsToJuStatus(context, id);
      }
    });
  }
}
