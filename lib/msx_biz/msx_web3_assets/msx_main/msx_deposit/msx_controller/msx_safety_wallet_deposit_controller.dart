import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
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

/// 保险库充值页面控制器,对于交易所来说是提币，所以Controller中一些方法和参数都是Withdraw相关
class MSXSafetyWalletDepositController extends GetxController {
  // 输入控制器
  final TextEditingController amountController = TextEditingController();
  final FocusNode amountFocusNode = FocusNode();

  // 响应式变量
  final Rxn<MSXWalletUserBalanceModel> selectedCoin =
      Rxn<MSXWalletUserBalanceModel>();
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
  String get selectedCoinName => selectedCoin.value?.coinName ?? '';

  // 获取可用余额
  Decimal get availableBalance {
    if (selectedCoin.value == null) return Decimal.zero;
    return msxMoneyDecimal(selectedCoin.value!.coinAvailableAmount) ?? Decimal.zero;
  }

  @override
  void onInit() {
    super.onInit();
    _initListeners();
    requsetSoptWidthdrawData();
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
    });
  }

  /// 获取现货提现限制
  void _getWithdrawLimit() async {
    final list = MSXCurrencyConfigRepository().getAllCurrencyConfig();
    final tempSelectCoin = list?.firstOrNullWhere((element) =>
        element.currency?.toLowerCase() ==
        selectedCoin.value?.coinName?.toLowerCase());
    String currencyId = tempSelectCoin?.id?.toString() ?? '';

    try {
      final limit = await MSXWithdrawRepository().getWithdrawLimit(currencyId);
      spotWithdrawLimitModel = limit;
    } catch (e, s) {
    }
  }



  /// 设置最大金额
  void setMaxAmount() {
    if (selectedCoin.value != null) {
      final maxAmount = availableBalance;
      final precision = selectedCoin.value!.coinPrecision ?? 8;
      amountController.text = maxAmount.toString().toDecimalString(
          scale: precision, isNeedGroupSeparator: false, mode: MSXRoundingMode.floor) ?? '0';
    }
  }

  /// 选择币种余额
  void selectCoin(MSXWalletUserBalanceModel balance) {
    selectedCoin.value = balance;
    // 清空输入金额
    amountController.clear();
    inputAmount.value;
    _getWithdrawLimit();
  }

  /// 执行充值操作,对于交易所来说，就是提币操作
  Future<void> deposit(BuildContext context) async {
    try {
      isLoading.value = true;
      withdrawStart(context);
    } catch (e) {
      XCMToast.error('Deposit failed: ${e.toString()}');
    } finally {
      isLoading.value = false;
    }
  }

  void _getSpotCoinList() {
    spotCoinList = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
    spotCoinList = spotCoinList
        .filter((element) => element.type?.toLowerCase() != 'nft')
        .toList();
  }

  Future<void> requsetSoptWidthdrawData() async {
    try {
      isLoadingBalances.value = true;
      _safetyWalletInfo ??= await MSXSafetyWalletManger.instance.getSafetyWalletInfo();
      _getSpotCoinList();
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
        selectedCoin.value = coinList.first;
      }
    } catch (e, s) {
    } finally {
      isLoadingBalances.value = false;
    }
  }

  Future<MSXWalletUserBalanceModel?> getSingleCoinDeposit(
      String currencyId) async {
    if (coinList.isEmpty) {
      await requsetSoptWidthdrawData();
    }
    final coin =
        coinList.firstWhereOrNull((element) => element.coinId == currencyId);
    if (coin == null) {
      return null;
    }
    return coin;
  }

  Future<MSXWalletsChainInfoModel?> requestCoinChain(String selectCoinId, {bool forceRefresh = false}) async {
    try {
      final chainList = await MSXSafetyWalletManger.instance
          .getSafetyWalletCurrency(forceRefresh: forceRefresh);
      var data = chainList?.firstWhereOrNull((element) {
        return element.currencyId.toString() == selectCoinId &&
            element.canWithdraw();
      });
      MSXWalletsChainInfoModel? chainModel = MSXWalletsChainInfoModel(
        id: data?.id,
        currencyId: data?.currencyId,
        chainId: data?.chainId,
        currency: data?.currency,
        chain: data?.chain,
        depositMinAmount: data?.depositMinAmount,
        withdrawMinAmount: data?.withdrawMinAmount,
        withdrawPrecision: data?.withdrawPrecision,
        depositStatus: data?.depositStatus,
        withdrawStatus: data?.withdrawStatus,
        relationDepositStatus: data?.relationDepositStatus,
        relationWithdrawStatus: data?.relationWithdrawStatus,
        contract: data?.contract,
      );
      return chainModel;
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
    String currency = selectedCoin.value?.coinName?.toUpperCase() ?? '';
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
        feeCurrency: selectedCoin.value?.coinName ?? '',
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
          selectedCoin.value?.coinName ?? '',
          false,
          curCoinSelectedChain?.isNeedMemo?.toInt() == 1);
      MSXWithdrawDto dto = MSXWithdrawDto();
      dto.amount = "$amount ${selectedCoin.value?.coinName?.toUpperCase()}";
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
