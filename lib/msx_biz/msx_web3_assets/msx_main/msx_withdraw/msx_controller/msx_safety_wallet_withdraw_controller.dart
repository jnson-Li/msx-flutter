import 'package:msx/msx_common/msx_exact_money.dart';

import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_saftey_wallet_manger.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_model/saftey_wallet_spot_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_order_confirm.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_temp_manage.dart';



import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/msx_safety_home_data.dart'; // Web3Client 需要

/// 保险库提现页面控制器,对于交易所来说是充值，所以Controller中一些方法和参数都是deposit相关
class MSXSafetyWalletWithdrawController extends GetxController {
  // 输入控制器
  final TextEditingController amountController = TextEditingController();
  var canWithdraw = false.obs;
  final FocusNode amountFocusNode = FocusNode();

  // 响应式变量
  final Rxn<MSXSafetyCoinListData> selectedCoin =
  Rxn<MSXSafetyCoinListData>();
  final RxString inputAmount = ''.obs;
  final RxString networkFee = ''.obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingBalances = false.obs;

  /// 现货币种列表
  List<MSXCurrencyConfig> spotCoinList = [];

  /// 用户可见的币种列表
  final RxList<MSXWalletUserBalanceModel> coinList =
      <MSXWalletUserBalanceModel>[].obs;

  /// 选中币种链信息
  MSXWalletsChainInfoModel? curCoinSelectedChain;

  /// 现货提现限制
  MSXWalletsWithdrawLimitModel? spotWithdrawLimitModel;

  /// 保险库钱包信息
  SafetyWalletInfo? _safetyWalletInfo;

  // 获取选中币种名称
  String get selectedCoinName => selectedCoin.value?.currency ?? '';

  // 获取可用余额
  Decimal get availableBalance {
    if (selectedCoin.value == null) return Decimal.zero;
    return msxMoneyDecimal(selectedCoin.value!.amount) ?? Decimal.zero;
  }

  @override
  void onInit() {
    super.onInit();
    _initListeners();
    _requsetSoptWidthdrawData();

  }

  @override
  void onClose() {
    amountController.dispose();
    amountFocusNode.dispose();
    super.onClose();
  }

  /// 初始化监听器
  void _initListeners() {
    amountController.addListener(() {
      final text = amountController.text;
      if (text.isEmpty) {
        inputAmount.value = '';
      } else {
        inputAmount.value = text;
      }
      canWithdraw.value = text.isNotEmpty &&
          (msxLocalizedMoneyDecimal(text) ?? Decimal.zero) > Decimal.zero;
    });
  }

  /// 获取现货提现限制
  void _getWithdrawLimit() async {
    final list = MSXCurrencyConfigRepository().getAllCurrencyConfig();
    final tempSelectCoin = list?.firstOrNullWhere((element) =>
    element.currency?.toLowerCase() ==
        selectedCoin.value?.chain?.toLowerCase());
    String currencyId = tempSelectCoin?.id?.toString() ?? '';

    try {
      final limit = await MSXWithdrawRepository().getWithdrawLimit(currencyId);
      spotWithdrawLimitModel = limit;
    } catch (e, s) {
    }
  }

  /// 计算接收金额
  String get amountReceived {
    final amount = inputAmount.value.toDecimalString() ?? '-';
    if (amount.isEmpty) {
      return '--';
    }
    return amount;
  }

  /// 设置最大金额
  void setMaxAmount() {
    if (selectedCoin.value != null) {
      final maxAmount = availableBalance;
      //final precision = selectedCoin.value!.decimal ?? 8;
      final precision = 8; // 固定8位，和测试沟通
      amountController.text = maxAmount.toString().toDecimalString(
          scale: precision, isNeedGroupSeparator: false, mode: MSXRoundingMode.floor) ?? '0';
    }
  }

  /// 选择币种余额
  void selectCoin(MSXSafetyCoinListData balance) {
    selectedCoin.value = balance;
    // 清空输入金额
    amountController.clear();
    inputAmount.value;
    _getWithdrawLimit();
  }

