import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_basic_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_current_bug_progress_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_finance_general_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_prize_pool_card_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_time_axis_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_reference_income_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_subscription_amount_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';

import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_system_maintain_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_bottom_btn_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_prize_pool_top_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_buy_success_page.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCNewCoinMineDetail extends StatefulWidget {
  const MSXJCNewCoinMineDetail(
      {super.key, this.indexPrizePool = 0, this.financeProductType, this.groupId, this.currency, this.productId});

  final int indexPrizePool;

  //
  final String? financeProductType;

  //
  final String? groupId;

  //
  final String? currency;

  //
  final String? productId;

  @override
  State<MSXJCNewCoinMineDetail> createState() => MSX_JCNewCoinMineDetailState();
}

class MSX_JCNewCoinMineDetailState extends State<MSXJCNewCoinMineDetail> {
  //
  MSXJCFinanceProductType get _productType {
    final financeProductType = MSXJCFinanceProductType.fromValue(widget.financeProductType) ?? MSXJCFinanceProductType.NONE;
    return financeProductType;
  }

  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  //
  final _textController = TextEditingController();

  //
  final _textFocusNode = FocusNode();

  //
  final _refreshController = RefreshController(initialRefresh: false);

  //
  final _repository = MSXFinanceRepository();

  //
  late MSXJCFinanceProductItem? _productItem = MSXJCFinanceProductItem();

  // 选中的item
  late MSXJCFinancialProductsItem? _selectedProductsItem = MSXJCFinancialProductsItem();

  //
  late int _selectedIndex = 0;

  // 可用余额
  late MSXSpotCoinAmountModel _spotCoinAmountModel = MSXSpotCoinAmountModel();

  // 持仓的数据
  late Decimal _productPosition = 0.decimal;

  /// 定时器
  Timer? _timer;

  /// 倒计时的总时间
  late int _seconds = 0;

  /// 底部按钮是否可以点击
  late bool _isEnable = false;

  /// 是否选择了隐私协议
  late bool _isSelected = false;

  /// 所有币种折算价格
  late Map? _currencyConvertMap = {};

  /// 输入价格
  late Decimal _inputAmount = 0.decimal;

  // 币种的配置信息
  late List<MSXCurrencyConfig?> _coinConfig = [];

  // 输入框的错误提示
  late String _errorTips = "";

  /// 是否正在提交订单，防止重复点击
  bool _isOrdering = false;

  @override
  void initState() {
    super.initState();
    _initData();
    _refreshData();
    _startTimer();
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer();
  }

  void _initData() {
    _selectedIndex = widget.indexPrizePool;
    //
    _textFocusNode.addListener(() {
      if (_textFocusNode.hasFocus == false) {
        Decimal amount = _textController.text.decimal;
        Decimal singleMax = _selectedProductsItem?.singleMax?.decimal ?? 0.decimal;
        Decimal singleMin = _selectedProductsItem?.singleMin?.decimal ?? 0.decimal;
        if (amount > singleMax) {
          _textController.text = singleMax.toString();
        } else if (amount < singleMin) {
          _textController.text = singleMin.toString();
        }
        setState(() {
          _inputAmount = _textController.text.decimal;
        });
      }
      _updateBtnStatusAndErrorTips();
    });
  }

