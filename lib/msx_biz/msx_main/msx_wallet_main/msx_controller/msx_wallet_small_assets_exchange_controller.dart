import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_repository.dart';

class MSXWalletSmallAssetsToJuController extends GetxController {
  MSXSmallAssetToJuListModel? smallAssetExchangeListModel;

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
    return MSXWalletSmallAssetsJuRepository.smallAssetsExchangeLit()
        .then((value) {
      if (value != null) {
        smallAssetExchangeListModel = value;
        final balances = smallAssetExchangeListModel!.balances ?? [];
        if (smallAssetExchangeListModel!.maxSwapLimit > balances.length) {
          maxLimit = balances.length;
        } else {
          maxLimit = smallAssetExchangeListModel!.maxSwapLimit;
        }

        if (selectedAssets.isNotEmpty) {
          final cpy = List.of(selectedAssets);
          selectedAssets.clear();
          for (var item in cpy) {
            if (balances
                .any((element) => element.currencyId == item.currencyId)) {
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

  /// 选中资产折合 JU 的合计，用 Decimal 避免浮点误差在截断后少 1
  Decimal _selectedExchangeTotal() => selectedAssets.fold(
      Decimal.zero, (sum, item) => sum + item.convertJUAmount.decimal);

  Decimal get _feeRate =>
      smallAssetExchangeListModel?.feeRate.decimal ?? Decimal.zero;

  /// delFee 扣除手续费
  String selectedAssetsAmount({bool delFee = true}) {
    var all = _selectedExchangeTotal();
    if (delFee) {
      all *= Decimal.one - _feeRate;
    }
    return all.toString().toDecimalString(scale: 8) ?? '';
  }

  /// 计算手续费
  String calculateFee() {
    final fee = _selectedExchangeTotal() * _feeRate;
    return fee.toString().toDecimalString(scale: 8) ?? '';
  }

  // 兑换逻辑
  Future handleExchange(BuildContext context) async {
    try {
      if (selectedAssets.isNotEmpty) {
        MSXLoading.show();
        String id = await MSXWalletSmallAssetsJuRepository.smallAssetsExchange(
            selectedAssets.map((e) => e.currencyId).toList());
        requestStatusNum = 0;
        smallAssetsExchangeStatus(context, id);
      }
    } catch (err) {
      XCMToast.error(err.toString());
    }
  }

  /// 轮询查询状态
  void smallAssetsExchangeStatus(BuildContext context, String id) async {
    requestStatusNum++;
    MSXWalletSmallAssetsJuRepository.smallAssetsExchangeStatus(id)
        .then((isSucc) async {
      if (isSucc == true) {
        XCMToast.success(context.l10n().wallet_small_assets_exchange_succ);
        selectedAssets.clear();
        updateAssetList();
      } else if (requestStatusNum >= requestStatusMax) {
        MSXLoading.dismiss();
        XCMToast.error(context.l10n().wallet_small_assets_exchange_pending);
        return;
      } else {
        await Future.delayed(const Duration(seconds: 1));
        smallAssetsExchangeStatus(context, id);
      }
    }).catchError((err) async {
      if (requestStatusNum >= requestStatusMax) {
        MSXLoading.dismiss();
        XCMToast.error(context.l10n().wallet_small_assets_exchange_pending);
        return;
      } else {
        await Future.delayed(const Duration(seconds: 1));
        smallAssetsExchangeStatus(context, id);
      }
    });
  }
}
