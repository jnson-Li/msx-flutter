import 'dart:async';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_apis/msx_common/msx_common_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_user_balance_repository.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_comm_tip_text.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_common_tip_widget.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_recharge_model.dart';
import 'package:msx/msx_wallets/msx_models/msx_wallets_withdraw_model.dart';
import 'package:msx/msx_wallets/msx_wallets_const.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_order_confirm.dart';
import 'package:msx/msx_wallets/msx_wallets_withdraw_temp_manage.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_currency_chain_list.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_recharge_title.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_tag.dart';
import 'package:msx/msx_wallets/msx_widget/msx_wallets_withdraw_input.dart';
import 'package:msx/msx_widgets/msx_dash_underline_text.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletsWithdrawOutter extends ConsumerStatefulWidget {
  final String coin;
  final int type;

  const MSXWalletsWithdrawOutter(
      {super.key, required this.coin, required this.type});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WalletsWithdrawOutter();
  }
}

class MSX_WalletsWithdrawOutter extends ConsumerState<MSXWalletsWithdrawOutter> {
  int selectIndex = 0;
  String _coin = '';

  /// 币种列表
  List<MSXCurrencyConfig> coinList = [];

  ///当前币种链的集合
  List<MSXWalletsChainInfoModel> chainList = [];

  ///当前选择的链
  MSXWalletsChainInfoModel? selectChain;

  /// 地址选择的chainID
  int? selectChainID;

  ///当前选择币种
  MSXCurrencyConfig? selectCoin;

  /// 当前币种的提现可用额（USDT 为资金账户，其他币种为 RWA 现货）。null 表示未加载或查询失败。
  String? fundAvailable;

  /// 可用额查询失败，显示 --。
  bool fundBalanceFailed = false;

  int _fundBalanceRequestId = 0;

  int _coinRequestId = 0;

  ///提现输入框
  TextEditingController inputAmountC = TextEditingController();
  FocusNode amountF = FocusNode();

  ///地址输入框
  TextEditingController inputAddressC = TextEditingController();

  ///memo输入框
  TextEditingController inputMemoC = TextEditingController();

  /// 地址输入错误信息
  String? addressErrorText;

  ///提现金额输入错误信息
  String? inputAmountErrorText;

  ///是否为内部地址
  bool isInnerTransfer = false;

  /// 当前选择地址是否为白名单地址
  bool isWhiteList = false;

  ///提现地址memo
  String? memo;

  MSXWalletsWithdrawLimitModel? limitModel;

  MSXWalletsWithdrawFee? minFee;
  MSXWalletsWithdrawFee? maxFee;

  ///当前提现费率
  MSXWalletsWithdrawFee? currentFee;

  Map<String, String>? calFee;

  ///是否打开了快捷设置
  late bool openFastSetting;

  bool selectSaveAddress = false;

  MSXWalletsAddressListItem? selectAddress;

  List<String> coinTipsContracts = [];

  bool popXSCTips = false;

  bool containAddress = false;

  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  /// 提现费率数组
  List<MSXWalletsWithdrawFee> feeList = [];

  bool pageVisible = true;

  ///展现合约信息
  bool showFutureContract = false;

  String lastFaResuld = '';

  bool isWhiteLoading = true;

  late StreamSubscription selectAddressEvent;

  String? withdrawCloseReason;