  void _updateSelectedProductsItem({MSXJCFinancialProductsItem? value}) {
    _textController.text = "";
    _inputAmount = 0.decimal;
    setState(() {
      _selectedProductsItem = value;
    });
    int seconds = MSXJCPledgeMineMath.getSeconds(
      productsItem: _selectedProductsItem,
    );
    setState(() {
      _seconds = seconds;
    });
    _startTimer();
    _updateBtnStatusAndErrorTips();
    // 更新持仓
    _getProductPosition();
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      setState(() {
        _seconds--;
      });
      if (_seconds <= 0) {
        _cancelTimer();
      }
    });
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // USDT奖池-新币挖矿
    String currency = _selectedProductsItem?.currency?.toUpperCase() ?? "";
    String title = context.l10n().currency_prize_pool.format([currency]);
    if (_productType == MSXJCFinanceProductType.POS_STAKING) {
      title = currency;
    }
    String currencyBase = _selectedProductsItem?.interestCurrency?.toUpperCase() ?? "--";
    String barTitle = title.isNullOrEmpty ? _productType.title(context) : "$currencyBase-$title ";

    List<Widget> rowChildren = [];

    if (barTitle.isNotNullOrEmpty) {
      rowChildren.add(appBarTitle(context: context, title: barTitle));
    }
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(
          titleWidget: Container(
            alignment: Alignment.center,
            constraints: BoxConstraints(
              maxWidth: kJCScreenUtil.screenWidth - (20 * 2 + 16 * 4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: rowChildren,
            ),
          ),
          actions: [
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const MSXFinanceFAQPage(
                            categoryType: MSXJCFinanceCategoryType.STAKING,
                          )),
                );
              },
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxFinanceQuestionMarkNew, noDark: true),
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcATop,
                  )),
            ),
          ],
        ),
        body: _getBody(),
      ),
    );
  }

  Widget _getBody() {
    if (_selectedProductsItem == null || _selectedProductsItem?.id == null) {
      return Container();
    }
    // 申购 币种
    String currency = _selectedProductsItem?.currency?.toUpperCase() ?? "";
    // 收益币种
    String interestCurrency = _selectedProductsItem?.interestCurrency?.toUpperCase() ?? "";
    // 申购币种精度，位数
    final precision =
        (_productType == MSXJCFinanceProductType.LAUNCH_POOL) ? (_selectedProductsItem?.currencyPrecision ?? 0) : 2;
    // 单笔最大
    String singleMax = _selectedProductsItem?.singleMax?.decimal.scaleString(digits: precision) ?? "0.0";
    singleMax = "$singleMax $currency";
    // 获取收益币种的精度
    final maxPrecision =
        _coinConfig.firstWhereOrNull((element) => element?.currency?.toUpperCase() == interestCurrency)?.maxPrecision ??
            0;
    // 当前币种兑换USDT的价格
    String productPrice = MSXJCPledgeMineMath.getInterestCurrencyPrice(
      productsItem: _selectedProductsItem,
      currencyConvertMap: _currencyConvertMap,
    ).formatString(digits: maxPrecision, mode: MSXRoundingMode.floor);
    productPrice = "$productPrice USDT";
    // 剩余可投
    Decimal surplusInvestment =
        MSXJCPledgeMineMath.surplusInvestment(personalPosition: _productPosition, productsItem: _selectedProductsItem);
    late String balanceNumText = context.l10n().infinite;
    if (surplusInvestment >= 0.decimal) {
      final value = surplusInvestment.scaleString(digits: precision);
      balanceNumText = "$value $currency";
    }
    List<MSXJCFinanceGeneralModel> limitItems = [
      // 单笔最大
      MSXJCFinanceGeneralModel(
        title: context.l10n().single_maximum,
        value: singleMax,
      ),
      // 剩余可投
      MSXJCFinanceGeneralModel(title: context.l10n().surplus_investment, value: balanceNumText, isShowInfo: true),
    ];
    final workStartTime =
        _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_selectedProductsItem?.workStartTime ?? 0));
    final workEndTime =
        _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_selectedProductsItem?.workEndTime ?? 0));

    List<MSXJCFinanceTimeAxisModel> launchPoolPeriodItems = [
      MSXJCFinanceTimeAxisModel(title: context.l10n().start_time, time: workStartTime),
      MSXJCFinanceTimeAxisModel(title: context.l10n().end_time, time: workEndTime),
    ];

    // 参考年会化
    double annualization = MSXJCPledgeMineMath.getAnnualization(
      productsItem: _selectedProductsItem,
      currencyConvertMap: _currencyConvertMap,
      addSubscribed: 0.decimal,
    );
    String annualizationStr = annualization.decimal.scaleString(digits: 2);
    annualizationStr = "$annualizationStr%";
    List<MSXJCReferenceIncomeModel> incomeItems = [
      // 参考年化
      MSXJCReferenceIncomeModel(
          title: context.l10n().reference_annualization,
          value: annualizationStr,
          isOnTapTitle: true,
          isTitleColor: false),
      // 收益模式 每日派息
      MSXJCReferenceIncomeModel(
          title: context.l10n().revenue_model,
          value: context.l10n().daily_dividend_distribution,
          isOnTapValue: true,
          valueColor: context.cvColors().textFirst),
    ];
    // 新币挖矿
    if (_productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      // 每日最小收益
      String dailyMinOutput = MSXJCPledgeMineMath.getDailyMinimumRevenue(
            productsItem: _selectedProductsItem,
            inputAmount: _inputAmount,
          ).toString().toDecimalString(scale: 8, mode: MSXRoundingMode.floor) ??
          "0";
      if (_textController.text.isEmpty) {
        dailyMinOutput = "--";
      }
      dailyMinOutput = "$dailyMinOutput $interestCurrency";
      incomeItems.add(
        // 每日最小收益
        MSXJCReferenceIncomeModel(title: context.l10n().daily_minimum_revenue, value: dailyMinOutput, isOnTapTitle: true),
      );
    }
    // POS质押
    else {
      String posEstimatedTotalRevenue = MSXJCPledgeMineMath.getPosEstimatedTotalRevenue(
        productsItem: _selectedProductsItem,
        inputAmount: _inputAmount,
      ).scaleString(digits: maxPrecision, mode: MSXRoundingMode.floor);
      posEstimatedTotalRevenue = "$posEstimatedTotalRevenue $interestCurrency";
      incomeItems.add(
        // 预计总收益
        MSXJCReferenceIncomeModel(
          title: context.l10n().estimated_total_revenue,
          value: posEstimatedTotalRevenue,
        ),
      );
    }

    /// 奖池 期限
    String leftTitle =
        _productType == MSXJCFinanceProductType.LAUNCH_POOL ? context.l10n().prize_pool : context.l10n().duration;

    /// 赚取 BLUR
    var rightTitle = context.l10n().earn_coin.format([_selectedProductsItem?.interestCurrency?.toUpperCase() ?? ""]);

    /// 奖池数据
    List<MSXJCFinancePrizePoolTopModel> prizePoolItems = [];
    final financialProducts = _productItem?.productCollections?.first.financialProducts ?? [];
    for (int index = 0; index < financialProducts.length; index++) {
      MSXJCFinancialProductsItem? item = financialProducts[index];
      final annualization = MSXJCPledgeMineMath.getAnnualization(
        productsItem: item,
        currencyConvertMap: _currencyConvertMap,
      );
      String annualizationStr = annualization.decimal.scaleString(digits: 2);
      annualizationStr = "$annualizationStr%";
      final title = _productType == MSXJCFinanceProductType.LAUNCH_POOL
          ? item.currency?.toUpperCase()
          : "${item.duration} ${context.l10n().day}";
      bool isCanBug = MSXJCPledgeMineMath.isCanBug(productsItem: item);
      final productStatus = MSXJCNewCoinMineType.fromValue(item.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
      prizePoolItems.add(MSXJCFinancePrizePoolTopModel(
        id: item.id,
        title: title,
        value: annualizationStr,
        isHot: item.systemTag?.toUpperCase() == "HOT",
        isSelected: _selectedProductsItem?.id == item.id,
        isDisabled: !isCanBug,
        disabledTips: productStatus == MSXJCNewCoinMineType.WARMING
            ? context.l10n().purchase_not_start_tips
            : context.l10n().sell_out_tips,
      ));
    }
    // 最低 1 USDT
    String singleMin = _selectedProductsItem?.singleMin ?? "0";
    singleMin = context.l10n().single_min.format([singleMin, currency]);
    // 可用余额
    String balanceText = "0 $currency";
    Decimal availableAmount = 0.decimal;
    if (_spotCoinAmountModel.assets != null && _spotCoinAmountModel.assets!.isNotEmpty) {
      availableAmount = _getAvailableAmount();
      balanceText = "$availableAmount $currency";
    }
    // 持仓数据
    String productPosition = "$_productPosition $currency";
    // 进度条 0/15,000 JC
    final subscribed = _selectedProductsItem?.subscribed?.toDouble() ?? 0;
    final totalQuota = _selectedProductsItem?.totalQuota?.toDouble() ?? 0.00001;
    String progressMainBarText = "$subscribed";
    String progressSubBarText = "/$totalQuota $currency";
    double progressBarValue = subscribed / totalQuota;
    //
    final logoUrl = _coinConfig
        .firstWhereOrNull(
            (element) => element?.currency?.toLowerCase() == _selectedProductsItem?.interestCurrency?.toLowerCase())
        ?.logo;

    return Stack(
      children: [
        SmartRefresher(
          controller: _refreshController,
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () async {
            await Future.delayed(const Duration(seconds: 1));
            _refreshController.refreshCompleted();
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: Column(
              children: [
                // 奖池 赚取 BLUR
                MSXJCFinancePrizePoolTopWidget(
                  leftTitle: leftTitle,
                  rightTitle: rightTitle,
                  items: prizePoolItems,
                  onTap: (model) {
                    final financialProducts = _productItem?.productCollections?.first.financialProducts ?? [];
                    int index = financialProducts.indexWhere((element) => element.id == model.id);
                    setState(() {
                      _selectedIndex = index;
                    });
                    // final item = financialProducts.firstWhereOrNull((element) => element.id == model.id);
                    _updateSelectedProductsItem(value: financialProducts[index]);
                  },
                ),
                // 奖池卡片
                _productType == MSXJCFinanceProductType.LAUNCH_POOL
                    ? MSXJCFinancePrizePoolCardWidget(
                        iconPath: logoUrl,
                        productsItem: _selectedProductsItem,
                        productPrice: productPrice,
                      )
                    : const SizedBox(),
                // 申购份额 申购金额
                MSXJCSubscriptionAmountWidget(
                  title: context.l10n().purchase_amount,
                  hintText: singleMin,
                  unitText: currency,
                  balanceText: balanceText,
                  positionText: productPosition,
                  rightTitle: context.l10n().supplement.format([currency]),
                  textController: _textController,
                  focusNode: _textFocusNode,
                  digits: _selectedProductsItem?.currencyPrecision,
                  errorTips: _errorTips,
                  titleValueOnTap: () {
                    // 补充USDT
                    addBalanceDialog(context, currency: currency);
                  },
                  rightBtnOnTap: () {
                    final maxValue = MSXJCPledgeMineMath.getMaxValue(
                      productsItem: _selectedProductsItem,
                      availableAmount: availableAmount,
                      surplusInvestment: surplusInvestment,
                      singleMaximum: _selectedProductsItem?.singleMax?.decimal ?? 0.decimal,
                    );
                    final text = maxValue.scaleString(
                        digits: _selectedProductsItem?.currencyPrecision ?? 0, mode: MSXRoundingMode.floor);
                    // 最大值
                    _textController.text = text;
                    setState(() {
                      _inputAmount = text.decimal;
                    });
                    _updateBtnStatusAndErrorTips();
                  },
                  onChanged: (value) {
                    Decimal amount = _textController.text.decimal;
                    setState(() {
                      _inputAmount = amount;
                    });
                    _updateBtnStatusAndErrorTips();
                  },
                  onTapBalanceInfo: () {
                    accountTips(context);
                  },
                ),
                // 数量限制
                MSXJCFinanceGeneralWidget(
                  title: context.l10n().count_limt,
                  items: limitItems,
                  infoTap: (model) {
                    surplusTnvestmentTips(context);
                  },
                ),
                // 挖矿期间
                _productType == MSXJCFinanceProductType.LAUNCH_POOL
                    ? MSXJCFinanceTimeAxisWidget(
                        title: context.l10n().during_mining,
                        items: launchPoolPeriodItems,
                      )
                    : const SizedBox(),
                // 当前申购
                _productType == MSXJCFinanceProductType.LAUNCH_POOL
                    ? MSXJCCurrentBugProgressWidget(
                        title: context.l10n().current_purchase,
                        value: progressBarValue,
                        bottomMainValue: progressMainBarText,
                        bottomSubValue: progressSubBarText,
                      )
                    : const SizedBox(),
                // 距挖矿开始
                _productType == MSXJCFinanceProductType.LAUNCH_POOL ? _countdownWidget() : const SizedBox(),
                // 参考收益
                MSXJCReferenceIncomeWidget(
                  title: context.l10n().reference_income,
                  items: incomeItems,
                  titleOnTap: (model) {
                    int index = incomeItems.indexWhere((element) => element == model);
                    if (index == 0) {
                      referenceAnnualizationTips(context);
                    } else if (index == 2) {
                      dailyMinimumRevenueTips(context);
                    }
                  },
                  valueOnTap: (model) {
                    int index = incomeItems.indexWhere((element) => element == model);
                    if (index == 1) {
                      dailyDividendDistributionTips(context);
                    }
                  },
                ),
                // 时间轴
                MSXJCFinanceTimeAxisWidget(
                  title: context.l10n().time_axis,
                  items: _productType == MSXJCFinanceProductType.LAUNCH_POOL
                      ? launchPoolTimeAxisItems()
                      : posStakingTimeAxisItems(),
                ),
                // 留一个间距
                SizedBox(
                  height: kJCScreenUtil.screenWidth / 2,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Consumer(
            builder: (context, ref, child) {
              final isSystemMaintain = ref.watch(isSystemMaintainProvider);
              return MSXJCFinanceBottomBtnWidget(
                isSelected: _isSelected,
                isLaunchPool: true,
                isEnable:
                    isSystemMaintain == true ? false : (_isEnable && _isOrdering == false),
                onTap: () {
                  // 判断是否为系统维护时间
                  if (ref.read(isSystemMaintainProvider) == true) {
                    systemMaintainTips(context);
                    return;
                  }
                  if (_isEnable && _isOrdering == false) {
                    _orderFinanceOrder();
                  }
                },
                valueChange: (value) {
                  setState(() {
                    _isSelected = value;
                  });
                  _updateBtnStatusAndErrorTips();
                },
              );
            },
          ),
        )
      ],
    );
  }

  // 距挖矿开始
  Widget _countdownWidget() {
    // 倒计时的title
    String countDownTitle = MSXJCPledgeMineMath.getCountDownTitle(context: context, productsItem: _selectedProductsItem);
    List<int> dhmsList = MSXJCPledgeMineMath.second2DHMS(_seconds);
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(countDownTitle,
              style: context.font14().copyWith(
                    color: context.cvColors().textThird,
                    fontWeight: FontWeight.w400,
                    height: 1,
                  ),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )),
          MSXJCCountdownWidget(values: dhmsList),
        ],
      ),
    );
  }

  /// 检查按钮的状态 更新错误提示
  void _updateBtnStatusAndErrorTips() {
    Decimal surplusInvestment =
        MSXJCPledgeMineMath.surplusInvestment(personalPosition: _productPosition, productsItem: _selectedProductsItem);
    if (_inputAmount > surplusInvestment && surplusInvestment >= 0.decimal ||
        _inputAmount == surplusInvestment && surplusInvestment == 0.decimal) {
      // 剩余可投金额 0 BTC
      setState(() {
        _errorTips = context
            .l10n()
            .surplus_investment_format
            .format(["$surplusInvestment ${_selectedProductsItem?.currency?.toUpperCase()}"]);
        _isEnable = false;
      });
      return;
    }
    if (_inputAmount == 0.decimal) {
      setState(() {
        _errorTips = "";
        _isEnable = false;
      });
      return;
    }
    final availableAmount = _getAvailableAmount();
    if (_inputAmount > availableAmount) {
      // 可用余额不足
      setState(() {
        _errorTips = context.l10n().insufficient_balance;
        _isEnable = false;
      });
      return;
    }
    Decimal singleMin = _selectedProductsItem?.singleMin?.decimal ?? 0.decimal;
    if (_inputAmount < singleMin) {
      // 最低申购金额 1 USDT
      setState(() {
        _errorTips = context
            .l10n()
            .finance_single_min_tips
            .format(["$singleMin ${_selectedProductsItem?.currency?.toUpperCase()}"]);
        _isEnable = false;
      });
      return;
    }
    Decimal singleMax = _selectedProductsItem?.singleMax?.decimal ?? 0.decimal;
    if (_inputAmount > singleMax) {
      // 最高申购金额 5 ETH
      setState(() {
        _errorTips =
            context.l10n().exceed_single_max.format(["$singleMax ${_selectedProductsItem?.currency?.toUpperCase()}"]);
        _isEnable = false;
      });
      return;
    }

    // 没有选$1JC$2
    if (_isSelected == false) {
      setState(() {
        _errorTips = "";
        _isEnable = false;
      });
      return;
    }
    // 检查一下是否已经售罄
    final subscribed = _selectedProductsItem?.subscribed?.toDouble() ?? 0;
    final totalQuota = _selectedProductsItem?.totalQuota?.toDouble() ?? 1;
    final progressBarValue = subscribed / totalQuota;
    if (progressBarValue == 1) {
      setState(() {
        _errorTips = "";
        _isEnable = false;
      });
      return;
    }
    bool isCanBug = MSXJCPledgeMineMath.isCanBug(productsItem: _selectedProductsItem);
    if (isCanBug == false) {
      setState(() {
        _errorTips = "";
        _isEnable = false;
      });
      return;
    }
    setState(() {
      _errorTips = "";
      _isEnable = true;
    });
  }

  // 时间均展示为本地时间，
  // 申购时间为当前时刻，
  // 起息时间下一个UTC O点，
  // 派息时间为起息时间+24小时（换算时分秒），
  // 到期时间为起息时间＋D （D为产品期限，换算时分秒），
  // 到账时间为到期时间＋4小时（换算时分秒〉，
  // 所有时间均换算为本地时间显示
  List<MSXJCFinanceTimeAxisModel> posStakingTimeAxisItems() {
    // 设置时间为第二天UTC 0点
    DateTime tomorrowAt0AM = MSXDateTimeExt.utcTomorrowAt0AM().toLocal();

    // List<String> values = ["申购时间", "起息时间", "派息时间", "到期时间", "到账时间"];
    // 起息时间
    final valueStartingTime = _defaultDft.format(tomorrowAt0AM);
    // 派息时间
    final dividendPayoutTime = _defaultDft.format(tomorrowAt0AM.add(const Duration(days: 1)));
    // 到期时间
    final duration = _selectedProductsItem?.duration ?? 0;
    final expiryTime = _defaultDft.format(tomorrowAt0AM.add(Duration(days: duration.toInt())));
    // 到账时间
    final financeGotTime = _defaultDft.format(tomorrowAt0AM.add(Duration(days: duration.toInt(), hours: 4)));

    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      MSXJCFinanceTimeAxisModel(title: context.l10n().value_starting_time, time: valueStartingTime),
      MSXJCFinanceTimeAxisModel(title: context.l10n().dividend_payout_time, time: dividendPayoutTime),
      MSXJCFinanceTimeAxisModel(title: context.l10n().expiry_time, time: expiryTime),
      MSXJCFinanceTimeAxisModel(title: context.l10n().finance_got_time, time: financeGotTime),
    ];
    return timeAxisItems;
  }

  // 新币挖矿
  List<MSXJCFinanceTimeAxisModel> launchPoolTimeAxisItems() {
    // List<String> values = ["申购时间", "起息时间", "派息时间", "到期时间", "到账时间"];
    // 起息时间
    int workStartTime = 0;
    if (_selectedProductsItem?.workStartTime != null) {
      workStartTime = (_selectedProductsItem?.workStartTime ?? 0);
    }
    String valueStartingTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(workStartTime));

    // 派息时间
    int dividendPayout = 0;
    if (_selectedProductsItem?.workStartTime != null) {
      dividendPayout = (_selectedProductsItem?.workStartTime ?? 0) + 86400000;
    }
    String dividendPayoutTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(dividendPayout));

    final financeProductStatus =
        MSXJCNewCoinMineType.fromValue(_selectedProductsItem?.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    if (financeProductStatus == MSXJCNewCoinMineType.ONGOING || financeProductStatus == MSXJCNewCoinMineType.MINING) {
      // 获取当前时间
      DateTime now = DateTime.now().toUtc();
      // 设置时间为UTC 0点
      DateTime tomorrowAt0AM = DateTime.utc(now.year, now.month, now.day, 0, 0, 0).toLocal();
      // 起息时间
      valueStartingTime = _defaultDft.format(tomorrowAt0AM.add(const Duration(days: 1)));
      // 派息时间
      dividendPayoutTime = _defaultDft.format(tomorrowAt0AM.add(const Duration(days: 2)));
    }
    // 到期时间
    int expirationDate = (_selectedProductsItem?.workEndTime ?? 0) + 1 * 86400000;
    final expiryTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(expirationDate));
    // 到账时间
    int financeGot = 0;
    if (_selectedProductsItem?.workEndTime != null) {
      financeGot = (_selectedProductsItem?.workEndTime ?? 0) + 14400000 + 1 * 86400000;
    }
    final financeGotTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(financeGot));
    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      MSXJCFinanceTimeAxisModel(title: context.l10n().value_starting_time, time: valueStartingTime),
      MSXJCFinanceTimeAxisModel(title: context.l10n().dividend_payout_time, time: dividendPayoutTime),
      MSXJCFinanceTimeAxisModel(title: context.l10n().expiry_time, time: expiryTime),
      MSXJCFinanceTimeAxisModel(title: context.l10n().finance_got_time, time: financeGotTime),
    ];
    return timeAxisItems;
  }

  int getMaxAnnualizationIndex({MSXJCFinanceProductItem? productItem}) {
    List<MSXJCFinancialProductsItem>? financialProducts = productItem?.productCollections?.first.financialProducts;
    if (productItem == null || financialProducts == null) {
      return 0;
    }
    if (financialProducts.length == 1) {
      return 0;
    }
    int maxIndex = -1;
    for (int index = 0; index < financialProducts.length; index++) {
      final productsItem = financialProducts[index];
      // final subscribed = productsItem.subscribed?.toDouble() ?? 0;
      // final totalQuota = productsItem.totalQuota?.toDouble() ?? 1;
      // final progressBarValue = subscribed / totalQuota;
      bool isCanBug = MSXJCPledgeMineMath.isCanBug(productsItem: productsItem);
      if (maxIndex == -1) {
        if (isCanBug) {
          maxIndex = index;
        }
      } else {
        final annualizationLast = financialProducts[maxIndex].apyList?.first?.annualized?.toDouble() ?? 0;
        final annualizationCurrent = productsItem.apyList?.first?.annualized?.toDouble() ?? 0;
        if (annualizationCurrent > annualizationLast) {
          if (isCanBug) {
            maxIndex = index;
          }
        }
      }
    }
    return maxIndex < 0 ? 0 : maxIndex;
  }

  //MARK: ---------- 网络请求的 ----------
  void _refreshData({bool isReSet = true}) {
    List<Future> futures = [
      _getCoinAmount(),
      _getProductPosition(),
      _getCurrencyConvert(),
      _spotCoinList(),
      _getFinanceProductById(isReSet: isReSet),
    ];

    Future.wait(futures).whenComplete(() {
      setState(() {});
    });
  }

  // 可用余额
  Future<void> _getCoinAmount() async {
    List<String>? coinName = [];
    _repository.getCoinAmount(coinName: coinName).then((value) {
      setState(() {
        _spotCoinAmountModel = value!;
      });
    });
  }

  // 持仓数据
  Future<void> _getProductPosition() async {
    int productId = _selectedProductsItem!.id ?? 0;
    _repository.getProductPosition(productId: productId).then((value) {
      setState(() {
        _productPosition = value;
      });
    });
  }

  // 根据产品ID获取理财产品的信息
  Future<void> _getFinanceProductById({bool isReSet = true}) async {
    if (widget.financeProductType.isNullOrEmpty) {
      return;
    }
    final financeProductType = MSXJCFinanceProductType.fromValue(widget.financeProductType);
    _repository
        .getFinanceProductById(
      categories: MSXJCFinanceCategoryType.STAKING,
      financeProductType: financeProductType,
      groupId: (financeProductType == MSXJCFinanceProductType.LAUNCH_POOL) ? widget.groupId : null,
      currency: financeProductType == MSXJCFinanceProductType.POS_STAKING ? widget.currency : null,
    )
        .then((value) {
      if (value == null) {
        // context.replace(MSXFinanceRouters.financeOverviewPage);
        context.replace(MSXFinanceRouters.financeOverviewPageNew);
        return;
      }
      setState(() {
        _productItem = value;
      });
      final List<MSXJCFinancialProductsItem> financialProducts =
          _productItem?.productCollections?.first.financialProducts ?? [];
      if (financialProducts.isEmpty) {
        context.replace(MSXFinanceRouters.financeOverviewPageNew);
        return;
      }
      late int? productId = widget.productId?.toIntOrNull();
      final selectedProductId = _selectedProductsItem?.id;
      late MSXJCFinancialProductsItem? productsItem;
      if (isReSet && selectedProductId == null) {
        if (productId != null) {
          final index = financialProducts.indexWhere((element) => element.id == productId);
          if (index >= 0) {
            productsItem = financialProducts[index];
            _productItem?.productCollections?.first.financialProducts = [productsItem];
            _selectedIndex = 0;
          } else {
            _selectedIndex = -1;
          }
        } else {
          int maxIndex = _selectedIndex;
          if (financeProductType == MSXJCFinanceProductType.POS_STAKING) {
            maxIndex = getMaxAnnualizationIndex(productItem: value);
          }
          productsItem = financialProducts[maxIndex];
        }
      } else {
        final index = financialProducts.indexWhere((element) => element.id == selectedProductId);
        if (index >= 0) {
          productsItem = financialProducts[index];
          _selectedIndex = index;
        } else {
          _selectedIndex = -1;
        }
      }

      // 产品未找到（后台隐藏产品或其他原因），跳转到理财总览
      if (_selectedIndex == -1) {
        // context.replace(MSXFinanceRouters.financeOverviewPage);
        context.replace(MSXFinanceRouters.financeOverviewPageNew);
        return;
      }
      _updateSelectedProductsItem(value: productsItem);
    });
  }

  // 获取所有币种折算价格
  Future<void> _getCurrencyConvert() async {
    MSXFinanceRepository().getCurrencyConvert().then((value) {
      setState(() {
        _currencyConvertMap = value;
      });
    });
  }

  /// 获取币种的配置列表
  Future<void> _spotCoinList() async {
    MSXWalletRepository().getSpotCoinList(null).then((value) {
      if (value != null && value.isNotEmpty) {
        setState(() {
          _coinConfig = value;
        });
      }
    });
  }

  void _orderFinanceOrder() {
    if (_selectedProductsItem == null) {
      return;
    }
    if (_inputAmount == 0.decimal) {
      return;
    }
    if (_isSelected == false) {
      return;
    }
    final availableAmount = _getAvailableAmount();
    if (_inputAmount > availableAmount) {
      // 可用余额不足
      XCMToast.error(context.l10n().insufficient_balance);
      return;
    }
    Decimal singleMax = _selectedProductsItem?.singleMax?.decimal ?? 0.decimal;
    if (_inputAmount > singleMax) {
      // 最高申购金额 5 ETH
      XCMToast.error(
          context.l10n().exceed_single_max.format(["$singleMax ${_selectedProductsItem?.currency?.toUpperCase()}"]));
      return;
    }
    Decimal surplusInvestment =
        MSXJCPledgeMineMath.surplusInvestment(personalPosition: _productPosition, productsItem: _selectedProductsItem);
    if (_inputAmount > surplusInvestment && surplusInvestment >= 0.decimal) {
      // 剩余可投金额 0 BTC
      XCMToast.error(context
          .l10n()
          .surplus_investment_format
          .format(["$surplusInvestment ${_selectedProductsItem?.currency?.toUpperCase()}"]));
      return;
    }
    if (_isOrdering) {
      return;
    }
    setState(() {
      _isOrdering = true;
    });
    _repository
        .orderFinanceOrder(
            productId: _selectedProductsItem?.id ?? 0,
            amount: _inputAmount,
            currency: _selectedProductsItem?.currency ?? "")
        .then((value) {
      _refreshData(isReSet: false);
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => MSXJCFinanceBuySuccessPage(
                  amount: _inputAmount,
                  productsItem: _selectedProductsItem!,
                  onTapBuy: () {
                    _textController.text = "";
                    _updateBtnStatusAndErrorTips();
                  },
                )),
      );
    }).catchError((error) {
      XCMToast.error(error.toString());
    }).whenComplete(() {
      if (mounted) {
        setState(() {
          _isOrdering = false;
        });
      } else {
        _isOrdering = false;
      }
    });
  }

  Decimal _getAvailableAmount() {
    if (_spotCoinAmountModel.assets == null) {
      return 0.decimal;
    }
    if (_spotCoinAmountModel.assets!.isEmpty) {
      return 0.decimal;
    }
    // 申购 币种
    String? currency = _selectedProductsItem?.currency;
    if (currency == null) {
      return 0.decimal;
    }
    for (int index = 0; index < _spotCoinAmountModel.assets!.length; index++) {
      final MSXAsset asset = _spotCoinAmountModel.assets![index];
      if (asset.currency!.toLowerCase() == currency.toLowerCase()) {
        return asset.availableAmount?.decimal ?? 0.decimal;
      }
    }
    return 0.decimal;
  }
}
