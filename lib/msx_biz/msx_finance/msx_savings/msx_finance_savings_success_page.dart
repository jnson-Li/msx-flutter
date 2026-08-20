import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_finance_buy_suc_bottom_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_time_axis_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_reference_income_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFinanceSavingsSuccessPage extends StatefulWidget {
  const MSXFinanceSavingsSuccessPage({
    super.key,
    this.subscribeNum,
    this.stakingAmount,
    this.yearRateRange,
    required this.amount,
    required this.product,
    required this.onTapBuy,
  });

  // 支付金额
  final Decimal? amount;
  //
  final MSXFinancialProduct product;
  // 继续申购
  final GestureTapCallback? onTapBuy;
  // 申购份额
  final double? subscribeNum;
  // 质押数量
  final Decimal? stakingAmount;
  // 参考年化
  final String? yearRateRange;

  @override
  State<MSXFinanceSavingsSuccessPage> createState() => MSX_FinanceSavingsSuccessPageState();
}

class MSX_FinanceSavingsSuccessPageState extends State<MSXFinanceSavingsSuccessPage> {
  //
  MSXFinancialProduct get _product {
    return widget.product;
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
          title:context.l10n().successful_subscription,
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
    final product = _product;
    final currcey = product.currency.toUpperCase();
    final amouts = widget.amount.toString();
    final amountsText = "$amouts $currcey";

    final categoryTitle = product.categoryType?.title(context) ?? "";
    final typeTitle = product.type?.title(context) ?? "";
    final typeText = "$categoryTitle - $typeTitle";

    final duratinText = "${product.duration.toInt()}${context.l10n().day}";
    // 收益模式
    final profitTypeText = product.getInterestType(context);
    // final yearRate = product.yearRate ?? "0";
    final yearRateText = widget.yearRateRange;

    List<MSXJCReferenceIncomeModel> incomeItems = [];
    incomeItems = [
      // 申购金额
      MSXJCReferenceIncomeModel(title: context.l10n().purchase_amount, value: amountsText),
      // 产品类型
      MSXJCReferenceIncomeModel(
          title: context.l10n().product_type, value: typeText, valueColor: context.cvColors().textFirst
          ,isTitleColor: true),
      // 产品期限
      if (product.type != MSXJCFinanceProductType.DEMAND_SAVING) MSXJCReferenceIncomeModel(
          title: context.l10n().product_duration, value: duratinText, valueColor: context.cvColors().textFirst
          ,isTitleColor: true),
      // 收益模式 每日派息
      MSXJCReferenceIncomeModel(
          title: context.l10n().revenue_model, value: profitTypeText, valueColor: context.cvColors().textFirst
          ,isTitleColor: true),
      // 收益币种
      MSXJCReferenceIncomeModel(
          title: context.l10n().revenue_currency, value: currcey, valueColor: context.cvColors().textFirst
          ,isTitleColor: true),
      // 参考年化
      MSXJCReferenceIncomeModel(title: context.l10n().reference_annualization, value: yearRateText
          ,isTitleColor: true),
    ];

    List<MSXJCFinanceTimeAxisModel> timeAxisItems = _timeAxisItems();

    return SingleChildScrollView(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Column(
        children: [
          _topImage(),
          //
          MSXJCReferenceIncomeWidget(
            items: incomeItems,
          ),
          Divider(color: context.cvColors().divideFirstLine,),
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
    return SizedBox(
        height: 186 - 24,
        width: kJCScreenUtil.screenWidth,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              MsximageAsset.assetSvgMsxFinanceBuySuccessNew,
              width: 100,
              height: 100,
            ),
            Text(
                // "申购成功",
                context.l10n().successful_subscription,
                style: context.h3().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500,
                      height: 1,
                    ),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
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

  /// 时间轴
  List<MSXJCFinanceTimeAxisModel> _timeAxisItems() {
    final duration = _product.duration;
    // 设置时间为第二天UTC 0点
    DateTime tomorrowAt0AM = MSXDateTimeExt.utcTomorrowAt0AM().toLocal();
    // 抢购产品起息时间=开始时间
    if (MSXJCFinanceProductType.RUSH == _product.type) {
      tomorrowAt0AM = DateTime.fromMillisecondsSinceEpoch(_product.workStartTime.toInt());
    }

    final format = DateFormat('yyyy-MM-dd HH:mm:ss');
    final date1 = format.format(tomorrowAt0AM);
    final date2 = format.format(tomorrowAt0AM.add(const Duration(days: 1)));
    final date3 = format.format(tomorrowAt0AM.add(Duration(days: duration.toInt())));
    final date4 = format.format(tomorrowAt0AM.add(Duration(days: duration.toInt(), hours: 4)));

    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      MSXJCFinanceTimeAxisModel(title: context.l10n().reference_time, time: format.format(DateTime.now())),
      MSXJCFinanceTimeAxisModel(title: context.l10n().value_starting_time, time: date1),
      // 到期派息，时间轴的派息时间=到期时间
      MSXJCFinanceTimeAxisModel(title: context.l10n().dividend_payout_time, time: _product.interestType == 2 ? date3 : date2),
    ];
    if (MSXJCFinanceProductType.DEMAND_SAVING != _product.type) {
      timeAxisItems.addAll([
        MSXJCFinanceTimeAxisModel(title: context.l10n().expiry_time, time: date3),
        MSXJCFinanceTimeAxisModel(title: context.l10n().finance_got_time, time: date4),
      ]);
    }

    return timeAxisItems;
  }
}
