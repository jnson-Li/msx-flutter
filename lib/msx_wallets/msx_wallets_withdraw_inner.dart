import 'dart:async';
import 'dart:math';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_reminder.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_fast_setting.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_order_confirm.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_temp_manage.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_comm_tip_text.dart';
import 'package:msx/msx_shared/msx_components/msx_tab_bar/msx_custom_tab_bar.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsWithdrawInner extends ConsumerStatefulWidget {
  final String coin;

  const MSXWalletsWithdrawInner({super.key, required this.coin});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WalletsWithdrawInner();
  }
}

class MSX_WalletsWithdrawInner extends ConsumerState<MSXWalletsWithdrawInner> {
  String _coin = '';

  /// 币种列表
  List<MSXCurrencyConfig> coinList = [];

  ///当前选择币种
  MSXCurrencyConfig? selectCoin;

  /// 当前币种的提现可用额（USDT 为资金账户，其他币种为 RWA 现货）。null 表示未加载或查询失败。
  String? fundAvailable;

  /// 可用额查询失败，显示 --。
  bool fundBalanceFailed = false;

  int _fundBalanceRequestId = 0;

  int _coinRequestId = 0;

  /// 白名单判定请求序，旧结果晚到时丢弃。
  int _whiteListRequestId = 0;

  ///提现输入框
  TextEditingController inputAmountC = TextEditingController();

  ///提现输入框
  TextEditingController inputAccountC = TextEditingController();

  ///提现金额输入错误信息
  String? inputAmountErrorText;

  /// 当前选择地址是否为白名单地址
  bool isWhiteList = false;

  MSXWalletsWithdrawLimitModel? limitModel;

  MSXWalletsWithdrawFee? minFee;
  MSXWalletsWithdrawFee? maxFee;

  ///选择账号类型
  MSXWalletsWithdrawAccountType selectAccountType =
      MSXWalletsWithdrawAccountType.email;

  ///账号错误提示
  String? accountErrorText;

  ///用户国家
  String? userAreaCode;

  String? userID;
  String? nickName;

  MSXWalletsAddressListItem? selectAddress;
  bool selectSaveAddress = false;

  bool containAddress = false;

  ///是否打开了快捷设置
  late bool openFastSetting;
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  String lastFaResuld = '';