  String? escortFee = "0";

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: PageViewLifecycleWrapper(
        onLifecycleEvent: (event) {
          if (event == LifecycleEvent.visible) {
            if (widget.type == 3) {
              MSXSpotUserBalanceRepositor()
                  .getIfShowFortyFiveDaysEscortFee()
                  .then((value) {
                escortFee = value.toString();
              });
            }
            _loadFundAvailable();
            _getOpenFastSetting();
            isWhiteListAddress(inputAddressC.text);
            _getWithdrawLimitMode();
          }
          pageVisible = (event == LifecycleEvent.visible ||
              event == LifecycleEvent.active ||
              event == LifecycleEvent.push);
        },
        child: Column(
          children: [
            Expanded(
                child: SmartRefresher(
              enablePullUp: false,
              enablePullDown: true,
              controller: _refreshController,
              onRefresh: _onRefresh,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: getOutterWithdraw(),
                    ),
                    //  bool canWithdraw = selectChain?.canWithdraw() ?? true;
                    if (selectChain?.canWithdraw() ?? true) getICOMemeTips(),
                    // if (selectChain?.canWithdraw() ?? true) futureInfoWidget(),
                  ],
                ),
              ),
            )),
            _buildTradeBottom()
          ],
        ),
      ),
    );
  }

  _onRefresh() {
    _getCoinListAndBalance();
    _getOpenFastSetting();
  }

  Widget futureInfoWidget() {
    String contract = selectChain?.contract ?? '';
    if (showFutureContract && contract.isNotEmpty) {
      return InkWell(
        onTap: () {
          showFutureInfoDialog();
        },
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
          child: Row(
            children: [
              Text(
                "*${context.l10n().futures_contract_info}",
                style:
                    context.h5().copyWith(color: context.cvColors().textSecond),
              ),
              const SizedBox(
                width: 6,
              ),
              Text(
                getSaveString(),
                style:
                    context.h5().copyWith(color: context.cvColors().textSecond),
              ),
              const SizedBox(
                width: 4,
              ),
              SvgPicture.asset(
                  height: 12,
                  width: 12,
                  context.asset(
                      MsximageAsset.assetSvgMsxWalletsWithdrawFreeTips))
            ],
          ),
        ),
      );
    } else {
      return const SizedBox();
    }
  }

  String getSaveString() {
    String text = selectChain?.contract ?? '';
    int length = text.length;
    if (length <= 8) {
      return "";
    }
    int start = 4;
    int end = length - 4;
    String prefix = text.substring(0, start); // 获取前三个字符
    String suffix = text.substring(end, length); // 获取后三个字符
    String stars = "*" * 3; // 生成中间的星号字符串
    String result = prefix + stars + suffix; // 拼接字符串
    return result;
  }

  void showFutureInfoDialog() {
    showJCSafeModalBottomSheet(
        context,
        context.l10n().futures_contract_info,
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: Column(
            children: [
              Text(
                context.l10n().recharge_contract_information_tips,
                style: context.h8(),
              ),
              const SizedBox(
                height: 16,
              ),
              Container(
                padding: const EdgeInsets.only(
                    left: 16, right: 16, top: 12, bottom: 12),
                color: context.cvColors().bgSecond,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        selectChain?.contract ?? '',
                        style: context
                            .h8()
                            .copyWith(color: context.cvColors().textFirst),
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(
                height: 20,
              ),
              InkWell(
                borderRadius: BorderRadius.circular(MSXUIConstants.radius999),
                onTap: () {
                  Clipboard.setData(
                      ClipboardData(text: selectChain?.contract ?? ''));
                  XCMToast.success(context.l10n().copy_success);
                  context.pop();
                },
                child: Container(
                  decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(MSXUIConstants.radius999),
                      color: context.cvColors().main),
                  height: 40,
                  child: Center(
                    child: Text(
                      context.l10n().jc_copy,
                      style: context.h2().copyWith(
                          color: context.cvColors().textBlack,
                          fontWeight: MSXFontWeightXT.medium2),
                    ),
                  ),
                ),
              ),
              const SizedBox(
                height: 8,
              ),
            ],
          ),
        ),
        null);
  }

  Widget getICOMemeTips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 20,
        ),
        Container(
          height: 1,
          color: context.cvColors().bgStrokeTertiaryLine,
        ),
        const SizedBox(
          height: 20,
        ),
        futureInfoWidget(),
        Padding(
          padding: const EdgeInsets.only(left: 16, right: 16),
          child: MSXCommonTipWidget(
              tipImageColor: context.cvColors().textFirst,
              tip: context.l10n().wallet_withdraw_tip,
              textStyle: context
                  .font12()
                  .copyWith(color: context.cvColors().textFirst)),
        )
      ],
    );
  }

  @override
  void initState() {
    super.initState();

    openFastSetting = true;
    _coin = widget.coin;

    _getCoinListAndBalance();
    _getOpenFastSetting();
    _getFutureInfo();

    selectAddressEvent =
        eventBus.on<MSXWalletsAddressListItem>().listen((event) {
      if (event.id == selectAddress?.id) {
        return;
      }
      selectAddress = event;
      inputAddressC.text = event.address ?? '';
      selectChainID = event.chainId;
      inputMemoC.text = event.memo ?? '';

      matchAddress(event.address ?? '');
      setState(() {});
    });
  }

  @override
  void dispose() {
    selectAddressEvent.cancel();
    super.dispose();
  }

  ///是否需要展示合约信息
  void _getFutureInfo() async {
    if (widget.coin.toUpperCase() == 'USDT') {
      showFutureContract = true;
    } else {
      List<String> coins = await MSXWalletsReposity().getCFuturesCoinList();
      String? coin = coins.firstWhereOrNull(
          (element) => element.toUpperCase() == widget.coin.toUpperCase());
      if (coin != null) {
        showFutureContract = true;
      } else {
        showFutureContract = false;
      }
      setState(() {});
    }
  }

  /// 提现可用额按币种分流：USDT 取资金账户，其他币种取 RWA 现货。旧请求晚到时丢弃；
  /// 失败时置空可用额，展示 -- 并由余额校验拦截提交，不用 0 或旧值代替。
  Future<void> _loadFundAvailable() async {
    final requestId = ++_fundBalanceRequestId;
    final coin = _coin;
    String? available;
    try {
      available = await MSXWalletRepository().getWithdrawAvailableOf(coin);
    } catch (e) {
      logger.e('withdraw outter load fund balance failed, '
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

  /// USDT 查普通币种配置，其他币种查 RWA 配置（assetType=1）。
  /// 查询失败只记日志并返回 null，后续链/手续费按空币种处理。
  Future<MSXCurrencyConfig?> _getCoinConfig(String coin) async {
    try {
      return await MSXWalletRepository().getWithdrawCurrencyConfig(coin);
    } catch (e) {
      logger.e('withdraw outter load currency config failed, '
          'coin: $coin, error: ${e.runtimeType}');
      return null;
    }
  }

  /// 先取币种配置拿到币种 id，再请求链列表和手续费；页内切币后旧请求结果丢弃。
  void _getCoinListAndBalance() async {
    final requestId = ++_coinRequestId;
    try {
      final config = await _getCoinConfig(_coin);
      if (!mounted || requestId != _coinRequestId) {
        return;
      }
      selectCoin = config;
      coinList = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];

      await _loadFundAvailable();

      final tempChainList = await MSXWalletsReposity()
          .getCoinChain(selectCoin?.id?.toString() ?? '');
      if (!mounted || requestId != _coinRequestId) {
        return;
      }
      if (selectChain != null) {
        selectChain = tempChainList.firstWhereOrNull(
            (element) => element.chainId == selectChain?.chainId);
      }
      _refreshController.refreshCompleted();

      setState(() {
        chainList = tempChainList;
        _getWithdrawFee();
      });
    } catch (e) {
      _refreshController.refreshFailed();
      logger.i(e.toString());
    }
  }

  ///打开快捷提币设置
  void _getOpenFastSetting() async {
    try {
      final open = await MSXWithdrawRepository().fastWithdrawStatus();
      if (open == 0) {
        openFastSetting = false;
      } else {
        openFastSetting = true;
      }
      setState(() {});
    } catch (e) {
      logger.e(e.toString());
    }
  }

  ///获取提币额度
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

  /// 获取提现费率
  Future<void> _getWithdrawFee() async {
    String currencyId = selectCoin?.id?.toString() ?? '';

    if (feeList.isEmpty) {
      feeList = await MSXWithdrawRepository().getWithdrawFree(currencyId);
    }
    maxFee = feeList.maxBy((element) => (element.fee ?? '').toDouble());
    minFee = feeList.minBy((element) => (element.fee ?? '').toDouble());
    if (selectChain != null) {
      for (var element in feeList) {
        if (element.chain == selectChain?.chain) {
          currentFee = element;
          if (widget.type == 3) {
            currentFee?.feeRate = "0";
            currentFee?.fee = escortFee;
          }
          calculatorFee();
          break;
        }
      }
    } else {
      currentFee = null;
      calculatorFee();
    }
  }

  ///选择链
  setCurrentChain(MSXWalletsChainInfoModel? chain) {
    selectChain = chain;
    getWithdrawCloseReason();
    String value = inputAddressC.text;
    isWhiteListAddress(value);
    _getWithdrawFee().then((value) {
      updateInputePresion();
      updateInputeAmountError(inputAmountC.text);
    });

    isInnerAddress(value);

    if (chain != null) {
      _popXSCPop(chain);
    }
  }

  updateInputePresion() {
    String amount = (inputAmountC.text.reverseFormat() ?? 0).toString();
    if (inputAmountC.text.isNotEmpty) {
      String amountFix = amount.toDecimalString(
              scale: getWithdrawPresion(), mode: MSXRoundingMode.floor) ??
          '0';
      // 删除小数点后多余的零
      // String trimmedNumber = amountFix.contains('.')
      //     ? amountFix
      //         .replaceAll(RegExp(r"0*$"), '')
      //         .replaceAll(RegExp(r"\.$"), '')
      //     : amountFix;
      inputAmountC.text = amountFix;
    }
  }

  updateInputeAmountError(String value) {
    if (inputAmountC.text.isEmpty) {
      setState(() {
        inputAmountErrorText = null;
      });
      return;
    }
    double dValue = value.reverseFormat() ?? 0;

    if (MSXNewFundingWithdraw.isInsufficient(
        available: fundAvailable, amount: dValue)) {
      setState(() {
        calculatorFee();
        inputAmountErrorText = context.l10n().insufficient_balance;
      });
      return;
    }

    if (selectChain != null) {
      double minWithdraw = double.parse(selectChain!.withdrawMinAmount ?? '0');
      // double dValue = double.parse(value);
      if (dValue < minWithdraw) {
        setState(() {
          calculatorFee();
          inputAmountErrorText =
              context.l10n().jc_count_cannot_be_lower_than.format([
            (selectChain!.withdrawMinAmount ?? '').toDecimalString() ?? '',
            selectChain!.currency?.toUpperCase() ?? ''
          ]);
        });
      } else {
        if (currentFee != null &&
            currentFee?.currency == currentFee?.feeCurrency) {
          calculatorFee();
          String f = calFee?['f'] ?? '';
          if (f.isEmpty) {
            f = '0';
          }
          double fvalue = double.parse(f);
          if (dValue <= fvalue) {
            setState(() {
              inputAmountErrorText =
                  context.l10n().wallet_withdraw_fee_no_enough;
            });
          } else {
            setState(() {
              inputAmountErrorText = null;
            });
          }
        } else {
          calculatorFee();
          setState(() {
            inputAmountErrorText = null;
          });
        }
      }
    } else {
      setState(() {
        inputAmountErrorText = null;
      });
    }
  }

  _popXSCPop(MSXWalletsChainInfoModel chain) {
    _popCoinTips(chain);
  }

  Future<String?> showXSCDialog() {
    return showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel:
            MaterialLocalizations.of(context).modalBarrierDismissLabel,
        transitionDuration: const Duration(milliseconds: 300),
        transitionBuilder: (context, animation1, animation2, child) {
          return ScaleTransition(
              scale: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(
                  parent: animation1, curve: Curves.linearToEaseOut)),
              child: child);
        },
        pageBuilder: (BuildContext context, Animation<double> animation,
            Animation<double> secondaryAnimation) {
          return StatefulBuilder(
            builder: (context, setState) {
              return Dialog(
                shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(8))),
                backgroundColor: context.cvColors().bgFirst,
                child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SvgPicture.asset(
                          MsximageAsset.assetSvgMsxIconsMainAlert,
                          width: 50,
                          height: 50,
                        ),
                        const SizedBox(
                          height: 14,
                        ),
                        Text(
                          context.l10n().withdraw_xsc_chain_remind,
                          style: context.h3(),
                        ),
                        const SizedBox(
                          height: 14,
                        ),
                        MSXCheckboxView(
                          value: popXSCTips,
                          title: context.l10n().jc_cancel_tips,
                          textStyle: context.h3(),
                          onChanged: (value) {
                            setState(() {
                              popXSCTips = value ?? false;
                              // setPopXSCAlert(!popXSCTips);
                              MSXMMKVUtil.setBool(saveXSCChainKey, !popXSCTips);
                            });
                          },
                        ),
                        const SizedBox(
                          height: 14,
                        ),
                        MSXSquareJCButton(context.l10n().confirm,
                            textColor: context.cvColors().textBlack,
                            onPressed: () {
                          Navigator.of(context).pop();
                        })
                      ],
                    )),
              );
            },
          );
        });
  }

  _popCoinTips(MSXWalletsChainInfoModel chain) {
    if (selectCoin == null || !pageVisible || chain.canWithdraw() == false) {
      return;
    }
    String chainId = chain.chainId?.toString() ?? '';

    String key = "${_coin}_$chainId";
    if (coinTipsContracts.contains(key)) {
      return;
    }
    coinTipsContracts.add(key);

    MSXWalletsReposity()
        .getCoinTips("2", selectCoin?.id?.toString() ?? '',
            selectChain?.chainId?.toString() ?? '')
        .then((value) {
      String content = value.content ?? '';
      if (content.isNotEmpty) {
        showBasicDialog(
            context: context,
            content: content,
            positiveText: context.l10n().confirm,
            title: context.l10n().jc_reminder);
      } else {
        if (chain.chainId?.toString() == '1464') {
          // needPopXSCAlert().then((value) {
          //   if (value) {
          //     showXSCDialog();
          //   } else {
          //     _popCoinTips(chain);
          //   }
          // });
          final value = MSXMMKVUtil.getBool(saveXSCChainKey) ?? true;
          if (value) {
            showXSCDialog();
          } else {
            _popCoinTips(chain);
          }
        }
      }
    });
  }

  /// 选择币种
  setCurrentCoin(String currency) async {
    setState(() {
      _coin = currency;
      _getCoinListAndBalance();
      _getOpenFastSetting();
    });
  }

  ///计算费率 {'a': 提现数量, 'f': 提现费率}
  Map<String, String> calculatorFee() {
    if (isInnerTransfer) {
      calFee = {
        'f': '0',
        'a': inputAmountC.text.reverseFormatNormalString() ?? '0'
      };
      return {
        'f': '0',
        'a': inputAmountC.text.reverseFormatNormalString() ?? '0'
      };
    }
    if (currentFee == null || inputAmountC.text.isEmpty) {
      if (currentFee != null) {
        calFee = {
          'f': widget.type == 3
              ? escortFee.toString() ?? ''
              : currentFee!.fee?.toString() ?? '',
          'a': ''
        };
        return {
          'f': widget.type == 3
              ? escortFee.toString() ?? ''
              : currentFee!.fee?.toString() ?? '',
          'a': ''
        };
      }
      calFee = {'f': '', 'a': ''};
      return {'f': '', 'a': ''};
    }
    String amount = inputAmountC.text;

    double dAmount = amount.reverseFormat() ?? 0;

    Decimal value = Decimal.parse(dAmount.toString());

    String feeString =
        widget.type == 3 ? escortFee.toString() : currentFee?.fee ?? '0';
    String feeRateString = widget.type == 3 ? "0" : currentFee?.feeRate ?? '0';

    Decimal fee = Decimal.parse(feeString);
    int withdrawPresion = selectChain?.withdrawPrecision?.toInt() ?? 8;
    int feePresion = currentFee?.precision?.toInt() ?? 8;
    print("计算手速费数值判断${fee} 。。。 ${value}");
    if (currentFee?.currency != currentFee?.feeCurrency) {
      calFee = {
        'f': fee.ceil(scale: feePresion).toString(),
        'a': value.floor(scale: withdrawPresion).toString()
      };
      print("计算手速费数值判断one ${calFee?['f']} 。。。 ${calFee?['a']}");
      return {
        'f': fee.ceil(scale: feePresion).toString(),
        'a': value.floor(scale: withdrawPresion).toString()
      };
    }
    if (widget.type == 3) {
      fee = Decimal.tryParse(escortFee ?? "0") ?? Decimal.zero;
    } else {
      fee = Decimal.parse(feeString) + value * Decimal.parse(feeRateString);
    }
    print("计算手速费数值判断two ${fee} 进度${feePresion}");
    value = value - fee.ceil(scale: feePresion);
    if (value.toDouble() < 0) {
      value = Decimal.zero;
    }
    if (fee.toDouble() < 0) {
      fee = Decimal.zero;
    }
    calFee = {
      'f': fee.ceil(scale: feePresion).toString(),
      'a': value.floor(scale: withdrawPresion).toString()
    };
    print("计算手速费数值判断two ${calFee?['f']} 。。。 ${calFee?['a']}");
    return {
      'f': fee.ceil(scale: feePresion).toString(),
      'a': value.floor(scale: withdrawPresion).toString()
    };
  }

  Widget getOutterWithdraw() {
    // selectChain == null
    bool canWithdraw = selectChain?.canWithdraw() ?? true;

    if (canWithdraw) {
      return Column(
        children: [
          const SizedBox(height: 12),
          _getAddreeInput(),
          saveWhiteAddress(),
          const SizedBox(height: 12),
          _buildCurrencyChain(),
          getMemo(),
          const SizedBox(height: 12),
          _buildInputAmount(),
          const SizedBox(
            height: 5,
          ),
          _buildBalance(),
        ],
      );
    } else {
      return Column(
        children: [
          const SizedBox(
            height: 12,
          ),
          _getAddreeInput(),
          const SizedBox(
            height: 12,
          ),
          _buildCurrencyChain(),
          const SizedBox(
            height: 12,
          ),
          SvgPicture.asset(context
              .asset(MsximageAsset.assetSvgMsxWalletsWithdrawSuspend)),
          const SizedBox(
            height: 10,
          ),
          Text(
            context.l10n().wallet_pause_withdrawals,
            style: context.h3(),
          ),
          const SizedBox(
            height: 20,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 28, right: 28),
            child: Text(
              textAlign: TextAlign.center,
              withdrawCloseReason ?? '',
              style: context.h4(),
            ),
          ),
        ],
      );
    }
  }

  getWithdrawCloseReason() {
    MSXCommonRepository()
        .getTranslate(selectChain?.withdrawCloseReason ?? '')
        .then((value) {
      setState(() {
        withdrawCloseReason = value;
      });
    });
  }

  Widget getMemo() {
    if (selectChain?.isNeedMemo?.toInt() == 1) {
      return Column(
        children: [
          const SizedBox(
            height: 20,
          ),
          _buildInputMemo()
        ],
      );
    } else {
      return const SizedBox();
    }
  }

  Widget _buildTradeBottom() {
    bool chainWithdraw = selectChain?.canWithdraw() ?? true;
    if (!chainWithdraw) {
      return const SizedBox();
    }

    String amount = calFee?['a'] ?? '';
    String fee = calFee?['f'] ?? '';
    print("45天护航计算手续费${fee} ... ${amount}");
    amount = amount.toDecimalString() ?? '-';
    if (amount.isEmpty) {
      amount = '--';
    }
    if (fee.isEmpty) {
      fee = '-- ${widget.coin.toUpperCase()}';
    } else {
      fee =
          '${fee.toDecimalString()} ${currentFee?.feeCurrency?.toString().toUpperCase() ?? ''}';
    }
    var opacity = 1.0;
    if (canWithdraw()) {
      opacity = 1.0;
    } else {
      opacity = 0.5;
    }
    return _buildNewBottomPart(fee, amount);
  }

  _buildNewBottomPart(String fee, String amount) {
    return Container(
        width: double.maxFinite,
        padding:
            const EdgeInsets.only(left: 20, right: 20, top: 12, bottom: 12),
        decoration:
            BoxDecoration(color: context.cvColors().bgFirst, boxShadow: [
          BoxShadow(
            color: context.cvColors().blackWhiteA8,
            spreadRadius: 5,
            blurRadius: 7,
            offset: const Offset(0, 3), // 阴影的偏移量
          ),
        ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _buildNetFeePart(fee),
          const SizedBox(height: 10),
          _buildArriveAmountPart(amount),
          const SizedBox(height: 20),
          _buildBtn(),
          const SizedBox(height: 16),
        ]));
  }

  _buildNetFeePart(String fee) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        InkWell(
          onTap: () {
            showBasicDialog(
                context: context,
                title: context.l10n().jc_reminder,
                content: context.l10n().wallet_recharge_address_innner_tips,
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
              style: context.h4(),
            ),
          ),
        ),
        Text(
          fee,
          style: context.h4().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: MSXFontWeightXT.medium),
        )
      ],
    );
  }

  _buildArriveAmountPart(String amount) {
    print("45天护航到账数量${amount}");
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(
        context.l10n().arrive_amount,
        style: context.h4(),
      ),
      Text(
        amount,
        style: context.display3(),
      )
    ]);
  }

  _buildBtn() {
    final can = canWithdraw();
    return MSXCommonButton(
      context.l10n().wallet_withdrawal,
      enable: can,
      enableBackgroundColor: context.cvColors().btnPrimary,
      enableTextColor: context.cvColors().btnTextPrimary,
      borderRadius: 9999,
      onTap: () {
        if (can) {
          EasyThrottle.throttle("_withdrawOutter", const Duration(seconds: 1),
              () {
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
      },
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

  showWithdrawOrder() {
    FocusManager.instance.primaryFocus?.unfocus();
    String arrive = calFee?['a'] ?? '0';
    String fee = calFee?['f'] ?? '0';
    String amount = inputAmountC.text;
    String address = inputAddressC.text;
    String currency = selectCoin?.currency?.toUpperCase() ?? '';
    String chain = selectChain?.chain ?? '';
    String convertDataUnit = MSXConvertRepository().getLegalTenderUnit();

    String? memo = inputAmountC.text.isEmpty ? null : inputMemoC.text;

    MSXWalletsWithdrawConfirmOrderItem item = MSXWalletsWithdrawConfirmOrderItem(
        arriveAmount: arrive,
        withdrawAmount: amount,
        feeAmount: fee,
        address: address,
        currency: currency,
        chain: chain,
        chainId: selectChain?.id?.toString(),
        arriveCovertAmount: convertDataUnit +
            (MSXWalletRepository().calculatePricingCurrency(
                    selectCoin?.currency ?? '', arrive) ??
                ''),
        userID: null,
        nickName: null,
        memo: memo,
        feeCurrency: currentFee?.feeCurrency,
        isNeedMemo: selectChain?.isNeedMemo?.toInt() == 1,
        transactionType: widget.type == 3 ? "ESCORT_TRANSFER" : "");

    popConfirmOrder(item);
  }

  popConfirmOrder(MSXWalletsWithdrawConfirmOrderItem item) {
    showJCSafeModalBottomSheet(
        context,
        context.l10n().wallet_withdraw_confirm_title,
        Column(
          children: [
            MSXWalletsWithdrawOrderConfirm(
              item: item,
              sureBack: () {
                context.pop();
                withdrawOrder(item);
              },
            )
          ],
        ),
        null);
  }

  withdrawOrder(MSXWalletsWithdrawConfirmOrderItem item) {
    //adjust 提现
    MSXAdjustManager()
        .setAdjustEvent(MSXAdjustCode().withdrawal, MSXAdEventType.Other);
    if (isWhiteList && openFastSetting) {
      twoFAResultReturned(null, MSXWalletsConst.withdrawCode, "");
    } else {
      String amount = inputAmountC.text.reverseFormatNormalString() ?? '0';
      String address = inputAddressC.text;
      String chainID = selectChain?.id.toString() ?? '';
      String type = isInnerTransfer ? '1' : '0';
      String? memo = inputAmountC.text.isEmpty ? null : inputMemoC.text;

      int flag = 0;
      if (selectSaveAddress) {
        flag = 1;
      }
      getFaCheckItem(
              faBizType: MSXFaBizType.withdraw.value,
              faCheckId: null,
              userName: null)
          .then((value) {
        MSXWalletsWithdrawTempManage().setData(
            amount,
            address,
            chainID,
            type,
            memo ?? '',
            flag,
            selectCoin?.currency ?? '',
            isWhiteList,
            selectChain?.isNeedMemo?.toInt() == 1,
            widget.type == 3 ? "ESCORT_TRANSFER" : null);
        MSXWithdrawDto dto = MSXWithdrawDto();
        dto.amount = "$amount ${selectCoin?.currency?.toUpperCase()}";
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
  }

  ///判断是否可以提现
  bool canWithdraw() {
    bool can = true;
    if (inputAddressC.text.isEmpty || addressErrorText != null) {
      can = false;
    }
    if (inputAmountC.text.isEmpty || inputAmountErrorText != null) {
      can = false;
    }
    if (selectChain == null) {
      can = false;
    }
    if (fundAvailable == null) {
      can = false;
    }
    return can;
  }

  Widget saveWhiteAddress() {
    if (inputAddressC.text.isEmpty ||
        addressErrorText != null ||
        isWhiteLoading) {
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

    List<InlineSpan> spans = [];

    if (index != -1) {
      beforeSubstring = originalString.substring(0, index);
    }
    if (beforeSubstring.isNotEmpty) {
      spans.add(TextSpan(
        text: beforeSubstring,
        style: context.h5().copyWith(
            color: selectSaveAddress
                ? context.cvColors().textFirst
                : context.cvColors().textDisable),
      ));
    } else {
      spans.add(TextSpan(
        text: originalString,
        style: context.h5().copyWith(
            color: selectSaveAddress
                ? context.cvColors().textFirst
                : context.cvColors().textDisable),
      ));
    }

    WidgetSpan seachSpan = WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: InkWell(
        onTap: () {
          showBasicDialog(
              context: context,
              title: context.l10n().wallet_quick_withdrawals,
              content: context.l10n().wallet_quick_withdrawals_remind,
              positiveText: context.l10n().ok);
        },
        child: MSXDashedUnderlineText(
          text: searchString,
          style: context.h5().copyWith(
              color: selectSaveAddress
                  ? context.cvColors().textFirst
                  : context.cvColors().textDisable),
        ),
      ),
    );

    spans.add(seachSpan);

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

  cleanData() {
    selectChainID = null;
    selectAddress = null;
    selectChain = null;
    inputAddressC.text = '';
    isWhiteList = false;
    inputMemoC.text = '';
  }

  Widget _getAddreeInput() {
    Widget getDomainWidget() {
      return Text(
        "${context.l10n().wallet_address}/${context.l10n().withdraw_adress_domain}",
        style: context.font14().copyWith(color: context.cvColors().textFirst),
      );
      // return Container(
      //   decoration: BoxDecoration(
      //       border: RDottedLineBorder(
      //     dottedLength: 1,
      //     dottedSpace: 2,
      //     bottom: BorderSide(
      //       color: context.cvColors().textDisable,
      //     ),
      //   )),
      //   child: Text(
      //     "${context.l10n().wallet_address}/${context.l10n().withdraw_adress_domain}",
      //     style: context
      //         .font14()
      //         .copyWith(color: context.cvColors().textFirst),
      //   ),
      // );
    }

    return MSXWalletsWithdrawInput(
      title: '',
      titleWidget: getDomainWidget(),
      // InkWell(
      //   child: getDomainWidget(),
      // onTap: () {
      //   showBasicDialog(
      //       context: context,
      //       title: context.l10n().what_is_withdraw_adress_domain,
      //       customContent: EasyRichText(
      //         context.l10n().withdraw_domain_desc,
      //         defaultStyle: context.h3().copyWith(
      //             color: context.cvColors().textSecond),
      //         patternList: [
      //           EasyRichTextPattern(
      //               targetString: context.l10n().withdraw_domain_biz,
      //               recognizer: TapGestureRecognizer()
      //                 ..onTap = () {
      //                   context.pop();
      //                   String lan = MSXAppInfoManager().getZendeskLang();
      //                   String url =
      //                       "https://jcwork.zendesk.com/hc/$lan/articles/24525657998361";
      //                   pushToWebView(url: url);
      //                 },
      //               style: context.h3().copyWith(
      //                   color: context.cvColors().main,
      //                   fontWeight: FontWeight.w400))
      //         ],
      //       ),
      //       positiveText: context.l10n().confirm);
      // },
      // ),
      content: null,
      placeHold: context.l10n().wallet_withdraw_longpress_title,
      error: addressErrorText,
      rightActionWidget: Row(
        children: [
          selectAddress == null
              ? const SizedBox()
              : InkWell(
                  onTap: () {
                    setState(() {
                      cleanData();
                      for (var element in chainList) {
                        element.canMatch = true;
                      }
                    });
                  },
                  child: Image(
                    image: AssetImage(context
                        .asset(MsximageAsset.assetPngMsxIconsClosePopup)),
                    width: 14,
                    height: 14,
                  ),
                ),
          selectAddress == null ? const SizedBox() : const SizedBox(width: 16),
          InkWell(
            onTap: () {
              context.push(MSXWalletsRouters.withdrawAddressPage(
                  MSXWalletWithdrawType.outter,
                  _coin,
                  inputAddressC.text,
                  selectChain?.chainId?.toString(),
                  inputMemoC.text.isEmpty ? null : inputMemoC.text,
                  selectAddress?.id));
            },
            child: context.walletSelectUserImg(),
          ),
          Container(
            width: 1,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: context.cvColors().textDisable,
          ),
          InkWell(
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                //QrScan.scanBarcode()
                context.push(MSXRouterManifest.scanQrPage).then((value) {
                  if (value != null) {
                    selectChainID = null;
                    selectAddress = null;

                    for (var element in chainList) {
                      element.canMatch = true;
                    }

                    /// todo 提现扫码之后，需要检验地址的合法性
                    inputAddressC.text = value.toString();
                    matchAddress(value.toString());
                  }
                }).onError((error, stackTrace) {
                  // do somthing
                });
              },
              child: context.walletScanCodeImg()),
        ],
      ),
      textController: inputAddressC,
      onChanged: (value) {
        EasyDebounce.debounce("textOnChange", const Duration(seconds: 1), () {
          matchAddress(value);
        });
      },
      onSubmitted: (value) {
        EasyDebounce.debounce("textOnChange", const Duration(seconds: 1), () {
          matchAddress(value);
        });
      },
      edit: selectAddress == null ? true : false,
    );
  }

  matchAddress(String value) async {
    if (value.isEmpty) {
      setState(() {
        for (var element in chainList) {
          element.canMatch = true;
        }
        addressErrorText = context.l10n().wallet_add_address_placehold_please;
      });
      return;
    }
    String currencyId = selectCoin?.id?.toString() ?? '';

    final allMath = await MSXWithdrawRepository().matchAddress(
        address: value,
        currencyId: currencyId,
        chainId: selectChain?.chainId.toString());
    final matchList =
        allMath.filter((element) => element.isMatch ?? false).toList();

    if (matchList.isEmpty) {
      setState(() {
        selectChain = null;
      });
      // 地址不匹配，判断输入的地址是否有匹配的网络，如果有不显示红色提示
      _getAddressMatchChain();
    } else {
      addressErrorText = null;

      if (selectChainID != null) {
        // 从地址页面带过来的selectChainID
        for (var element in chainList) {
          if (element.chainId?.toInt() == selectChainID) {
            selectChain = element;
            break;
          }
        }
      } else {
        if (selectChain != null) {
          bool containChain = false;
          for (var chain in matchList) {
            if (chain.chainId == selectChain!.chainId) {
              containChain = true;
              break;
            }
          }
          if (!containChain) {
            selectChain = null;
            for (var element in chainList) {
              element.canMatch = true;
            }
          }
        }
        if (matchList.length == 1) {
          //只有一条链的时候才帮用户选择
          for (var element in chainList) {
            MSXWalletsMatchAddressModel match = matchList.first;

            if (element.chainId?.toInt() == match.chainId?.toInt()) {
              selectChain = element;
              break;
            }
          }
        }
      }

      for (var element in chainList) {
        element.canMatch = true;
      }

      for (var element in chainList) {
        final contentList = matchList
            .filter((welement) => (welement.chainId == element.chainId &&
                welement.isMatch == true))
            .toList();
        if (contentList.isEmpty) {
          element.canMatch = false;
        }
      }
      setCurrentChain(selectChain);
    }
  }

  void _getAddressMatchChain() async {
    MSXWithdrawRepository()
        .getWalletsWithdrawAddressChain(
            currencyId: selectCoin?.id?.toString() ?? '',
            address: inputAddressC.text)
        .then((value) {
      if (value.isEmpty) {
        setState(() {
          addressErrorText = context.l10n().wallet_address_error_remind;
        });
      } else {
        final matchList =
            value.filter((element) => element.match == true).toList();
        if (matchList.isNotEmpty) {
          setState(() {
            addressErrorText = null;
          });
        } else {
          setState(() {
            addressErrorText = context.l10n().wallet_address_error_remind;
          });
        }
      }
      // match接口被修改，判断地址和链是否匹配需要从新接口添加提币地址选择网络address/chain进行判断
      var list = chainList;
      for (var element in list) {
        var data = value
            .filter((welement) => welement.chainId == element.chainId)
            .toList();
        if (data.isNotEmpty) {
          element.canMatch = data.first.match ?? false;
        }
      }
      setState(() {
        chainList = list;
      });
    });
  }

  void isInnerAddress(String address) async {
    if (address.isEmpty || selectChain == null) {
      return;
    }
    String currencyId = selectChain?.id.toString() ?? '';

    final isInner =
        await MSXWithdrawRepository().isInnerAddress(address, currencyId);

    setState(() {
      isInnerTransfer = isInner;
      calculatorFee();
    });
  }

  void isWhiteListAddress(String address) async {
    if (selectCoin == null) {
      return;
    }
    isWhiteLoading = true;
    // String? chain = selectChain?.chain;
    String currency = selectCoin?.currency ?? '';

    final addressList = await MSXWithdrawRepository().getWithdrawAddressList(
        null, currency, address, 1, 100, MSXWalletsWithdrawType.outter);

    final addressItems = addressList.items ?? [];
    String tempMemo = inputMemoC.text;
    String tempChain = selectChain?.chain ?? '';
    num tempChainId = selectChain?.chainId ?? -1;
    isWhiteList = false;
    bool contain = false;
    for (var item in addressItems) {
      if (tempChain.isNotEmpty) {
        if ((item.address ?? '') == address &&
            item.memo == tempMemo &&
            item.chain == tempChain &&
            item.chainId == tempChainId) {
          int itemIsWhite = item.isWhiteList ?? 0;
          isWhiteList = itemIsWhite == 0 ? false : true;
          contain = true;
          break;
        }
      } else {
        if ((item.address ?? '') == address && item.memo == tempMemo) {
          int itemIsWhite = item.isWhiteList ?? 0;
          isWhiteList = itemIsWhite == 0 ? false : true;
          contain = true;
          break;
        }
      }
    }

    isWhiteLoading = false;

    containAddress = contain;

    setState(() {});
  }

  Widget _buildCurrencyChain() {
    return MSXWalletsWithdrawTitle(
      customTitleWidget: MSXCommTipText(
        text: context.l10n().withdraw_transfer_network_title,
        onTap: () {
          showBasicDialog(
              context: context,
              title: context.l10n().withdraw_transfer_network_title,
              content: context.l10n().withdraw_transfer_network_desc,
              positiveText: context.l10n().i_know);
        },
      ),
      title: "",
      // title: context.l10n().withdraw_transfer_network_title,
      // titleAction: () {
      //   showBasicDialog(
      //       context: context,
      //       title: context.l10n().withdraw_transfer_network_title,
      //       content: context.l10n().withdraw_transfer_network_desc,
      //       positiveText: context.l10n().i_know);
      // },
      value: selectChain?.chain,
      valueAction: getChainValueAction(),
      valueCallBack: () {
        if (chainList.isEmpty) {
          return;
        }
        showCurrencyChainList(
            context, chainList, MSXShowChainType.withdraw, selectChain,
            (model, fee) {
          if (fee != currentFee) {
            feeList = [];
          }
          setState(() {
            setCurrentChain(model);
          });
        });
      },
      placeHoldText: context.l10n().wallet_select_chain_placehold_please,
      placeHoldStyle: context.h3().copyWith(
          color: context.cvColors().textIconCommonQuaternary,
          fontWeight: FontWeight.w400),
      rightAction: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxWalletsWithddrawTriDown,
            noDark: true),
        width: 12,
        height: 6,
      ),
      alert: null,
    );
  }

  Widget? getChainValueAction() {
    bool canWithdraw = selectChain?.canWithdraw() ?? true;
    if (canWithdraw) {
      return null;
    } else {
      return Container(
        margin: const EdgeInsets.only(left: 5),
        child: MSXWalletsTag(
          bgColor: context.cvColors().mainA10,
          textColor: context.cvColors().main,
          text: context.l10n().wallet_pause,
        ),
      );
    }
  }

  Widget _buildInputMemo() {
    return MSXWalletsWithdrawInput(
      title: '',
      titleWidget: InkWell(
        onTap: () {
          showBasicDialog(
              context: context,
              title: "Memo",
              content: context.l10n().wallet_withdraw_memo_title,
              positiveText: context.l10n().i_know);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Memo',
              style:
                  context.h8().copyWith(color: context.cvColors().textSecond),
            ),
            const SizedBox(
              width: 6,
            ),
            SvgPicture.asset(
                height: 12,
                width: 12,
                context.asset(
                    MsximageAsset.assetSvgMsxWalletsWithdrawFreeTips))
          ],
        ),
      ),
      content: null,
      placeHold: context.l10n().wallet_withdraw_longpress_title,
      textController: inputMemoC,
      onChanged: (value) {
        if (value.isNotEmpty) {
          EasyDebounce.debounce(
              "textOnChange", const Duration(milliseconds: 500), () {
            isWhiteListAddress(inputAddressC.text);
          });
        }
      },
      edit: selectAddress == null
          ? true
          : ((selectAddress?.memo ?? '').isEmpty ? true : false),
    );
  }

  Widget _buildInputAmount() {
    String inputAmountPlaceHold = '${context.l10n().min_amount}0';

    if (selectChain != null) {
      inputAmountPlaceHold =
          "${context.l10n().min_amount}${selectChain!.withdrawMinAmount?.toDecimalString() ?? ''}";
    }
    return MSXWalletsWithdrawInput(
      title: '',
      titleWidget: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n().wallet_total_amount,
            style:
                context.font14().copyWith(color: context.cvColors().textFirst),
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
                  "${context.l10n().wallets_24_total_withdraw_limit}: $total ${'USDT'.toUpperCase()}";
              content = "$content\n\n";
              content =
                  "$content${context.l10n().wallets_24_remain_withdraw_limit}: $remain ${'USDT'.toUpperCase()}";

              showBasicDialog(
                  context: context,
                  title: context.l10n().wallets_withdrawal_limit,
                  content: content,
                  positiveText: context.l10n().i_know);
            },
          ),
          // InkWell(
          //   onTap: () {
          //     String remain =
          //         limitModel?.remainAmount?.toString().toDecimalString() ?? "";
          //     String total =
          //         limitModel?.totalAmount?.toString().toDecimalString() ?? "";
          //     if (remain.isEmpty || total.isEmpty) {
          //       return;
          //     }
          //
          //     String content =
          //         "${context.l10n().wallets_24_total_withdraw_limit}: $total ${'USDT'.toUpperCase()}";
          //     content = "$content\n\n";
          //     content =
          //         "$content${context.l10n().wallets_24_remain_withdraw_limit}: $remain ${'USDT'.toUpperCase()}";
          //
          //     showBasicDialog(
          //         context: context,
          //         title: context.l10n().wallets_withdrawal_limit,
          //         content: content,
          //         positiveText: context.l10n().i_know);
          //   },
          //   child: Container(
          //     decoration: BoxDecoration(
          //         border: RDottedLineBorder(
          //       dottedLength: 1,
          //       dottedSpace: 2,
          //       bottom: BorderSide(
          //         color: context.cvColors().textDisable,
          //       ),
          //     )),
          //     child: Text(
          //       context.l10n().wallets_withdrawal_limit,
          //       style: context.font14().copyWith(
          //           color: context.cvColors().textSecond),
          //     ),
          //   ),
          // )
        ],
      ),
      content: null,
      placeHold: inputAmountPlaceHold,
      error: inputAmountErrorText,
      rightActionWidget: Row(
        children: [
          Text(
            _coin.toUpperCase(),
            style: context.h3().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500),
          ),
          Container(
            width: 1,
            height: 14,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: context.cvColors().textDisable,
          ),
          InkWell(
            onTap: () {
              final amount = fundAvailable;
              if (amount == null) {
                return;
              }
              inputAmountC.text = amount.toDecimalString() ?? '0';
              updateInputePresion();
              updateInputeAmountError(inputAmountC.text);
            },
            child: Text(
              context.l10n().all,
              style: context.h3().copyWith(
                  color: context.cvColors().textBrand,
                  fontWeight: FontWeight.w500),
            ),
          )
        ],
      ),
      inputType: const TextInputType.numberWithOptions(decimal: true),
      focusNode: amountF,
      formatList: [
        MSXMaxValueTextInputFormatter(fundAvailable ?? '0.0'),
        MSXNumberTextInputFormatter(
            decimalSeparator: MSXAppInfoManager().decimalSeparator(),
            decimalDigits: getWithdrawPresion(),
            groupSeparator: MSXAppInfoManager().groupSeparator()),
      ],
      textController: inputAmountC,
      onChanged: (value) {
        if (value.isEmpty) {
          setState(() {
            inputAmountErrorText = context.l10n().wallet_please_enter_amount;
            calculatorFee();
          });
        } else {
          updateInputeAmountError(value);
        }
      },
    );
  }

  int getWithdrawPresion() {
    int maxPresion = 16;
    if (selectChain == null || selectChain?.withdrawPrecision == null) {
      maxPresion = selectCoin?.maxPrecision ?? 16;
    } else {
      maxPresion = selectChain?.withdrawPrecision?.toInt() ?? 16;
    }
    return maxPresion;
  }

  Widget _buildBalance() {
    final mini = selectCoin?.maxPrecision ?? 16;
    final amount = fundBalanceFailed
        ? MSXNewFundingBalanceDisplay.failedText
        : fundAvailable?.toDecimalString(
                scale: mini, mode: MSXRoundingMode.floor) ??
            '0';
    return Row(
      children: [
        Text(
          '${context.l10n().wallets_avaliable}: $amount ${_coin.toUpperCase()}',
          style: context.h5().copyWith(color: context.cvColors().textFirst),
        ),
        const SizedBox(
          width: 6,
        ),
        // 只有 USDT 能从币币现货划入资金账户；RWA 代币不提供划转入口。
        if (Global.channelConfigModel?.appConfig?.showTransfer == true &&
            MSXWithdrawBalanceSource.showTransferEntry(_coin))
          InkWell(
            onTap: () {
              pushToTransfer(
                  from: MSXFundingTransferRule.spotAccount,
                  to: MSXFundingTransferRule.fundAccount,
                  currency: _coin);
            },
            child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxWalletsTransferAccount),
              width: 12,
              height: 10,
            ),
          )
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
    String address = inputAddressC.text;
    String chainID = selectChain?.id.toString() ?? '';
    String type = isInnerTransfer ? '1' : '0';
    String? memo = inputMemoC.text.isEmpty ? null : inputMemoC.text;

    int flag = 0;
    if (selectSaveAddress) {
      flag = 1;
    }

    MSXLoading.show();

    MSXWithdrawRepository().withdrawChainCurrency(
        address,
        amount,
        faResultId,
        chainID,
        type,
        memo,
        flag.toString(),
        widget.type == 3 ? "ESCORT_TRANSFER" : null, (error) {
      MSXLoading.dismiss();
      if (error.mc == withdrawFreezeCode) {
        eventBus.fire(showFreezeError);
      } else {
        final maList = error.ma.map((it) => it.toString()).toList();
        var value = MSXLocalizationUtils.getString(context, error.mc,
            args: maList);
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
