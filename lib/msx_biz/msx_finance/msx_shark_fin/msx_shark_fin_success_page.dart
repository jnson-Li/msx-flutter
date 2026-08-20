import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_finance_buy_suc_bottom_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_time_axis_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_reference_income_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXSharkFinSuccessPage extends StatefulWidget {
  const MSXSharkFinSuccessPage({
    super.key,
    this.subscribeNum,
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

  @override
  State<MSXSharkFinSuccessPage> createState() => MSX_SharkFinSuccessPageState();
}

class MSX_SharkFinSuccessPageState extends State<MSXSharkFinSuccessPage> {
  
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
        appBar: const MSXJCAppBar(
          title: " ",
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

    final isUp = product.optionSide == "CALL";
    final sideText = isUp ? context.l10n().finance_sharkNameCall : context.l10n().finance_sharkNamePut;
    final typeTitle = "${context.l10n().finance_sharkfin} - $sideText${product.target}";

    final duratinText = "${product.duration.toInt()}${context.l10n().day}";
    // 收益模式
    final profitTypeText = context.l10n().finance_daoqipaixi;

    final externalApy = product.externalApy;
    final priceList = externalApy?.map((e) => e.key?.decimal.toDouble() ?? 0).toList();
    final minPrice = (priceList?.min ?? 0).toDecimalString();
    final maxPrice = (priceList?.max ?? 0).toDecimalString();
    final priceRangeText = "\$$minPrice~\$$maxPrice";

    final apyList = externalApy?.map((e) => e.value?.decimal.toDouble() ?? 0).toList();
    final min = product.baseApy;
    final max = apyList?.max ?? 0;
    final minRate = min.decimal.scaleString(digits: 2);
    final maxRate = max.decimal.scaleString(digits: 2);
    final rate = max > min ? "$minRate%~$maxRate" : minRate;
    final rateText = "$rate%";

    List<MSXJCReferenceIncomeModel> incomeItems = [];
    incomeItems = [
      // 申购金额
      MSXJCReferenceIncomeModel(title: context.l10n().purchase_amount, value: amountsText),
      // 产品类型
      MSXJCReferenceIncomeModel(
          title: context.l10n().product_type, value: typeTitle, valueColor: context.cvColors().textFirst),
      // 产品期限
      if (product.type != MSXJCFinanceProductType.DEMAND_SAVING) MSXJCReferenceIncomeModel(
          title: context.l10n().product_duration, value: duratinText, valueColor: context.cvColors().textFirst),
      // 价格区间
      MSXJCReferenceIncomeModel(
          title: context.l10n().finance_priceRange, value: priceRangeText, valueColor: context.cvColors().textFirst),
      // 收益模式
      MSXJCReferenceIncomeModel(
          title: context.l10n().revenue_model, value: profitTypeText, valueColor: context.cvColors().textFirst),
      // 收益币种
      MSXJCReferenceIncomeModel(
          title: context.l10n().revenue_currency, value: currcey, valueColor: context.cvColors().textFirst),
      // 参考年化
      MSXJCReferenceIncomeModel(title: context.l10n().reference_annualization, value: rateText),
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
            getSvgPicture(
              context: context,
              imagePath: MsximageAsset.assetSvgMsxFinanceBuySuccess,
              size: 94,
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
    // 获取当前时间
    DateTime now = DateTime.now();
    // 起息时间：每周五UTC 8点
    final start = DateTime.fromMillisecondsSinceEpoch(_product.workStartTime.toInt());
    final end = DateTime.fromMillisecondsSinceEpoch(_product.workEndTime.toInt());

    final format = DateFormat('yyyy-MM-dd HH:mm:ss');
    final date1 = format.format(start);
    final date2 = format.format(end);
    final date3 = format.format(end.add(const Duration(hours: 4)));

    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      MSXJCFinanceTimeAxisModel(title: context.l10n().reference_time, time: format.format(now)),
      MSXJCFinanceTimeAxisModel(title: context.l10n().value_starting_time, time: date1),
      MSXJCFinanceTimeAxisModel(title: context.l10n().expiry_time, time: date2),
      MSXJCFinanceTimeAxisModel(title: context.l10n().futures_ending_time, time: date3),
    ];
    return timeAxisItems;
  }
}