  late StreamSubscription selectAddressEvent;
  // 临时隐藏手机号提现入口，恢复时改回 MSXWalletsWithdrawAccountType.values
  final List<MSXWalletsWithdrawAccountType> accountTypeList = [
    // MSXWalletsWithdrawAccountType.phone,
    MSXWalletsWithdrawAccountType.email,
    MSXWalletsWithdrawAccountType.userID,
  ];
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: PageViewLifecycleWrapper(
        onLifecycleEvent: (event) {
          if (event == LifecycleEvent.visible) {
            // _getCoinListAndBalance();
            _loadFundAvailable();
            _getOpenFastSetting();
            isWhiteListAddress(inputAccountC.text);
            _getWithdrawLimitMode();
          }
        },
        child: Column(
          children: [
            Expanded(
                child: Padding(
              padding: const EdgeInsets.only(left: 16, right: 16),
              child: SmartRefresher(
                enablePullUp: false,
                enablePullDown: true,
                controller: _refreshController,
                onRefresh: _onRefresh,
                child: SingleChildScrollView(
                  child: getInnerWithdraw(),
                ),
              ),
            )),
            _buildTradeBottom()
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // 快捷提现默认关闭，等服务端明确返回开启后再放行免 2FA。
    openFastSetting = false;
    // userAreaCode = MSXUserInfoManager().getUserInfo()?.userAreaCode ?? '';
    _coin = widget.coin;
    _getCoinListAndBalance();
    _getOpenFastSetting();
    selectAddressEvent = eventBus.on<MSXWalletsAddressListItem>().listen((event) {
      setState(() {
        selectAddress = event;
        selectAccountType =
            MSXWalletsWithdrawAccountTypeExtension.getType(event.accountType ?? 1);

        inputAccountC.text = event.address ?? '';
      });
      isWhiteListAddress(event.address ?? '');
      // 手机号类型已移除，不再从地址事件中恢复国家区号
      // if (event.accountType == 2) {
      //   userAreaCode = event.countryCode ?? '';
      // }
      checkValid(event.address ?? '');
      checkUserInfo(event.address ?? '');
    });
    getUserInfo();
  }

  _onRefresh() {
    _getCoinListAndBalance();
    _getOpenFastSetting();
  }

  void getUserInfo() {
    MSXUserInfoManager().getUserInfoFromApi().then((value) {
      setState(() {
        int? cid = value?.regCountryId;
        if (value?.kycAuthCountryId != null) {
          cid = value?.kycAuthCountryId;
        }
        MSXCountryCacheManager()
            .getCountryInfo(behavior: MSXUserBehavior.all)
            .then((countrys) {
          if (countrys != null) {
            userAreaCode = countrys.countryList
                    ?.firstOrNullWhere((element) => element.id == cid)
                    ?.code ??
                '';
          }
        });
      });
    });
  }

  @override
  void dispose() {
    selectAddressEvent.cancel();
    super.dispose();
  }

  /// 币种配置按 USDT/RWA 分流（USDT 普通配置，其他 RWA 配置），再加载可用额。
  /// 配置查询失败时 selectCoin 置空并记日志；旧请求晚到时丢弃。
  void _getCoinListAndBalance() async {
    final requestId = ++_coinRequestId;
    try {
      final coin = _coin;
      MSXCurrencyConfig? config;
      try {
        config = await MSXWalletRepository().getWithdrawCurrencyConfig(coin);
      } catch (e) {
        logger.e('withdraw inner load currency config failed, '
            'coin: $coin, error: ${e.runtimeType}');
      }
      if (!mounted || requestId != _coinRequestId) {
        return;
      }

      coinList = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
      setState(() {
        selectCoin = config;
      });
      await _loadFundAvailable();
      _refreshController.refreshCompleted();
    } catch (e) {
      _refreshController.refreshFailed();
      logger.i(e.toString());
    }
  }

  /// 内部转账可用额与链上提现一致：USDT 取资金账户，其他币种取 RWA 现货。旧请求晚到时丢弃；
  /// 失败时置空可用额，展示 -- 并由余额校验拦截提交，不用 0 或旧值代替。
  Future<void> _loadFundAvailable() async {
    final requestId = ++_fundBalanceRequestId;
    final coin = _coin;
    String? available;
    try {
      available = await MSXWalletRepository().getWithdrawAvailableOf(coin);
    } catch (e) {
      logger.e('withdraw inner load fund balance failed, '
          'coin: $coin, error: ${e.runtimeType}');
    }
    if (!mounted || requestId != _fundBalanceRequestId) {
      return;
    }
    setState(() {
      fundAvailable = available;
      fundBalanceFailed = available == null;
    });
    if (inputAmountC.text.isNotEmpty) {
      updateInputeAmountError(inputAmountC.text);
    }
  }

  ///打开快捷提币设置；失败或非明确开启时保持关闭。
  void _getOpenFastSetting() async {
    try {
      final open = await MSXWithdrawRepository().fastWithdrawStatus();
      if (!mounted) {
        return;
      }
      setState(() {
        openFastSetting = msxIsFastWithdrawOpen(open);
      });
    } catch (e) {
      logger.e(e.toString());
      if (!mounted) {
        return;
      }
      setState(() {
        openFastSetting = false;
      });
    }
  }

  void _getWithdrawLimitMode() async {
    try {
      // 额度按币种 id 查询，id 同样按 USDT/RWA 分流取自对应配置。
      final config =
          await MSXWalletRepository().getWithdrawCurrencyConfig(_coin);
      String currencyId = config?.id?.toString() ?? '';
      final limit = await MSXWithdrawRepository().getWithdrawLimit(currencyId);
      if (!mounted) {
        return;
      }
      setState(() {
        limitModel = limit;
      });
    } catch (e) {
      logger.e(e.toString());
    }
  }

  ///计算费率 {'a': 提现数量, 'f': 提现费率}
  Map<String, String> calculatorFee() {
    return {'f': '0', 'a': inputAmountC.text.reverseFormatNormalString() ?? ''};
  }

  Widget getInnerWithdraw() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 12,
        ),
        // _buildAccountTypeSelect(),
        _buildNewAccountTypeSelect(),
        // _getAddreeInput(),
        const SizedBox(
          height: 12,
        ),
        _getAccountInput(),
        saveWhiteAddress(),
        const SizedBox(
          height: 12,
        ),
        _buildInputAmount(),
        const SizedBox(
          height: 4,
        ),
        _buildBalance(),
        const SizedBox(
          height: 24,
        ),
        _withDrawInnerTipsWidget(),
      ],
    );
  }

  Widget _withDrawInnerTipsWidget() {
    return MSXReminder(
      width: double.infinity,
      itemIcon: MSXReminderItemIcon.none,
      message: context.l10n().withdraw_inner_tips,
    );
  }

  Widget saveWhiteAddress() {
    if (userID == null) {
      return const SizedBox();
    }

    String originalString = '';
    String searchString = '';

    if (containAddress) {
      return const SizedBox();
    } else {
      if (openFastSetting) {
        originalString = context.l10n().wallet_save_white_address;
        searchString = '';
      } else {
        originalString = context.l10n().wallet_save_white_open_fast;
        searchString = context.l10n().wallet_quick_withdrawals;
      }
    }

    int index = originalString.indexOf(searchString);

    String beforeSubstring = '';

    List<TextSpan> spans = [];

    if (index != -1) {
      beforeSubstring = originalString.substring(0, index);
    }
    if (beforeSubstring.isNotEmpty) {
      spans.add(TextSpan(
        text: beforeSubstring,
        style: context.h5(),
      ));
    } else {
      spans.add(TextSpan(
        text: originalString,
        style: context.h5(),
      ));
    }
    spans.add(TextSpan(
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            showBasicDialog(
                context: context,
                title: context.l10n().wallet_quick_withdrawals,
                content: context.l10n().wallet_quick_withdrawals_remind,
                positiveText: context.l10n().ok);
          },
        text: searchString,
        style: context.h5().copyWith(
              decoration: TextDecoration.underline,
              decorationColor: context.cvColors().textDisable,
              decorationThickness: 1.0,
            )));

    return InkWell(
      onTap: () {
        setState(() {
          selectSaveAddress = !selectSaveAddress;
        });
      },
      child: Row(
        children: [
          SvgPicture.asset(
            selectSaveAddress
                ? MsximageAsset.assetSvgMsxWalletsSaveAddressCheck
                : MsximageAsset.assetSvgMsxWalletsSaveAddressUncheck,
            width: 12,
            height: 12,
          ),
          const SizedBox(
            width: 5,
          ),
          Expanded(
            child: RichText(
              text: TextSpan(
                children: spans,
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTradeBottom() {
    String amount = inputAmountC.text.isEmpty ? '--' : inputAmountC.text;

    String currency = selectCoin?.currency?.toString().toUpperCase() ?? '';

    //到账 -  amount / currency
    String amountShow = amount + currency;
    String feeShow =  '0 ${widget.coin.toUpperCase()}';
    return _buildNewBottomPart(feeShow, amountShow);
  }
  _buildNewBottomPart(String fee,String amount){
    return Container(
        width: double.maxFinite,
        padding: const EdgeInsets.only(left: 20, right: 20, top: 12,bottom: 12),
        // 底部操作区：顶部 0.5 分割线替代阴影
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            border: Border(
              top: BorderSide(
                color: context.cvColors().borderSubtle,
                width: 0.5,
              ),
            ),
        ),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildNetFeePart(fee),
              const SizedBox(height: 8),
              _buildArriveAmountPart(amount),
              const SizedBox(height: 20),
              _buildBtn(),
              const SizedBox(height: 16),
            ])
    );
  }
  _buildNetFeePart(String fee){
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: () {
            showBasicDialog(
                context: context,
                title: context.l10n().jc_reminder,
                content: context
                    .l10n()
                    .wallet_recharge_address_innner_tips,
                positiveText: context.l10n().confirm);
          },
          child: Container(
            decoration: BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 2,
                  dottedSpace: 3,
                  bottom: BorderSide(
                    color: context.cvColors().textDisable,
                  ),
                )),
            child: Text(
              context.l10n().wallet_withdraw_fee_amount_only,
              style: context.cvColors().textSecond.s14W400.copyWith(height: 1.3),
            ),
          ),
        ),
        Text(
          fee,
          style: context.cvColors().textFirst.s14W500.copyWith(height: 1.3),
        )
      ],
    );
  }
  _buildArriveAmountPart(String amount){
    return  Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n().arrive_amount,
            style: context.cvColors().textSecond.s14W400.copyWith(height: 1.3),
          ),
          Text(
            amount,
            style: context.cvColors().textFirst.s18W600.copyWith(height: 1.3),
          )
        ]
    );
  }
  _buildBtn(){
    final can = canWithdraw();
    return  MSXCommonButton(
      context.l10n().wallet_withdrawal,
      enable: can,
      enableBackgroundColor: context.cvColors().btnPrimary,
      enableTextColor: context.cvColors().btnTextPrimary,
      borderRadius: 9999,
      onTap: () async {
        MSXLoading.show();
        await checkUserInfo(inputAccountC.text);
        MSXLoading.dismiss();
        if (canWithdraw()) {
          EasyThrottle.throttle(
              "_withdrawInner", const Duration(seconds: 1), () {
            MSXLoading.show();
            MSXWithdrawRepository().riskLimit(1).then((value) {
              MSXLoading.dismiss();
              if (value == null || value.safeBusinessType == null) {
                showWithdrawOrder();
                return;
              }
              alertLimti(value);
            });
          });
        }
      }
    );
  }
  alertLimti(MSXRiskLimitModel? limit) {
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

  showWithdrawOrder() async {
    FocusManager.instance.primaryFocus?.unfocus();
    String arrive = inputAmountC.text.reverseFormatNormalString() ?? '';
    String fee = '0';
    String amount = inputAmountC.text;
    String address = inputAccountC.text;
    // 手机号类型已移除，地址不再拼接国家区号
    // String address = selectAccountType == MSXWalletsWithdrawAccountType.phone
    //     ? ("+${userAreaCode!} ${inputAccountC.text}")
    //     : inputAccountC.text;
    String currency = selectCoin?.currency?.toUpperCase() ?? '';

    String convertDataUnit = MSXConvertRepository().getLegalTenderUnit();
    String convertAmunt =
        MSXWalletRepository().calculatePricingCurrency(currency, arrive) ?? '';

    MSXWalletsWithdrawConfirmOrderItem item = MSXWalletsWithdrawConfirmOrderItem(
        arriveAmount: arrive,
        withdrawAmount: amount,
        feeAmount: fee,
        address: address,
        currency: currency,
        chain: null,
        chainId: null,
        arriveCovertAmount: convertDataUnit + convertAmunt,
        userID: userID,
        nickName: nickName,
        memo: null,
        feeCurrency: currency,
        isNeedMemo: null);

    popConfirmOrder(item);
  }

  popConfirmOrder(MSXWalletsWithdrawConfirmOrderItem item) {
    showJCSafeModalBottomSheet(
        context,
        // ignore: use_build_context_synchronously
        context.l10n().wallet_withdraw_confirm_title,
        Column(
          children: [
            MSXWalletsWithdrawOrderConfirm(
              item: item,
              sureBack: () {
                context.pop();
                withdrawOrder(item);
              },
            ),
          ],
        ),
        null);
  }

  withdrawOrder(MSXWalletsWithdrawConfirmOrderItem item) {
    //adjust 提现
    MSXAdjustManager().setAdjustEvent(MSXAdjustCode().withdrawal, MSXAdEventType.Other);
    if (isWhiteList && openFastSetting == true) {
      twoFAResultReturned(null, MSXWalletsConst.withdrawCode, "");
    } else {
      String amount = inputAmountC.text.reverseFormatNormalString() ?? '';
      String address = inputAccountC.text;
      String currencyId = selectCoin?.id?.toString() ?? '';
      String? countryCode;
      // 手机号类型已移除，不再传国家区号
      // if (selectAccountType == MSXWalletsWithdrawAccountType.phone) {
      //   countryCode = userAreaCode;
      // }
      int flag = 0;
      if (selectSaveAddress) {
        flag = 1;
      }
      MSXWalletsWithdrawTempManage().setInnerData(
          address,
          amount,
          currencyId,
          countryCode,
          flag,
          selectAccountType.httpValue(),
          widget.coin.toUpperCase(),
          isWhiteList);
      MSXWithdrawDto dto = MSXWithdrawDto(
          amount: "$amount ${selectCoin?.currency?.toUpperCase()}",
          address: address,
          countryCode: countryCode);
      getFaCheckItem(
              faBizType: MSXFaBizType.withdraw.value,
              faCheckId: null,
              userName: null)
          .then((value) {
        MSXSecurityAuthenticationRouters().flutterPushToAuth(context,
            faBizType: MSXFaBizType.withdraw,
            model: value,
            puzzleValidateString: "",
            ifCloseLastPage: true,
            withdrawData: dto);
      });
    }
  }

  ///判断是否可以提现
  bool canWithdraw() {
    bool can = true;
    if (inputAmountC.text.isEmpty || inputAmountErrorText != null) {
      can = false;
    }
    if (inputAccountC.text.isEmpty) {
      can = false;
    } else {
      if (MSXNewFundingWithdraw.isInsufficient(
              available: fundAvailable,
              amount: inputAmountC.text.reverseFormatNormalString()) ||
          MSXNewFundingBalanceDisplay.isZero(fundAvailable)) {
        can = false;
      }
      // 手机号类型已移除，仅校验账号错误提示
      // if (selectAccountType == MSXWalletsWithdrawAccountType.phone) {
      //   if (userAreaCode == null || accountErrorText != null) {
      //     can = false;
      //   }
      // } else {
      if (accountErrorText != null) {
        can = false;
      }
      // }
    }
    return can;
  }

  Widget _getAccountInput() {
    Widget? accountTitleWidget() {
      return Text(
        selectAccountType.name(context),
        style: context
            .font14()
            .copyWith(color: context.cvColors().textFirst),
      );
    }

    return MSXWalletsWithdrawInput(
      title: '',
      titleWidget: accountTitleWidget(),
      content: null,
      placeHold: selectAccountType.placeHold(context),
      textController: inputAccountC,
      // 手机号类型已移除，输入框不再按手机号限制键盘和格式
      // inputType: selectAccountType == MSXWalletsWithdrawAccountType.phone
      //     ? TextInputType.phone
      //     : null,
      error: accountErrorText,
      // formatList: selectAccountType == MSXWalletsWithdrawAccountType.phone ? [
      //   MSXNumberTextInputFormatter(decimalDigits: 0),
      // ] : null,
      rightActionWidget: Row(
        children: [
          selectAddress == null
              ? const SizedBox()
              : InkWell(
                  onTap: () {
                    setState(() {
                      userID = null;
                      nickName = null;
                      // userAreaCode = null;
                      accountErrorText = null;
                      selectAddress = null;
                      inputAccountC.text = '';
                    });
                  },
                  child: Image(
                    image: AssetImage(
                        context.asset(MsximageAsset.assetPngMsxIconsClosePopup)),
                    width: 14,
                    height: 14,
                  ),
                ),
          selectAddress == null
              ? const SizedBox()
              : const SizedBox(
                  width: 16,
                ),
          InkWell(
            onTap: () {
              context.push(MSXWalletsRouters.withdrawAddressPage(
                  MSXWalletWithdrawType.inner,
                  null,
                  inputAccountC.text,
                  null,
                  null,
                  null));
            },
            child: context.walletSelectUserImg(),
          ),
        ],
      ),
      // 手机号类型已移除，不再展示国家区号选择入口
      // leftActionWidget: selectAccountType == MSXWalletsWithdrawAccountType.phone
      //     ? InkWell(
      //         onTap: () async {
      //           String? code =
      //               await context.push(MSXWalletsRouters.withdrawArea());
      //           setState(() {
      //             if (code != null) {
      //               userAreaCode = code;
      //             }
      //           });
      //         },
      //         child: Row(
      //           children: [
      //             Text(selectAddress?.countryCode != null
      //                 ? ("+ ${selectAddress!.countryCode}")
      //                 : ("+$userAreaCode")),
      //             const SizedBox(
      //               width: 5,
      //             ),
      //             SvgPicture.asset(
      //               context.asset(
      //                   MsximageAsset.assetSvgMsxIconsSpotFundsHistoryArrow),
      //               width: 8,
      //               height: 6,
      //             ),
      //             const SizedBox(
      //               width: 5,
      //             ),
      //             Container(
      //               width: 1,
      //               height: 13,
      //               color: context.cvColors().blackWhiteA20,
      //             ),
      //             const SizedBox(
      //               width: 8,
      //             )
      //           ],
      //         ),
      //       )
      //     : null,
      onChanged: (value) {
        EasyDebounce.debounce(
            "innerTextOnChange", const Duration(milliseconds: 500), () {
          checkValid(value);
        });
      },
      onSubmitted: (value) {
        FocusManager.instance.primaryFocus?.unfocus();
        EasyDebounce.debounce(
            "innerTextOnChange", const Duration(milliseconds: 500), () {
          checkValid(value);
          checkUserInfo(value);
        });
      },
      onEditingComplete: () {},
      edit: selectAddress == null,
      standardStyle: true,
    );
  }

  void checkValid(String name) {
    if (name.isEmpty) {
      setState(() {
        accountErrorText = selectAccountType.placeHold(context);
      });
      return;
    }
    if (!selectAccountType.regExp().hasMatch(name)) {
      setState(() {
        accountErrorText = selectAccountType.regularWarning(context);
      });
      return;
    }
    setState(() {
      accountErrorText = null;
    });
  }

  /// 检测用户ID
  Future<void> checkUserInfo(String name) async {
    // 手机号类型已移除，校验用户信息不再传国家区号
    String? countryCode;
    // String? countryCode =
    // selectAccountType == MSXWalletsWithdrawAccountType.phone
    //     ? userAreaCode
    //     : null;

    MSXUserInfoModel? userInfoModel =
    await MSXWithdrawRepository().checkUserInfo(countryCode, name, (e) {
      handleAccountError(e);
      return true;
    });

    userID = userInfoModel?.userId.toString();
    nickName = userInfoModel?.nickName.toString();
    accountErrorText = null;
    isWhiteListAddress(name);
  }

  void handleAccountError(MSXJCBizError e) async {
    List<String> ma = e.ma.map((e) => e.toString()).toList();
    var value = MSXLocalizationUtils.getString(context,e.mc);
    setState(() {
      accountErrorText = value;
    });
  }

  void isWhiteListAddress(String address) async {
    if (selectCoin == null) {
      return;
    }
    final requestId = ++_whiteListRequestId;
    // 新请求开始时先按非白名单处理，避免旧白名单结果继续免 2FA。
    isWhiteList = false;
    containAddress = false;

    String currency = selectCoin?.currency ?? '';

    final addressList = await MSXWithdrawRepository().getWithdrawAddressList(
        null, currency, address, 1, 100, MSXWalletsWithdrawType.innnrt);
    if (!mounted || requestId != _whiteListRequestId) {
      return;
    }

    final addressItems = addressList.items ?? [];
    bool white = false;
    bool contain = false;
    for (var item in addressItems) {
      if ((item.address ?? '').toLowerCase() == address.toLowerCase()) {
        int itemIsWhite = item.isWhiteList ?? 0;
        contain = true;
        white = itemIsWhite != 0;
        break;
      }
    }
    setState(() {
      isWhiteList = white;
      containAddress = contain;
    });
  }

  Widget _buildNewAccountTypeSelect() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().wallet_withdraw_account_type,
          style: context.font14().copyWith(color: context.cvColors().textFirst),
        ),
        const SizedBox(height: 12),
        // 账号类型标签栏：14 Medium，选中 textFirst + 16×3 底部线条，Tab 间距 16；
        // 项目使用 Material 2，TabBar 自带分割线不绘制，这里在底层垫一条 0.5 通栏分割线，
        // 选中线条绘制在其上方
        SizedBox(
          width: double.infinity,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  height: 0.5,
                  color: context.cvColors().borderSubtle,
                ),
              ),
              _buildAccountTypeTabBar(),
            ],
          ),
        ),
      ]
    );

  }

  Widget _buildAccountTypeTabBar() {
    return MSXCustomTabBar(
          defaultSelectedIndex: accountTypeList.indexOf(selectAccountType),
          titleList:accountTypeList.map((e) => e.name(context)).toList(),
          height: 40,
          indicatorStyle: MSXCustomTabBarIndicatorStyle.indicatorBottomLine,
          indicatorSize: const Size(16, 3),
          indicatorColor: context.cvColors().textFirst,
          tabPadding: const EdgeInsets.only(right: 16),
          itemTitlePadding: EdgeInsets.zero,
          labelStyle: context.cvColors().textFirst.s14W500,
          unselectedLabelStyle: context.cvColors().textThird.s14W500,
          tabValueChanged: (index ){
            logger.i("选择Item = $index");
            // 地址簿选中地址后 Tab 会被同步到对应类型，此时不能清空已选地址
            if (accountTypeList[index] == selectAccountType) return;
            setState(() {
              selectAddress = null;
              accountErrorText = null;
              inputAccountC.text = '';
              userID = null;
              nickName = null;
              selectAccountType = accountTypeList[index];
            });
          },
        );
  }

  Widget _buildInputAmount() {
    int maxPrecision = selectCoin?.maxPrecision ?? 1;
    double min = 1.0 / pow(10, maxPrecision);
    String minPlacehold = context.l10n().min_amount +
        (min.toDecimalString(scale: maxPrecision) ?? '');

    return MSXWalletsWithdrawInput(
      title: '',
      titleWidget: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n().wallet_total_amount,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textFirst),
          ),
          MSXCommTipText(
            text: context.l10n().wallets_withdrawal_limit,
            onTap: () {
              String remain =
                  limitModel?.remainAmount?.toString().toDecimalString() ?? "";
              String total =
                  limitModel?.totalAmount?.toString().toDecimalString() ?? "";
              if (remain.isEmpty || total.isEmpty) {
                return;
              }
              String content =
                  "${context.l10n().wallets_24_total_withdraw_limit}: $total USDT";
              content = "$content\n\n";
              content =
                  "$content${context.l10n().wallets_24_remain_withdraw_limit}: $remain USDT";
              showBasicDialog(
                  context: context,
                  title: context.l10n().wallets_withdrawal_limit,
                  content: content,
                  positiveText: context.l10n().i_know);
            }
          )
        ],
      ),
      content: null,
      placeHold: minPlacehold,
      error: inputAmountErrorText,
      rightActionWidget: Row(
        children: [
          Text(
            _coin.toUpperCase(),
            style: context.cvColors().textFirst.s14W400.copyWith(height: 1.3),
          ),
          Container(
            width: 1,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: context.cvColors().borderDefault,
          ),
          InkWell(
            onTap: () {
              final amount = fundAvailable;
              if (amount == null) {
                return;
              }

              inputAmountC.text = amount.toDecimalString(
                      scale: selectCoin?.maxPrecision ?? 16,
                      mode: MSXRoundingMode.floor) ??
                  '';
              updateInputePresion();
              updateInputeAmountError(inputAmountC.text);
            },
            child: Text(
              context.l10n().all,
              style: context.cvColors().textBrand.s14W400.copyWith(height: 1.3),
            ),
          )
        ],
      ),
      standardStyle: true,
      inputType: const TextInputType.numberWithOptions(decimal: true),
      formatList: [
        MSXMaxValueTextInputFormatter(fundAvailable ?? '0.0'),
        MSXNumberTextInputFormatter(
            decimalSeparator: MSXAppInfoManager().decimalSeparator(),
            decimalDigits: selectCoin?.maxPrecision ?? 6,
            groupSeparator: MSXAppInfoManager().groupSeparator()),
      ],
      textController: inputAmountC,
      onChanged: (value) {
        updateInputeAmountError(value);
      },
    );
  }

  updateInputeAmountError(String value) {
    if (value.isEmpty) {
      setState(() {
        inputAmountErrorText = context.l10n().wallet_please_enter_amount;
      });
    } else {
      int maxPrecision = selectCoin?.maxPrecision ?? 1;
      double dValue = value.reverseFormat() ?? 0;
      if (MSXNewFundingWithdraw.isInsufficient(
          available: fundAvailable,
          amount: value.reverseFormatNormalString())) {
        setState(() {
          inputAmountErrorText = context.l10n().insufficient_balance;
        });
        return;
      }
      // int maxPrecision = selectCoin?.maxPrecision ?? 1;
      double min = 1.0 / pow(10, maxPrecision);

      if (dValue < min) {
        inputAmountErrorText = context
            .l10n()
            .wallet_cannot_less_minimum
            .format([min.toDecimalString(scale: maxPrecision) ?? '']);
      } else {
        inputAmountErrorText = null;
      }

      setState(() {});
    }
  }

  updateInputePresion() {
    String amount = (inputAmountC.text.reverseFormat() ?? 0).toString();
    if (inputAmountC.text.isNotEmpty) {
      String amountFix = amount.toDecimalString(
              scale: selectCoin?.maxPrecision ?? 16,
              mode: MSXRoundingMode.floor) ??
          '0';

      inputAmountC.text = amountFix;
    }
  }

  Widget _buildBalance() {
    final mini = selectCoin?.maxPrecision ?? 16;
    final amount = fundBalanceFailed
        ? MSXNewFundingBalanceDisplay.failedText
        : fundAvailable?.toDecimalString(
                scale: mini, mode: MSXRoundingMode.floor) ??
            '0';
    // 可用余额行：左侧标签，右侧余额 + 16 划转图标（textThird），两端对齐
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '${context.l10n().wallets_avaliable}:',
          style: context
              .font14()
              .copyWith(color: context.cvColors().textSecond),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  '$amount ${_coin.toUpperCase()}',
                  style: context
                      .font14()
                      .copyWith(color: context.cvColors().textFirst),
                ),
              ),
              // 只有 USDT 能从币币现货划入资金账户；RWA 代币不提供划转入口。
              if (MSXWithdrawBalanceSource.showTransferEntry(_coin)) ...[
                const SizedBox(width: 4),
                InkWell(
                  onTap: () {
                    pushToTransfer(
                        from: MSXFundingTransferRule.spotAccount,
                        to: MSXFundingTransferRule.fundAccount,
                        currency: _coin);
                  },
                  child: SvgPicture.asset(
                    ImagesPersonalCenterAsset.assetSvgSwap1,
                    width: 16,
                    height: 16,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textThird,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  void twoFAResultReturned(
      String? hostUUID, String twoFABizID, String faResultId) {
    if (twoFABizID != MSXWalletsConst.withdrawCode ||
        (faResultId == lastFaResuld && faResultId.isNotEmpty)) {
      return;
    }
    // 防重复请求
    lastFaResuld = faResultId;

    String amount = inputAmountC.text.reverseFormatNormalString() ?? '0';
    String address = inputAccountC.text;
    String currencyId = selectCoin?.id?.toString() ?? '';
    String? countryCode;
    // 手机号类型已移除，不再传国家区号
    // if (selectAccountType == MSXWalletsWithdrawAccountType.phone) {
    //   countryCode = userAreaCode;
    // }
    int flag = 0;
    if (selectSaveAddress) {
      flag = 1;
    }

    MSXLoading.show();
    MSXWithdrawRepository().withdrawInnerCurrency(
        address,
        amount,
        faResultId,
        currencyId,
        countryCode,
        flag.toString(),
        selectAccountType.httpValue(), (error) {
      MSXLoading.dismiss();
      if (error.mc == withdrawFreezeCode) {
        eventBus.fire(showFreezeError);
      } else {
        final maList = error.ma.map((it) => it.toString()).toList();
        var value = MSXLocalizationUtils.getString(context,error.mc,args: maList);
        XCMToast.error(value);
      }
      return true;
    }).then((value) {
      String router = MSXWalletsRouters.withdrawResult(
          true, amount, selectCoin?.currency ?? '', value['id'] ?? '');
      context.push(router);
      MSXLoading.dismiss();
    });
  }
}