  void _getSpotCoinList() {
    spotCoinList = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
    spotCoinList = spotCoinList
        .filter((element) => element.type?.toLowerCase() != 'nft')
        .toList();
  }

  Future<void> _requsetSoptWidthdrawData() async {
    try {
      _safetyWalletInfo =
      await MSXSafetyWalletManger.instance.getSafetyWalletInfo();
      _getSpotCoinList();
      isLoadingBalances.value = true;
      final list = await MSXSpotUserBalanceRepositor().getSpotBalance();
      var tempBalanceList =
      list.whereType<MSXWalletUserBalanceModel>().toList();
      tempBalanceList = tempBalanceList.sortedWith((a, b) {
        final aCoinC = msxMoneyDecimal(a.coinAvailableConvertAmount) ?? Decimal.zero;
        final bCoinC = msxMoneyDecimal(b.coinAvailableConvertAmount) ?? Decimal.zero;
        return bCoinC.compareTo(aCoinC);
      }).toList();

      tempBalanceList = tempBalanceList.filter((element) {
        MSXCurrencyConfig? config = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: element.coinName ?? '');
        return config?.type?.toLowerCase() != "nft";
      }).toList();
      tempBalanceList = tempBalanceList.filter((element) {
        return (msxMoneyDecimal(element.coinAvailableAmount) ?? Decimal.zero) > Decimal.zero;
      }).toList();

      final safetyWalletCurrencyList = await MSXSafetyWalletManger.instance
          .getSafetyWalletCurrency(forceRefresh: false) ??
          [];

      final List<MSXWalletUserBalanceModel> zeroBalanceLList = [];
      for (var coin in spotCoinList) {
        List<dynamic> list = tempBalanceList
            .filter((element) => element.coinId == coin.id?.toString())
            .toList();
        if (list.isEmpty) {
          MSXWalletUserBalanceModel item = MSXWalletUserBalanceModel(
            coinName: coin.currency,
            coinLogo: coin.logo,
            coinFullName: coin.fullName,
            coinId: coin.id?.toString(),
            coinPrecision: coin.maxPrecision,
            coinAvailableAmount: '0',
            coinTotal: '0',
            coinConvert: '0',
            coinConvertAmount: '0',
            frozenAmount: '0',
            freeze: '0',
          );
          zeroBalanceLList.add(item);
        }
      }
      tempBalanceList.addAll(zeroBalanceLList);

      // 仅保留保险库钱包支持的币种
      final supportedCurrencyIdSet = safetyWalletCurrencyList
      // 仅保留支持充提的币种 且展示的币种
          .where(
              (e) => (e.depositWithdrawEnabled == 1) && (e.displayEnabled == 1))
          .map((e) => e.currencyId.toString())
          .toSet();
      tempBalanceList = tempBalanceList
          .where((element) =>
      element.coinId != null &&
          supportedCurrencyIdSet.contains(element.coinId))
          .toList();
      coinList.value = tempBalanceList;
      // 如果还没选中币种，默认选择第一个有余额的币种
      if (selectedCoin.value == null && coinList.isNotEmpty) {
        // 优先选择有余额的币种
        final withBalance = coinList.firstWhereOrNull(
                (b) => (double.tryParse(b.coinAvailableAmount ?? '0') ?? 0) > 0);
        //selectedCoin.value = withBalance ?? coinList.first;
      }
    } catch (e, s) {
    } finally {
      isLoadingBalances.value = false;
    }
  }

  Future<MSXWalletsChainInfoModel?> requestCoinChain(String selectCoinId) async {
    try {
      final chainList = await MSXWalletsReposity().getCoinChain(selectCoinId);
      var chain = chainList.firstWhereOrNull((element) {
        // 只支持JU链 && 提币状态开启
        return element.chain?.toLowerCase() == 'ju' && element.canWithdraw();
      });
      return chain;
    } catch (e, s) {
      return null;
    }
  }

  void selectCurCoinChain(MSXWalletsChainInfoModel value) {
    curCoinSelectedChain = value;
  }

  void withdrawStart(BuildContext context) {
    EasyThrottle.throttle("_withdrawOutter", const Duration(seconds: 1), () {
      MSXLoading.show();
      MSXWithdrawRepository().riskLimit(1).then((value) {
        MSXLoading.dismiss();
        if (value == null || value.safeBusinessType == null) {
          _showWithdrawOrder(context);
          return;
        }
        _alertLimti(context, value);
      });
    });
  }

  void _showWithdrawOrder(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    String arrive = inputAmount.value;
    String fee = '0';
    String amount = inputAmount.value;
    String address = _safetyWalletInfo?.address ?? '';
    String currency = selectedCoin.value?.chain?.toUpperCase() ?? '';
    String chain = curCoinSelectedChain?.chain ?? '';

    MSXWalletsWithdrawConfirmOrderItem item = MSXWalletsWithdrawConfirmOrderItem(
        arriveAmount: arrive,
        withdrawAmount: amount,
        feeAmount: fee,
        address: address,
        currency: currency,
        chain: chain,
        chainId: curCoinSelectedChain?.id?.toString(),
        arriveCovertAmount: '',
        userID: null,
        nickName: null,
        memo: null,
        feeCurrency: selectedCoin.value?.chain ?? '',
        isNeedMemo: curCoinSelectedChain?.isNeedMemo?.toInt() == 1);

    _withdrawOrder(context, item);
  }

  void _withdrawOrder(
      BuildContext context, MSXWalletsWithdrawConfirmOrderItem item) {
    //adjust 提现
    MSXAdjustManager().setAdjustEvent(MSXAdjustCode().withdrawal, MSXAdEventType.Other);

    String amount = msxLocalizedMoneyDecimal(inputAmount.value)?.toString() ?? '0';
    String address = item.address;
    String chainID = curCoinSelectedChain?.id.toString() ?? '';
    String type = '0';
    String? memo = item.memo;

    int flag = 0;
    getFaCheckItem(
        faBizType: MSXFaBizType.withdraw.value,
        faCheckId: null,
        userName: null)
        .then((value) {
      MSXWalletsWithdrawTempManage().setSafetyWalletData(
          amount,
          address,
          chainID,
          type,
          memo ?? '',
          flag,
          selectedCoin.value?.chain ?? '',
          false,
          curCoinSelectedChain?.isNeedMemo?.toInt() == 1);
      MSXWithdrawDto dto = MSXWithdrawDto();
      dto.amount = "$amount ${selectedCoin.value?.chain?.toUpperCase()}";
      dto.address = address;
      if (memo.isNotNullOrBlank) {
        dto.memo = memo;
      }
      MSXSecurityAuthenticationRouters().flutterPushToAuth(context,
          faBizType: MSXFaBizType.withdraw,
          model: value,
          puzzleValidateString: "",
          ifCloseLastPage: true,
          withdrawData: dto);
    });
  }

  void _alertLimti(BuildContext context, MSXRiskLimitModel? limit) {
    if (limit == null || limit.safeBusinessType == null) {
      return;
    }
    int safeBusinessType = limit.safeBusinessType?.toInt() ?? 0;
    String safeBusinessTypeString = '';

    switch (safeBusinessType) {
      case 1:
        safeBusinessTypeString = context.l10n().user_login_pwd;
        break;
      case 3:
        safeBusinessTypeString = context.l10n().wallet_withdraw_phone_number;
        break;
      case 4:
        safeBusinessTypeString = context.l10n().google_code;
        break;
      case 5:
        safeBusinessTypeString = context.l10n().wallet_withdraw_email;
        break;
      default:
    }
    String time = limit.unLockTime?.toString() ?? '';
    String timeString = time.toTimeString(formate: 'yyyy-MM-dd HH:mm');

    String unlockHour = limit.hour?.toString() ?? '';

    showBasicDialog(
        context: context,
        title: context.l10n().suspend_withdraw_coin,
        content: context
            .l10n()
            .suspend_withdraw_coin_desc
            .format([safeBusinessTypeString, unlockHour, timeString]),
        positiveText: context.l10n().confirm);
  }

}
