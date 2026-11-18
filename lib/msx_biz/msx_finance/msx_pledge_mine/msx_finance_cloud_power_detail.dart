import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:async';

import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_basic_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_current_bug_progress_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_finance_general_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_time_axis_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_reference_income_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_subscription_amount_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';

import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_system_maintain_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_bottom_btn_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_cloud_power_card_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_smh_detail_tips.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_finance_buy_success_page.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFinanceCloudPowerDetailPage extends StatefulWidget {
  const MSXJCFinanceCloudPowerDetailPage({
    super.key,
    required this.productId,
    required this.productType,
  });

  ///
  final int productId;
  //
  final String productType;

  @override
  State<MSXJCFinanceCloudPowerDetailPage> createState() => MSX_JCFinanceCloudPowerDetailPageState();
}

class MSX_JCFinanceCloudPowerDetailPageState extends State<MSXJCFinanceCloudPowerDetailPage> {
  //
  late Map? _currencyConvertMap = {};
  //
  late int _productId = 0;
  //
  late MSXJCFinancialProductsItem? _productsItem = MSXJCFinancialProductsItem();
  // 可用余额
  late MSXSpotCoinAmountModel _spotCoinAmountModel = MSXSpotCoinAmountModel();
  //
  final _refreshController = RefreshController(initialRefresh: false);
  // 申购份额
  final _textController = TextEditingController();
  // 申购份额
  final _textFocusNode = FocusNode();
  // 质押数量
  final _amountTextController = TextEditingController();
  //
  final _repository = MSXFinanceRepository();
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');
  //
  late List<MSXCurrencyConfig?> _coinConfig = [];
  //
  late String _headerTitle = "";
  //
  late String _singleMin = "";
  /// 底部按钮是否可以点击
  late bool _isEnable = false;
  /// 是否选择了隐私协议
  late bool _isSelected = false;
  // 持仓的数据
  late Decimal _productPosition = 0.decimal;
  // 申购份额下面的可用余额
  late String _balanceText = "";
  // 可用余额
  late Decimal _currencyAvailableAmount = 0.decimal;
  // 质押数量下面的可用余额
  late String _stakingCountBalanceText = "";
  // 支付金额
  late Decimal _paymentAmount = 0.decimal;
  //
  late String _dailyRevenue = "";
  /// 定时器
  Timer? _timer;
  /// 倒计时的总时间
  late int _seconds = 0;
  /// 输入价格
  late Decimal _inputAmount = 0.decimal;
  // 输入框的错误提示
  late String _errorTips = "";
  //
  late String? _iconPath = "";
  // 剩余可投
  late Decimal _surplusInvestment = 0.decimal;
  // 剩余可投：0 分
  late String  _balanceNumText = "";
  //
  late MSXJCFinanceProductType _productType = MSXJCFinanceProductType.HASH_RATE;
  // 是否显示SMH底部的提示框
  // late bool _isShowDetailTips = false;
  //
  late MSXJCNewCoinMineType _financeProductStatus = MSXJCNewCoinMineType.NONE;

  @override
  void initState() {
    super.initState();
    _initData();
    _refreshData();
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer();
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

  void _updateProductsItem({MSXJCFinancialProductsItem? item}) {
    setState(() {
      _productsItem = item;
      _productId = item?.id ?? 0;
    });
    late int seconds = 0;
    final productType = MSXJCFinanceProductType.fromValue(_productsItem?.productType) ?? MSXJCFinanceProductType.HASH_RATE;
    if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      seconds = MSXJCPledgeMineMath.getEraSeconds(
        productsItem: _productsItem,
      );
    } else {
      seconds = MSXJCPledgeMineMath.getSeconds(
        productsItem: _productsItem,
      );
    }
    setState(() {
      _seconds = seconds;
    });
    _startTimer();
    _updateBtnStatusAndErrorTips();
  }

