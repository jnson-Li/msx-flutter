import 'dart:async';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_small_assets_exchange_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXWalletSmallAssetsToJuController extends GetxController {
  MSXWalletSmallAssetsToJuController({
    Future<MSXSmallAssetToJuListModel?> Function()? fetchAssetList,
    Future<bool?> Function(String id)? fetchExchangeStatus,
    Future<String> Function(List<int> currencyIds)? submitExchange,
  })  : _fetchAssetList = fetchAssetList ??
            MSXWalletSmallAssetsJuRepository.smallAssetsExchangeLit,
        _fetchExchangeStatus = fetchExchangeStatus ??
            MSXWalletSmallAssetsJuRepository.smallAssetsExchangeStatus,
        _submitExchange = submitExchange ??
            MSXWalletSmallAssetsJuRepository.smallAssetsExchange;

  final Future<MSXSmallAssetToJuListModel?> Function() _fetchAssetList;
  final Future<bool?> Function(String id) _fetchExchangeStatus;
  final Future<String> Function(List<int> currencyIds) _submitExchange;

  MSXSmallAssetToJuListModel? smallAssetExchangeListModel;

  /// 选中的资产列表
  List<MSXSmallAssetToJuItemModel> selectedAssets = [];

  /// 最多限制数量
  int maxLimit = 0;

  int requestStatusNum = 0;
  final int requestStatusMax = 30;

  /// 页面倒计时刷新开关；与兑换状态轮询相互独立。
  bool canTimer = true;
  int countdown = 10;

  /// 兑换状态轮询代次。每次启动或停止时递增，过期回调直接丢弃。
  int _statusPollGeneration = 0;
  Timer? _statusPollTimer;

  /// 测试用：当前轮询代次。
  @visibleForTesting
  int get statusPollGeneration => _statusPollGeneration;

  /// 测试用：是否仍有待执行的状态轮询 Timer。
  @visibleForTesting
  bool get isStatusPolling => _statusPollTimer?.isActive ?? false;

  Future<void> updateAssetList({bool showLoading = false}) {
    if (showLoading) {
      MSXLoading.show();
    }
    return _fetchAssetList().then((value) {
      if (isClosed) {
        return;
      }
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
      if (!isClosed) {
        XCMToast.error(err.toString());
      }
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
        String id = await _submitExchange(
            selectedAssets.map((e) => e.currencyId).toList());
        if (isClosed) {
          MSXLoading.dismiss();
          return;
        }
        requestStatusNum = 0;
        smallAssetsExchangeStatus(context, id);
      }
    } catch (err) {
      if (!isClosed) {
        XCMToast.error(err.toString());
      }
      MSXLoading.dismiss();
    }
  }

  /// 停止兑换状态轮询，使已发出的延迟回调失效。
  void stopStatusPolling() {
    _statusPollGeneration++;
    _statusPollTimer?.cancel();
    _statusPollTimer = null;
  }

  /// 轮询查询状态；页面销毁或主动停止后不再 Toast / Loading。
  void smallAssetsExchangeStatus(BuildContext context, String id) {
    stopStatusPolling();
    final generation = _statusPollGeneration;
    // 异步轮询前先取文案，避免跨 await 使用 BuildContext。
    final successText = context.l10n().wallet_small_assets_exchange_succ;
    final pendingText = context.l10n().wallet_small_assets_exchange_pending;
    _pollExchangeStatus(
      id: id,
      generation: generation,
      successText: successText,
      pendingText: pendingText,
    );
  }

  Future<void> _pollExchangeStatus({
    required String id,
    required int generation,
    required String successText,
    required String pendingText,
  }) async {
    if (!_canContinueStatusPoll(generation)) {
      return;
    }
    requestStatusNum++;
    try {
      final isSucc = await _fetchExchangeStatus(id);
      if (!_canContinueStatusPoll(generation)) {
        return;
      }
      if (isSucc == true) {
        MSXLoading.dismiss();
        XCMToast.success(successText);
        selectedAssets.clear();
        updateAssetList();
        return;
      }
      if (requestStatusNum >= requestStatusMax) {
        MSXLoading.dismiss();
        XCMToast.error(pendingText);
        return;
      }
      _scheduleNextStatusPoll(
        id: id,
        generation: generation,
        successText: successText,
        pendingText: pendingText,
      );
    } catch (_) {
      if (!_canContinueStatusPoll(generation)) {
        return;
      }
      if (requestStatusNum >= requestStatusMax) {
        MSXLoading.dismiss();
        XCMToast.error(pendingText);
        return;
      }
      _scheduleNextStatusPoll(
        id: id,
        generation: generation,
        successText: successText,
        pendingText: pendingText,
      );
    }
  }

  void _scheduleNextStatusPoll({
    required String id,
    required int generation,
    required String successText,
    required String pendingText,
  }) {
    if (!_canContinueStatusPoll(generation)) {
      return;
    }
    _statusPollTimer?.cancel();
    _statusPollTimer = Timer(const Duration(seconds: 1), () {
      _pollExchangeStatus(
        id: id,
        generation: generation,
        successText: successText,
        pendingText: pendingText,
      );
    });
  }

  bool _canContinueStatusPoll(int generation) {
    return !isClosed && generation == _statusPollGeneration;
  }

  @override
  void onClose() {
    stopStatusPolling();
    canTimer = false;
    super.onClose();
  }
}
