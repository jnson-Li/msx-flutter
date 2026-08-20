import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';

class MSXJCSmhBottomBtnWidget extends ConsumerStatefulWidget {
  const MSXJCSmhBottomBtnWidget({
    super.key,
    this.onTap,
    required this.productsItem,
    required this.productPosition,
    required this.productInterest,
    required this.isEnable,
  });

  //
  final GestureTapCallback? onTap;
  //
  final MSXJCFinancialProductsItem? productsItem;
  //
  final Decimal productPosition;
  //
  final Decimal productInterest;
  //
  final bool isEnable;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSmhBottomBtnWidgetState();
  }
}

class MSX_JCSmhBottomBtnWidgetState extends ConsumerState<MSXJCSmhBottomBtnWidget> {

  MSXJCFinancialProductsItem? get _productsItem {
    return widget.productsItem;
  }
  //
  MSXJCNewCoinMineType get _financeProductStatus {
    MSXJCNewCoinMineType financeProductStatus = MSXJCNewCoinMineType.fromValue(_productsItem?.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    return financeProductStatus;
  }
  /// 倒计时的总时间
  late int _seconds;
  /// 定时器
  Timer? _timer;
  /// 倒计时的title
  late String _countDownTitle = "";

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _startTimer();
  }

  void _initBuildData() {
    if (_productsItem == null) {
      return;
    }
    // 倒计时的时间
    int seconds = MSXJCPledgeMineMath.getSeconds(
      productsItem: _productsItem,
    );
    // 倒计时的title
    String countDownTitle = MSXJCPledgeMineMath.getCountDownTitle(
      context: context,
      productsItem: _productsItem,
    );
    setState(() {
      _countDownTitle = countDownTitle;
      _seconds = seconds;
    });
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
    _initBuildData();
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    double bottomBarH = MSXJCScreenUtil.getBottomBarH(context);
    if (bottomBarH == 0) {
      bottomBarH = 34;
    }
    final currency = _productsItem?.currency?.toUpperCase() ?? "";
    String productPrice = "${_productsItem?.productPrice} $currency";
    final interestCurrency = widget.productsItem?.interestCurrency ?? "";
    final pricePerT = "${context.l10n().price_per_t}(${_productsItem?.hashRatePerShare}${_productsItem?.hashRateUnit})";
    // 持仓 * 每份算力
    final myPosition = widget.productPosition * (_productsItem?.hashRatePerShare?.decimal ?? 0.decimal);
    //
    double progressValue = (_productsItem?.subscribed?.toDouble() ?? 0.0) / (_productsItem?.totalQuota?.toDouble() ?? 0.0000001);
    if (progressValue < 0) {
      progressValue = 0;
    } else if (progressValue > 1) {
      progressValue = 1;
    }
    String subscribeBtnTitle = progressValue >= 1 ? context.l10n().sell_out_s : context.l10n().finance_subscribe;
    if (_financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
      subscribeBtnTitle = context.l10n().tag_closed;
    }
    List<Widget> columnChildren = [
      const SizedBox(height: 14,),
      _leftTitleRightValue(
          title: pricePerT, // "每T价格",
          value: productPrice
      ),
      const SizedBox(height: 5,),
      _leftTitleRightValue(
        title: context.l10n().my_position, // "我的持仓",
        value: "$myPosition ${_productsItem?.hashRateUnit}",
      ),
      const SizedBox(height: 5,),
      _leftTitleRightValue(
        title: context.l10n().my_earnings, // "我的收益",
        value: "${widget.productInterest} ${interestCurrency.toUpperCase()}",
      ),
      subscribeBtnWidget(
        context: context,
        height: 40,
        title: subscribeBtnTitle,
        isEnable: widget.isEnable,
        onTap: widget.isEnable ? widget.onTap : null,
      ),
    ];
    if (_seconds > 0) {
      columnChildren.add(
        // 距预申购开始 距当前纪元结束
        leftTitleRightTimeWidget(context: context, title: _countDownTitle, seconds: _seconds),
      );
    }
    columnChildren.add(
      SizedBox(
        height: bottomBarH,
      ),
    );
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _leftTitleRightValue({
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Text(
            title,
            style: context.h4().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        ),
        const Expanded(child: SizedBox()),
        Text(
            value,
            style: context.h4().copyWith(
              color: context.cvColors().main,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        ),
      ],
    );
  }


}