  void _initData() {
    _productId = widget.productId;
    //
    _textFocusNode.addListener(() {
      if (_textFocusNode.hasFocus == false) {
        Decimal amount = _textController.text.decimal;
        Decimal singleMax = _productsItem?.singleMax?.decimal ?? 0.decimal;
        Decimal singleMin = _productsItem?.singleMin?.decimal ?? 0.decimal;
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

  void _initBuildData() {
    final productId = _productsItem?.id ?? 0;
    if (productId == 0) {
      return;
    }
    //
    final productType = MSXJCFinanceProductType.fromValue(_productsItem?.productType) ?? MSXJCFinanceProductType.HASH_RATE;
    //
    final financeProductStatus = MSXJCNewCoinMineType.fromValue(_productsItem?.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    //
    final logoUrl = _coinConfig.firstWhereOrNull((element) => element?.currency?.toLowerCase() == _productsItem?.interestCurrency?.toLowerCase())?.logo;
    // 申购币种
    final currency = _productsItem?.currency?.toUpperCase() ?? "";
    // 质押 币种
    String stakingCurrency = _productsItem?.stakingCurrency?.toUpperCase() ?? "";
    // 申购精度
    int currencyPrecision = _productsItem?.currencyPrecision ?? 0;
    //
    String lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    String languageName = _productsItem?.productNames?.firstWhereOrNull((element) => element?.language == lang)?.name ?? "";
    if (languageName.isEmpty) {
      languageName = _productsItem?.productNames?.first?.name ?? "";
    }
    // final headerTitle = context.l10n().node_power_param.format([languageName]);
    //
    String productPrice = _productsItem?.productPrice?.decimal.formatString(digits: currencyPrecision) ?? "";
    productPrice = "$productPrice $currency";
    // 最低 1 USDT
    String singleMin = _productsItem?.singleMin ?? "0";
    singleMin = context.l10n().single_min.format([singleMin, context.l10n().piece]);
    // 申购份额下面的可用余额
    String balanceText = "0 $currency";
    Decimal currencyAvailableAmount = 0.decimal;
    if (_spotCoinAmountModel.assets != null &&
        _spotCoinAmountModel.assets!.isNotEmpty) {
      currencyAvailableAmount = _getAvailableAmount(currency: currency);
      balanceText = "$currencyAvailableAmount $currency";
    }
    // 质押数量下面的可用余额
    String stakingCountBalanceText = "0 $stakingCurrency";
    Decimal availableAmount = 0.decimal;
    if (_spotCoinAmountModel.assets != null &&
        _spotCoinAmountModel.assets!.isNotEmpty) {
      availableAmount = _getAvailableAmount(currency: stakingCurrency);
      stakingCountBalanceText = "$availableAmount $stakingCurrency";
    }
    // 剩余可投
    Decimal surplusInvestment = MSXJCPledgeMineMath.surplusInvestment(
        personalPosition: _productPosition,
        productsItem: _productsItem
    );
    String surplusInvestmentStr = context.l10n().infinite;
    if (surplusInvestment >= 0.decimal) {
      surplusInvestmentStr = surplusInvestment.toString();
    }
    final balanceNumText = "$surplusInvestmentStr ${context.l10n().piece}";
    // 支付金额
    // 每日收益
    _textFieldValueChange();
    //
    // bool isShowDetailTips = false;
    // if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
    //   int cycle = _productsItem?.cycle?.toInt() ?? 0;
    //   int index = MSXJCPledgeMineMath.epochIndex(productsItem: _productsItem);
    //   if (index >= 0) {
    //     DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(_productsItem?.workStartTime ?? 0);
    //     DateTime endDateTime = dateTime.add(Duration(days: (index + 1) * cycle));
    //     final endTime = _defaultDft.format(endDateTime);
    //     // 获取当前时间
    //     DateTime nowDateTime = DateTime.now().toUtc();
    //     // 计算时间差
    //     Duration difference = endDateTime.difference(nowDateTime);
    //     // 判断是否超过3天
    //     isShowDetailTips = difference.inDays > 3;
    //   }
    // }

    setState(() {
      _productType = productType;
      _financeProductStatus = financeProductStatus;
      _surplusInvestment = surplusInvestment;
      _balanceNumText = balanceNumText;
      _iconPath = logoUrl;
      _headerTitle = languageName;
      _singleMin = singleMin;
      _balanceText = balanceText;
      _currencyAvailableAmount = currencyAvailableAmount;
      _stakingCountBalanceText = stakingCountBalanceText;
      // _isShowDetailTips = isShowDetailTips;
    });
  }

  /// 更新每日收益、支付金额
  void _textFieldValueChange() {
    // 申购份额
    double subscribeNum = 0.0;
    if (_textController.text.isNotEmpty) {
      subscribeNum = _textController.text.toDouble();
    }
    // 申购 币种
    final interestCurrency = _productsItem?.interestCurrency?.toUpperCase() ?? "";
    // 支付金额
    Decimal paymentAmount = MSXJCPledgeMineMath.getPaymentAmount(
      productsItem: _productsItem,
      subscribeNum: subscribeNum,
    );
    // 每日收益
    final maxPrecision = _coinConfig.firstWhereOrNull((element) => element?.currency?.toUpperCase() == interestCurrency)?.maxPrecision ?? 0;
    String dailyRevenue = MSXJCPledgeMineMath.getDailyRevenue(
      productsItem: _productsItem,
      subscribeNum: subscribeNum,
      digits: maxPrecision,
    );
    // 质押数量
    // 申购该产品需要质押JC，质押比例为50%，质押数量=申购份额*质押比例
    // 质押数量在产品到期后会返还到您的现货账户
    Decimal stakingCountDecimal = subscribeNum.decimal * (_productsItem?.stakingPercent?.decimal ?? 0.decimal);
    stakingCountDecimal = (stakingCountDecimal.toDouble() / 100).decimal;
    _amountTextController.text = stakingCountDecimal.toString();

    setState(() {
      _paymentAmount = paymentAmount;
      _dailyRevenue = dailyRevenue;
    });
  }

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    List<Widget> rowChildren = [];
    if (_iconPath.isNotNullOrEmpty) {
      rowChildren.add(
          SizedBox(
            width: 20,
            height: 20,
            child: MSXJCNetWorkImage(
              _iconPath ?? "",
              isCircle: true,
              fit: BoxFit.fill,
            ),
          )
      );
      rowChildren.add(
          const SizedBox(
            width: 4,
          )
      );
    }
    if (_headerTitle.isNotNullOrEmpty) {
      rowChildren.add(
          appBarTitle(context: context, title: _headerTitle)
      );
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
        appBar: MSXJCAppBar(
          titleWidget: Container(
            alignment: Alignment.center,
            constraints: BoxConstraints(
                maxWidth: kJCScreenUtil.screenWidth - (20 * 2 + 16 * 4)
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: rowChildren,
            ),
          ),
          actions: [
            InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MSXPerformancePageRoute(
                      builder: (context) => const MSXFinanceFAQPage(
                        categoryType: MSXJCFinanceCategoryType.HASH_RATE,
                      )
                  ),
                );
              },
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWalletsRechargeQuestion),
                width: 20,
                height: 20,
              ),
            ),
          ],
        ),
        body: _getBody(),
      ),
    );
  }

  Widget _getBody() {
    if (_productsItem == null ||
        _productsItem?.id == null) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().no_data,
        isCenter: true,
      );
    }
    // 申购 币种
    String currency = _productsItem?.currency?.toUpperCase() ?? "";
    // 质押 币种
    String stakingCurrency = _productsItem?.stakingCurrency?.toUpperCase() ?? "";
    // 单笔最大
    String singleMax = _productsItem?.singleMax?.decimal.scaleString(digits: 0) ?? "0";
    singleMax = "$singleMax ${context.l10n().piece}";
    // 数量限制
    List<MSXJCFinanceGeneralModel> limitItems = [
      // 单笔最大
      MSXJCFinanceGeneralModel(
        title: context.l10n().single_maximum,
        value: singleMax,
      ),
      // 剩余可投
      MSXJCFinanceGeneralModel(
          title: context.l10n().surplus_investment,
          value: _balanceNumText,
          isShowInfo: true
      ),
    ];
    // 期限，单位是天
    int duration = _productsItem?.duration ?? 0;
    List<MSXJCFinanceGeneralModel> periodItems = [];
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      int cycle = _productsItem?.cycle?.toInt() ?? 0;
      int index = MSXJCPledgeMineMath.epochIndex(productsItem: _productsItem);
      DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(_productsItem?.workStartTime ?? 0);
      DateTime startDateTime = dateTime.add(Duration(days: index * cycle));
      DateTime endDateTime = startDateTime.add(Duration(days: cycle));
      final startTime = _defaultDft.format(startDateTime);
      final endTime = _defaultDft.format(endDateTime);

      if (index >= 0) {
        periodItems = [
          // 开始时间
          MSXJCFinanceGeneralModel(
              title: context.l10n().start_time,
              value: startTime
          ),
          // 结束时间
          MSXJCFinanceGeneralModel(
              title: context.l10n().end_time,
              value: endTime
          ),
        ];
      }
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT){
      // 挖矿期间
      String workStartTime = "--";
      String workEndTime = "--";
      if (_financeProductStatus == MSXJCNewCoinMineType.MINING) {
        DateTime now = DateTime.now();
        DateTime tomorrow = now.add(const Duration(days: 1));
        // 设置时间为UTC 0点
        DateTime tomorrowAt0AM = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0).toLocal();
        workStartTime = _defaultDft.format(tomorrowAt0AM);
        // 期限
        final duration = _productsItem?.duration ?? 0;
        if (duration > 0) {
          DateTime workEndDateTime = tomorrowAt0AM.add(Duration(days: duration));
          workEndTime = _defaultDft.format(workEndDateTime);
        } else {
          workEndTime = context.l10n().rate_persistent;
        }
      } else {
        workStartTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_productsItem?.workStartTime ?? 0));
        workEndTime = context.l10n().rate_persistent;
        if (duration > 0) {
          workEndTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_productsItem?.workEndTime ?? 0));
        }
      }

      periodItems = [
        // 开始时间
        MSXJCFinanceGeneralModel(
            title: context.l10n().start_time,
            value: workStartTime
        ),
        // 结束时间
        MSXJCFinanceGeneralModel(
            title: context.l10n().end_time,
            value: workEndTime
        ),
      ];
    }
    // 参考收益
    List<MSXJCReferenceIncomeModel> incomeItems = [
      // 收益模式 每日派息
      MSXJCReferenceIncomeModel(
          title: context.l10n().revenue_model,
          value: context.l10n().daily_dividend_distribution,
          isOnTapValue: true,
          valueColor: context.cvColors().textFirst
      ),
      // 每日收益
      MSXJCReferenceIncomeModel(
          title: context.l10n().daily_revenue,
          value: _dailyRevenue,
          isOnTapTitle: true,
      ),
    ];

    // List<String> values = ["申购时间", "起息时间", "派息时间", "到期时间"];
    // 起息时间
    final valueStartingTime = MSXJCPledgeMineMath.valueStartingTime(
        productsItem: _productsItem,
        dateFormat: _defaultDft
    );
    // 派息时间
    final dividendPayoutTime = MSXJCPledgeMineMath.dividendPayoutTime(
        productsItem: _productsItem,
        dateFormat: _defaultDft
    );
    // 到期时间
    final expiryTime = MSXJCPledgeMineMath.expiryTime(
        productsItem: _productsItem,
        dateFormat: _defaultDft
    );
    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      // 申购时间
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().reference_time,
          time: context.l10n().now
      ),
      // 起息时间
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().value_starting_time,
          time: valueStartingTime
      ),
      // 派息时间
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().dividend_payout_time,
          time: dividendPayoutTime
      ),
    ];
    if (_productType == MSXJCFinanceProductType.HASH_RATE) {
      timeAxisItems.add(
        // 到期时间
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().expiry_time,
            time: expiryTime
        ),
      );
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      if (duration > 0) {
        timeAxisItems.add(
          // 到期时间
          MSXJCFinanceTimeAxisModel(
              title: context.l10n().expiry_time,
              time: expiryTime
          ),
        );
      }
    } else if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      // 没有到期时间
    }
    //
    Decimal subscribedDecimal = _productsItem?.subscribed?.decimal ?? 0.decimal;
    Decimal totalQuotaDecimal = _productsItem?.totalQuota?.decimal ?? 0.00000001.decimal;
    double progressValue = subscribedDecimal.toDouble() / totalQuotaDecimal.toDouble();
    String bottomValue = "$subscribedDecimal/$totalQuotaDecimal ${context.l10n().piece}";
    return Stack(
      children: [
        SmartRefresher(
          controller: _refreshController,
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () async {
            _refreshData();
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: Column(
              children: [
                // 项目 赚取 SWARM
                MSXJCFinanceCloudPowerCardWidget(
                  iconPath: _iconPath ?? "",
                  productsItem: _productsItem,
                  currencyConvertMap: _currencyConvertMap,
                  coinConfig: _coinConfig,
                ),
                // 申购份额
                MSXJCSubscriptionAmountWidget(
                  title: context.l10n().reference_share,
                  hintText: _singleMin,
                  unitText: context.l10n().piece,
                  balanceText: _balanceText,
                  positionText: "$_productPosition ${context.l10n().piece}",
                  rightTitle: context.l10n().supplement.format([currency]),
                  textController: _textController,
                  focusNode: _textFocusNode,
                  errorTips: _errorTips,
                  digits: 0,
                  titleValueOnTap: () {
                    // 补充USDT
                    addBalanceDialog(context, currency: currency);
                  },
                  rightBtnOnTap: () {
                    final maxValue = MSXJCPledgeMineMath.getMaxValue(
                      productsItem: _productsItem,
                      availableAmount: _currencyAvailableAmount,
                      surplusInvestment: _surplusInvestment,
                      singleMaximum: _productsItem?.singleMax?.decimal ?? 0.decimal,
                    );
                    String text = "0";
                    if (maxValue > 0.decimal) {
                      text = maxValue.scaleString(digits: 0, mode: MSXRoundingMode.floor);
                    }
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
                    _textFieldValueChange();
                    _updateBtnStatusAndErrorTips();
                  },
                  onTapBalanceInfo: () {
                    accountTips(context);
                  },
                ),
                // 支付金额
                const SizedBox(
                  height: 24,
                ),
                rowTwoTitleWidget(
                    context: context,
                    leftTitle: context.l10n().payment_amount,
                    rightTitle: "$_paymentAmount $currency",
                    rightTitleStyle: context.h3().copyWith(
                      color: context.cvColors().main,
                      fontWeight: FontWeight.w500,
                      height: 1,
                    ),
                    onTapTitle: () {
                      paymentAmountTips(context);
                    }
                ),
                // 质押数量
                if (_productsItem?.enableStaking == true)
                  MSXJCSubscriptionAmountWidget(
                      title: context.l10n().finance_staking_quantity,
                      hintText: context.l10n().count,
                      balanceText: _stakingCountBalanceText,
                      unitText: stakingCurrency,
                      textController: _amountTextController,
                      enabled: false,
                      onTapTitleInfo: () {
                        stakingTips(context,
                            stakingCurrency: stakingCurrency,
                            stakingPercent: _productsItem?.stakingPercent ?? ""
                        );
                      }) else const SizedBox(),
                // 数量限制
                MSXJCFinanceGeneralWidget(
                  title: context.l10n().count_limt,
                  items: limitItems,
                  infoTap: (model) {
                    surplusTnvestmentTips(context);
                  },
                ),
                periodItems.isNotEmpty ? (_productType == MSXJCFinanceProductType.RATE_CYCLICAL ? MSXJCFinanceGeneralWidget(
                  // 当前纪元
                  title: context.l10n().current_era,
                  items: periodItems,
                ) : MSXJCFinanceGeneralWidget(
                  // 挖矿期间
                  title: context.l10n().during_mining,
                  items: periodItems,
                )) : const SizedBox(),
                // 当前申购
                MSXJCCurrentBugProgressWidget(
                  title: context.l10n().current_purchase,
                  value: progressValue,
                  bottomValue: bottomValue,
                ),
                // 距挖矿开始 距下个纪元申购结束
                _countdownWidget(),
                // 参考收益
                MSXJCReferenceIncomeWidget(
                  title: context.l10n().reference_income,
                  items: incomeItems,
                  titleOnTap: (model){
                    dailyRevenueTips(context);
                  },
                  valueOnTap: (model) {
                    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
                      smhDailyDividendDistributionTips(context);
                    } else {
                      dailyDividendDistributionTips(context);
                    }
                  },
                ),
                // 时间轴
                MSXJCFinanceTimeAxisWidget(
                  title: context.l10n().time_axis,
                  items: timeAxisItems,
                ),
                //
                // _isShowDetailTips ? const MSXJCSMHDetailTipsView() : const SizedBox(),
                const MSXJCSMHDetailTipsView(),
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
                isEnable: isSystemMaintain == true ? false : _isEnable,
                onTap: () {
                  // 判断是否为系统维护时间
                  if (ref.read(isSystemMaintainProvider) == true) {
                    systemMaintainTips(context);
                    return;
                  }
                  if (_isEnable) {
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

  // 距挖矿开始 距下个纪元申购结束
  Widget _countdownWidget() {
    int duration = _productsItem?.duration ?? 0;
    String leftTitle = context.l10n().from_start_mining;
    if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      leftTitle = context.l10n().from_start_mining;
      if (_financeProductStatus == MSXJCNewCoinMineType.MINING) {
        // 挖矿中去掉距挖矿开始倒计时
        return const SizedBox();
      }
      if (_financeProductStatus != MSXJCNewCoinMineType.SUBSCRIBING &&
          duration <= 0) {
        return const SizedBox();
      }
    } else if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      if (_financeProductStatus == MSXJCNewCoinMineType.MINING) {
        // 挖矿中去掉距挖矿开始倒计时
        return const SizedBox();
      }
      // 距下个纪元申购结束
      leftTitle = context.l10n().until_next_era_end;
      int cycle = _productsItem?.cycle?.toInt() ?? 0;
      int index = MSXJCPledgeMineMath.epochIndex(productsItem: _productsItem);
      int nowTimestamp = DateTime.now().millisecondsSinceEpoch;
      DateTime subscribeEndDateTime = DateTime.fromMillisecondsSinceEpoch(_productsItem?.subscribeEndTime ?? 0);
      DateTime subscribeEndNextDateTime = subscribeEndDateTime.add(Duration(days: (index + 1) * cycle));
      if ((subscribeEndNextDateTime.millisecondsSinceEpoch - nowTimestamp) <= 0) {
        // 距下下个纪元申购结束
        leftTitle = context.l10n().until_next_next_era_end;
      }
    } else {
      leftTitle = context.l10n().from_start_mining;
    }
    List<int> dhmsList = MSXJCPledgeMineMath.second2DHMS(_seconds);
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          rowTwoTitleWidget(
            context: context,
            leftTitle: leftTitle,
            leftTitleWidth: kJCScreenUtil.screenWidth / 2,
          ),
          MSXJCCountdownWidget(values: dhmsList),
        ],
      ),
    );
  }

  /// 检查按钮的状态 更新错误提示
  void _updateBtnStatusAndErrorTips() {
    // 申购币种
    final currency = _productsItem?.currency?.toUpperCase() ?? "";
    // 质押 币种
    // String stakingCurrency = _productsItem?.stakingCurrency?.toUpperCase() ?? "";
    if (_inputAmount == 0.decimal) {
      setState(() {
        _errorTips = "";
        _isEnable = false;
      });
      return;
    }
    final availableAmount = _getAvailableAmount(currency: currency);
    if (_paymentAmount > availableAmount) {
      // 可用余额不足
      setState(() {
        _errorTips = context.l10n().insufficient_balance;
        _isEnable = false;
      });
      return;
    }
    Decimal singleMin = _productsItem?.singleMin?.decimal ?? 0.decimal;
    if (_inputAmount < singleMin) {
      // 最低申购份额 0.001 份
      setState(() {
        _errorTips = context.l10n().hash_rate_single_min_tips.format(["$singleMin"]);
        _isEnable = false;
      });
      return;
    }
    Decimal singleMax = _productsItem?.singleMax?.decimal ?? 0.decimal;
    if (_inputAmount > singleMax) {
      // 最高申购份额 1 份
      setState(() {
        _errorTips = context.l10n().hash_rate_single_max_tips.format(["$singleMax"]);
        _isEnable = false;
      });
      return;
    }
    Decimal surplusInvestment = MSXJCPledgeMineMath.surplusInvestment(
        personalPosition: _productPosition,
        productsItem: _productsItem
    );
    if (_inputAmount > surplusInvestment) {
      // 剩余可投份额 0 BTC
      setState(() {
        _errorTips = context.l10n().hash_rate_subscription_available.format(
            ["$surplusInvestment ${_productsItem?.currency?.toUpperCase()}"]);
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
    final subscribed = _productsItem?.subscribed?.toDouble() ?? 0;
    final totalQuota = _productsItem?.totalQuota?.toDouble() ?? 1;
    final progressBarValue = subscribed / totalQuota;
    if (progressBarValue == 1) {
      setState(() {
        _errorTips = "";
        _isEnable = false;
      });
      return;
    }
    bool isCanBug = MSXJCPledgeMineMath.isCanBug(
        productsItem: _productsItem
    );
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

  // stakingCurrency 质押 币种
  // currency 申购 币种
  Decimal _getAvailableAmount({
    required String? currency
  }) {
    if (_spotCoinAmountModel.assets == null) {
      return 0.decimal;
    }
    if (_spotCoinAmountModel.assets!.isEmpty) {
      return 0.decimal;
    }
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

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  //MARK: ---------- 网络请求的 ----------
  void _refreshData() {
    List<Future> futures = [
      _getCoinAmount(),
      _getProductPosition(),
      _spotCoinList(),
      _getFinanceProductById(),
      _getCurrencyConvert(),
    ];

    Future.wait(futures).then((value) => {
      _finishLoad(),
    });
  }

  // 余额
  Future<void> _getCoinAmount() async {
    List<String>? coinName = [];
    _repository.getCoinAmount(coinName: coinName).then((value) {
      setState(() {
        _spotCoinAmountModel = value!;
      });
    });
  }

  // 持仓
  Future<void> _getProductPosition() async {
    _repository.getProductPosition(productId: _productId).then((value) {
      setState(() {
        _productPosition = value;
      });
    });
  }

  // 确认下单
  // "type": "SUBSCRIBE",
  // "amount": "10",
  // "bizId": 1699864248134,
  // "currency": "btc",
  // "productId": 272,
  // "stakingAmount": 0.01,
  // "stakingCurrency": "eth"
  void _orderFinanceOrder() {
    if (_productsItem == null) {
      return;
    }
    if (_isSelected == false) {
      return;
    }
    // 质押数量
    Decimal? stakingAmount;
    if (_productsItem?.enableStaking == true) {
      stakingAmount = _amountTextController.text.decimal;
      if (stakingAmount <= 0.decimal) {
        return;
      }
    }
    // 申购份额
    double subscribeNum = 0.0;
    if (_textController.text.isNotEmpty) {
      subscribeNum = _textController.text.toDouble();
    }
    _repository.orderFinanceOrder(
      productId: _productsItem?.id ?? 0,
      amount: _paymentAmount,
      currency: _productsItem?.currency ?? "",
      stakingAmount: stakingAmount,
      stakingCurrency: _productsItem?.stakingCurrency,
    ).then((value) {
      _refreshData();
      Navigator.push(
        context,
        MSXPerformancePageRoute(builder: (context) => MSXJCFinanceBuySuccessPage(
          amount: _paymentAmount,
          productsItem: _productsItem!,
          subscribeNum: subscribeNum,
          stakingAmount: stakingAmount,
          onTapBuy: () {
            _getFinanceProductById();
            },
        )),
      );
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

  /// 刷新当前页
  Future<void> _getFinanceProductById() async {
    MSXLoading.show();
    _repository.getFinanceProductById(
      categories: MSXJCFinanceCategoryType.HASH_RATE,
      productId: "$_productId",
    ).then((value) {
      MSXLoading.dismiss();
      if (value == null) {
        // context.replace(MSXFinanceRouters.financeOverviewPage);
        context.replace(MSXFinanceRouters.financeOverviewPageNew);
        return;
      }
      final productsItem = value.productCollections?.first.financialProducts?.first;
      // 产品未找到（后台隐藏产品或其他原因），跳转到理财总览
      if (productsItem == null) {
        // context.replace(MSXFinanceRouters.financeOverviewPage);
        context.replace(MSXFinanceRouters.financeOverviewPageNew);
        return;
      }
      _updateProductsItem(item: productsItem);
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

}
