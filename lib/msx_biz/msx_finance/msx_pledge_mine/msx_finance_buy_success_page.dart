import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_finance_buy_suc_bottom_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_time_axis_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_reference_income_widget.dart';

class MSXJCFinanceBuySuccessPage extends StatefulWidget {
  const MSXJCFinanceBuySuccessPage({
    super.key,
    this.subscribeNum,
    this.stakingAmount,
    required this.amount,
    required this.productsItem,
    required this.onTapBuy,
  });

  // 支付金额
  final Decimal? amount;

  //
  final MSXJCFinancialProductsItem? productsItem;

  // 继续申购
  final GestureTapCallback? onTapBuy;

  // 申购份额
  final double? subscribeNum;

  // 质押数量
  final Decimal? stakingAmount;

  @override
  State<MSXJCFinanceBuySuccessPage> createState() =>
      MSX_JCFinanceBuySuccessPageState();
}

class MSX_JCFinanceBuySuccessPageState extends State<MSXJCFinanceBuySuccessPage> {
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm:ss');

  //
  MSXJCFinancialProductsItem? get _productsItem {
    return widget.productsItem;
  }

  //
  MSXJCNewCoinMineType get _financeProductStatus {
    MSXJCNewCoinMineType financeProductStatus =
        MSXJCNewCoinMineType.fromValue(_productsItem?.financeProductStatus) ??
            MSXJCNewCoinMineType.NONE;
    return financeProductStatus;
  }

  // 云算力 质押挖矿
  MSXJCFinanceCategoryType get _categoryType {
    MSXJCFinanceCategoryType category =
        MSXJCFinanceCategoryType.fromValue(_productsItem?.category) ??
            MSXJCFinanceCategoryType.STAKING;
    return category;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().successful_subscription,
        ),
        body: Stack(
          children: [
            _getBody(),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MSXJCFinanceBuySucBottomWidget(
                onTapPos: () {
                  // 这个是跳转到资产理财下面
                  Navigator.of(context).popUntil((route) => route.isFirst);
                  pushWalletsPage(index: "financial");
                },
                onTapBuy: () {
                  widget.onTapBuy;
                  Navigator.pop(context);
                },
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _getBody() {
    String interestCurrency = "--";
    if (_productsItem?.multiInterestIs == true) {
      // 多币种收益的
      List<String>? values = [];
      final interestCurrencies = _productsItem?.interestCurrencies ?? [];
      for (var item in interestCurrencies) {
        values.add("${item?.interestCurrency?.toUpperCase()}");
      }
      interestCurrency = values.join(" + ");
    } else {
      interestCurrency = _productsItem?.interestCurrency?.toUpperCase() ?? "";
    }
    MSXJCFinanceCategoryType category =
        MSXJCFinanceCategoryType.fromValue(_productsItem?.category) ??
            MSXJCFinanceCategoryType.STAKING;
    MSXJCFinanceProductType productType =
        MSXJCFinanceProductType.fromValue(_productsItem?.productType) ??
            MSXJCFinanceProductType.NONE;
    // 进程/期限
    int process = MSXJCPledgeMineMath.getProcess(
      productsItem: _productsItem,
      financeProductStatus: _financeProductStatus,
    );
    int day = _financeProductStatus == MSXJCNewCoinMineType.MINING &&
            productType == MSXJCFinanceProductType.LAUNCH_POOL
        ? 1
        : 0;
    int duration = _productsItem?.duration ?? 0;
    int value = (duration - process - day) > 0 ? (duration - process - day) : 0;
    String processDeadline = "0/$value ${context.l10n().day}";
    List<MSXJCReferenceIncomeModel> incomeItems = [];
    // 申购 币种
    String currency = _productsItem?.currency?.toUpperCase() ?? "";
    String amount = "${widget.amount} $currency";
    if (_categoryType == MSXJCFinanceCategoryType.STAKING) {
      String productTypeStr = productType.title(context);
      incomeItems = [
        // 申购金额
        MSXJCReferenceIncomeModel(
            title: context.l10n().purchase_amount,
            value: amount,
            valueColor: context.cvColors().textFirst),
        // 产品类型
        MSXJCReferenceIncomeModel(
            title: context.l10n().product_type,
            value: productTypeStr,
            valueColor: context.cvColors().textFirst),
        // // 收益模式 每日派息
        // MSXJCReferenceIncomeModel(
        //     title: context.l10n().revenue_model,
        //     value: context.l10n().daily_dividend_distribution,
        //     valueColor: context.cvColors().textFirst),
        // 收益币种
        MSXJCReferenceIncomeModel(
            title: context.l10n().revenue_currency,
            value: interestCurrency,
            valueColor: context.cvColors().textFirst),
        // 质押进程
        MSXJCReferenceIncomeModel(
            title: context.l10n().pledge_process,
            value: processDeadline,
            valueColor: context.cvColors().textFirst),
      ];
    } else if (_categoryType == MSXJCFinanceCategoryType.HASH_RATE) {
      int duration = _productsItem?.duration ?? 0;
      String productDuration = "--";
      if (duration <= 0) {
        productDuration = context.l10n().rate_persistent;
      } else {
        productDuration = "${_productsItem?.duration} ${context.l10n().day}";
      }
      //
      String subscribeNum = "${widget.subscribeNum} ${context.l10n().piece}";
      incomeItems = [
        // 申购份额
        MSXJCReferenceIncomeModel(
            title: context.l10n().reference_share, value: subscribeNum),
        // 支付金额
        MSXJCReferenceIncomeModel(
            title: context.l10n().payment_amount, value: amount),
      ];
      if (_productsItem?.enableStaking == true) {
        incomeItems.add(
          // 质押数量
          MSXJCReferenceIncomeModel(
            title: context.l10n().finance_staking_quantity,
            value:
                "${widget.stakingAmount?.toString()} ${widget.productsItem?.stakingCurrency}",
            valueColor: context.cvColors().textFirst,
          ),
        );
      }
      incomeItems.addAll([
        // 产品类型 云算力
        MSXJCReferenceIncomeModel(
            title: context.l10n().product_type,
            value: context.l10n().hash_rate_mine,
            valueColor: context.cvColors().textFirst),
        //产品期限
        MSXJCReferenceIncomeModel(
            title: context.l10n().product_duration,
            value: productDuration,
            valueColor: context.cvColors().textFirst),
        // 收益模式 每日派息
        MSXJCReferenceIncomeModel(
            title: context.l10n().revenue_model,
            value: context.l10n().daily_dividend_distribution,
            valueColor: context.cvColors().textFirst),
        // 收益币种
        MSXJCReferenceIncomeModel(
            title: context.l10n().revenue_currency, value: interestCurrency),
      ]);
    }
    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [];
    if (_categoryType == MSXJCFinanceCategoryType.HASH_RATE) {
      timeAxisItems = hashRateTimeAxisItems();
    } else if (_categoryType == MSXJCFinanceCategoryType.STAKING) {
      if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
        timeAxisItems = launchPoolTimeAxisItems();
      } else if (productType == MSXJCFinanceProductType.POS_STAKING) {
        timeAxisItems = posStakingTimeAxisItems();
      }
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Column(
        children: [
          _topImage(),
          //
          MSXJCReferenceIncomeWidget(
            items: incomeItems,
          ),
          const SizedBox(height: 14),
          // 时间轴
          MSXJCFinanceTimeAxisWidget(
            items: timeAxisItems,
          ),
          // 留一个间距
          SizedBox(
            height: kJCScreenUtil.screenWidth / 2,
          ),
        ],
      ),
    );
  }

  Widget _topImage() {
    bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    return Container(
        padding: const EdgeInsets.only(top: 26, bottom: 8),
        // color: Colors.red,
        width: kJCScreenUtil.screenWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            getSvgPictureWH(
                context: context,
                // imagePath: isDark ? "assets/finance/buy_success_dark.svg" : MsximageAsset.assetSvgMsxFinanceBuySuccess,
                imagePath: MsximageAsset.assetSvgMsxFinanceBuySuccessNew,
                noDark: true,
                width: 48,
                height: 48),
        const SizedBox(
          height: 8,),
            SizedBox(
              height: 22,
              // color: Colors.green,
              child: Text(
                  // "申购成功",
                  context.l10n().successful_subscription,
                  style: context.font16().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ),
          ],
        ));
  }

  // 时间均展示为本地时间，
  // 申购时间为当前时刻，
  // 起息时间下一个UTC O点，
  // 派息时间为起息时间+24小时（换算时分秒），
  // 到期时间为起息时间＋D （D为产品期限，换算时分秒），
  // 到账时间为到期时间＋4小时（换算时分秒〉，
  // 所有时间均换算为本地时间显示
  List<MSXJCFinanceTimeAxisModel> posStakingTimeAxisItems() {
    // List<String> values = ["申购时间", "起息时间", "派息时间", "到期时间", "到账时间"];
    // 起息时间
    final valueStartingTime = MSXJCPledgeMineMath.valueStartingTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 派息时间
    final dividendPayoutTime = MSXJCPledgeMineMath.dividendPayoutTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 到期时间
    final expiryTime = MSXJCPledgeMineMath.expiryTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 到账时间
    final financeGotTime = MSXJCPledgeMineMath.financeGotTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().reference_time, time: context.l10n().now),
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().value_starting_time, time: valueStartingTime),
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().dividend_payout_time, time: dividendPayoutTime),
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().expiry_time, time: expiryTime),
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().finance_got_time, time: financeGotTime),
    ];
    return timeAxisItems;
  }

  // 新币挖矿
  List<MSXJCFinanceTimeAxisModel> launchPoolTimeAxisItems() {
    // List<String> values = ["申购时间", "起息时间", "派息时间", "到期时间", "到账时间"];
    // 申购时间
    String referenceTime = _defaultDft.format(DateTime.now());
    // 起息时间
    final valueStartingTime = MSXJCPledgeMineMath.valueStartingTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 派息时间
    final dividendPayoutTime = MSXJCPledgeMineMath.dividendPayoutTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 到期时间
    final expiryTime = MSXJCPledgeMineMath.expiryTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 到账时间
    final financeGotTime = MSXJCPledgeMineMath.financeGotTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [];

    if (_categoryType == MSXJCFinanceCategoryType.STAKING) {
      timeAxisItems = [
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().value_starting_time, time: valueStartingTime),
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().dividend_payout_time,
            time: dividendPayoutTime),
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().expiry_time, time: expiryTime),
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().finance_got_time, time: financeGotTime),
      ];
    } else if (_categoryType == MSXJCFinanceCategoryType.HASH_RATE) {
      timeAxisItems = [
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().reference_time, time: referenceTime),
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().value_starting_time, time: valueStartingTime),
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().dividend_payout_time,
            time: dividendPayoutTime),
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().expiry_time, time: expiryTime),
      ];
    }
    return timeAxisItems;
  }

  List<MSXJCFinanceTimeAxisModel> hashRateTimeAxisItems() {
    // List<String> values = ["申购时间", "起息时间", "派息时间", "到期时间", "到账时间"];
    // 申购时间
    String referenceTime = _defaultDft.format(DateTime.now());
    // 起息时间
    final valueStartingTime = MSXJCPledgeMineMath.valueStartingTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 派息时间
    final dividendPayoutTime = MSXJCPledgeMineMath.dividendPayoutTime(
        productsItem: _productsItem, dateFormat: _defaultDft);
    // 到期时间
    final expiryTime = MSXJCPledgeMineMath.expiryTime(
        productsItem: _productsItem, dateFormat: _defaultDft);

    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().reference_time, time: referenceTime),
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().value_starting_time, time: valueStartingTime),
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().dividend_payout_time, time: dividendPayoutTime),
    ];
    int duration = _productsItem?.duration ?? 0;
    if (duration > 0) {
      timeAxisItems.add(
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().expiry_time, time: expiryTime),
      );
    }

    return timeAxisItems;
  }
}
