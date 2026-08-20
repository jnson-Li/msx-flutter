import 'dart:async';
import 'dart:io';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_widget_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_countdown_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadItemWidgetModel {
  int? id;

  // 时间差值
  Duration timeDifference;

  // 开始时间
  int? startTime;

  // 结束时间
  int? endTime;

  // 图片路径
  String? posterImg;

  // 活动形式名称
  MSXLaunchpadProductType? configFormName;

  // 项目名称
  String? name;

  // 项目简述
  String? overview;

  // 参与人数
  int? participantNum;

  // 单价
  num? price;

  // 实际进度
  num? rate;

  // 已售
  num? sold;

  // 出售数量
  num? totals;

  // 支付币种
  String? currencyPay;

  // 出售币种
  String? currencyReceive;

  // 数量小数位
  int? decimalOfNumber;

  /// 是否为首发
  bool? firstIssue;

  /// 历史最高涨幅 已经乘100 直接显示
  num? allTimeHigh;

  /// 新手专享
  bool? noviceExclusive;

  /// jc专享
  bool? jcExclusive;

  MSXLaunchpadItemWidgetModel({
    this.id,
    this.timeDifference = Duration.zero,
    this.startTime,
    this.endTime,
    this.posterImg,
    this.configFormName,
    this.name,
    this.overview,
    this.participantNum,
    this.price,
    this.rate,
    this.sold,
    this.totals,
    this.currencyPay,
    this.currencyReceive,
    this.decimalOfNumber,
    this.firstIssue,
    this.allTimeHigh,
    this.noviceExclusive,
    this.jcExclusive,
  });

  MSXLaunchpadItemWidgetModel.fromData(MSXStarterIeoList data,
      {required this.timeDifference}) {
    id = data.id;
    startTime = data.startTime;
    endTime = data.endTime;
    posterImg = data.posterImg;
    configFormName = data.configFormName;
    name = data.name;
    overview = data.overview;
    participantNum = data.participantNum;
    price = data.price;
    rate = data.rate;
    sold = data.sold;
    totals = data.totals;
    currencyPay = data.currencyPay;
    currencyReceive = data.currencyReceive;
    decimalOfNumber = data.decimalOfNumber;
    firstIssue = data.firstIssue;
    allTimeHigh = data.allTimeHigh;
    noviceExclusive = data.noviceExclusive;
    jcExclusive = data.jcExclusive;
  }
}

class MSXLaunchpadItemWidget extends StatefulWidget {
  const MSXLaunchpadItemWidget({
    super.key,
    required this.model,
    this.statusStyle,
    this.onPressed,
    this.onRefresh,
  });

  final MSXLaunchpadItemWidgetModel model;

  /// UI 风格（针对无进行中的项目，把已结束的项目展示为进行中状态时）
  final MSXLaunchpadItemStatus? statusStyle;

  final VoidCallback? onPressed;
  final VoidCallback? onRefresh;

  @override
  State<MSXLaunchpadItemWidget> createState() => MSX_LaunchpadItemWidgetState();
}

class MSX_LaunchpadItemWidgetState extends State<MSXLaunchpadItemWidget> {
  Timer? _timer;
  late int _seconds;
  late MSXLaunchpadItemStatus _status;

  late MSXLaunchpadItemWidgetModel _model;

  MSXCurrencyInfo? _receiveCurrencyInfo;

  /// 是否是空投
  bool get _isAirDrop => _model.configFormName == MSXLaunchpadProductType.airDrop;

  /// 出售币种配置
  MSXCurrencyConfig? get _currencyReceiveConfig => MSXCurrencyConfigRepository()
      .getCurrencyConfig(currency: _model.currencyReceive ?? '');

  /// 出售币种名
  String? get _currencyReceiveName =>
      _currencyReceiveConfig?.displayName ??
          _model.currencyReceive?.toUpperCase();

  /// 出售币种精度
  int get _currencyReceivePrecision => _model.decimalOfNumber ?? 18;

  /// 支付币种配置
  MSXCurrencyConfig? get _currencyPayConfig => MSXCurrencyConfigRepository()
      .getCurrencyConfig(currency: _model.currencyPay ?? '');

  /// 支付币种名
  String? get _currencyPayName =>
      _currencyPayConfig?.displayName ?? _model.currencyPay?.toUpperCase();

  /// 支付币种精度
  int get _currencyPayPrecision => _currencyPayConfig?.maxPrecision ?? 18;

  /// 已募集/领取
  String get _sold {
    if (_isAirDrop) {
      return _model.sold?.toDecimalString(
          scale: _currencyReceivePrecision, mode: MSXRoundingMode.floor) ??
          '-';
    } else {
      final soldDecimal = (_model.sold?.decimal ?? Decimal.zero) *
          (_model.price?.decimal ?? Decimal.zero);
      return soldDecimal.toString().toDecimalString(
          scale: _currencyPayPrecision, mode: MSXRoundingMode.floor) ??
          '-';
    }
  }

  /// 总量
  String get _totals {
    if (_isAirDrop) {
      return _model.totals?.toDecimalString(
          scale: _currencyReceivePrecision, mode: MSXRoundingMode.floor) ??
          '-';
    } else {
      final totalsDecimal = (_model.totals?.decimal ?? Decimal.zero) *
          (_model.price?.decimal ?? Decimal.zero);
      return totalsDecimal.toString().toDecimalString(
          scale: _currencyPayPrecision, mode: MSXRoundingMode.floor) ??
          '-';
    }
  }

  @override
  void initState() {
    super.initState();
    _model = widget.model;
    _updateCountDown(isFirstLoad: true);
    _getReceiveCurrencyInfo();
  }

  @override
  void didUpdateWidget(covariant MSXLaunchpadItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.model.id != _model.id ||
        widget.model.startTime != _model.startTime ||
        widget.model.endTime != _model.endTime ||
        widget.model.timeDifference != _model.timeDifference) {
      _model = widget.model;
      _updateCountDown();
    }
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.statusStyle ?? _status;

    return InkWell(
      onTap: widget.onPressed,
      child: Container(
        margin: const EdgeInsets.only(left: 20, right: 20, top: 20),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: context.cvColors().buttonBorder, width: 0.5)),
        child: Container(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              pictureWidget(context,
                  productType: _model.configFormName,
                  poster: _model.posterImg ?? '',
                  firstIssue: _model.firstIssue ?? false,
                  noviceExclusive: _model.noviceExclusive ?? false,
                  jcExclusive: _model.jcExclusive ?? false,
                  status: widget.statusStyle ?? _status,
                  seconds: _seconds),
              _titleWidget(context),
              // const SizedBox(height: 10),
              status == MSXLaunchpadItemStatus.closed
                  ? _closedInfoWidget(context)
                  : _launchpadInfoWidget(context),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _getReceiveCurrencyInfo() {
    MSXSpotRepository()
        .getCurrencyInfo(currency: _model.currencyReceive ?? '')
        .then((value) {
      setState(() {
        _receiveCurrencyInfo = value;
      });
    });
  }

  Widget _titleWidget(BuildContext context) {
    // final logo =
    //     _currencyReceiveConfig?.logo ?? _receiveCurrencyInfo?.logo ?? '';
    final fullName = _currencyReceiveConfig?.fullName ??
        _receiveCurrencyInfo?.fullName ??
        '';
    final currencyName = _currencyReceiveName;

    return Container(
      padding: EdgeInsets.only(left: 14, right: 14, top: 20),
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                currencyName ?? '--',
                style: context.font18().copyWith(fontWeight: MSXFontWeightXT.medium),
              ),
              const SizedBox(width: 8),
              Text(
                fullName,
                style: context.h3().copyWith(
                    fontWeight: MSXFontWeightXT.medium,
                    color: context.cvColors().textDisable),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _launchpadInfoWidget(BuildContext context) {
    final currencyName = _isAirDrop ? _currencyReceiveName : _currencyPayName;
    final progress = _model.rate?.toDouble() ?? 0;
    return Container(
      padding: EdgeInsets.only(left: 14, right: 14, top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Visibility(
            visible: _model.overview != null && _model.overview!.isNotEmpty,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 28),
              child: Text(
                _model.overview ?? '',
                style: context
                    .font12()
                    .copyWith(color: context.cvColors().textSecond, height: 1.4),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isAirDrop
                    ? context.l10n().launchpad_claimed
                    : context.l10n().launchpad_rasied,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium),
              ),
              Text(
                '${context.l10n().number_of_participants}: ${_model.participantNum?.toDecimalString() ?? '0'}人',
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: MSXFontWeightXT.medium),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: progress > 1 ? progress - 1 : progress,
            minHeight: 4,
            borderRadius: BorderRadius.circular(4),
            color: progress > 1 ? context.cvColors().orange : context.cvColors().main,
            backgroundColor:progress > 1 ? context.cvColors().main : context.cvColors().bgSecond,
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text.rich(
                textDirection: TextDirection.ltr,
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$_sold/',
                      style: context.font12().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                    TextSpan(
                      text: '$_totals ${currencyName ?? ''}',
                      style: context.font12().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                  ],
                ),
              ),
              Text(
                stringToPercentValue(_model.rate?.toString()),
                textDirection: TextDirection.ltr,
                style: context
                    .font12()
                    .copyWith(color: context.cvColors().textDisable),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _closedInfoWidget(BuildContext context) {
    final currencyName = _isAirDrop ? _currencyReceiveName : _currencyPayName;
    final allTimeHigh = _model.allTimeHigh;
    return Container(
      padding: EdgeInsets.only(left: 14, right: 14, top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _titleValueWidget(context,
              title: _isAirDrop
                  ? context.l10n().total_airdrop
                  : context.l10n().total_raised,
              value: '$_totals ${currencyName ?? ''}'),
          const SizedBox(height: 6),
          _titleValueWidget(context,
              title: context.l10n().launchpad_history_highest_increase,
              value: allTimeHigh == null
                  ? '--'
                  : '${allTimeHigh.toDecimalString(scale: 0, mode: MSXRoundingMode.floor)}%'),
        ],
      ),
    );
  }

  Widget _titleValueWidget(BuildContext context,
      {required String title, String? value, Widget? valueWidget}) {
    return _spaceBetweenRowWidget(
      Text(
        title,
        style: context
            .font14()
            .copyWith(color: context.cvColors().textDisable),
      ),
      valueWidget ??
          Text(
            value ?? '-',
            textDirection: TextDirection.ltr,
            style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: MSXFontWeightXT.medium),
          ),
    );
  }

  Widget _spaceBetweenRowWidget(Widget leading, Widget trailing) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [leading, trailing],
    );
  }

  void _updateCountDown({bool isFirstLoad = false}) {
    final serverTime =
        DateTime.now().add(_model.timeDifference).millisecondsSinceEpoch;
    final startTime = _model.startTime ?? DateTime.now().millisecondsSinceEpoch;
    final endTime = _model.endTime ?? DateTime.now().millisecondsSinceEpoch;
    if (serverTime < startTime) {
      _status = MSXLaunchpadItemStatus.upcoming;
      _seconds = (startTime - serverTime) ~/ 1000;
      _startTimer();
    } else if (serverTime < endTime) {
      _status = MSXLaunchpadItemStatus.underway;
      _seconds = (endTime - serverTime) ~/ 1000;
      _startTimer();
    } else {
      _status = MSXLaunchpadItemStatus.closed;
      _seconds = 0;
      _cancelTimer();
    }
    if (!isFirstLoad) {
      setState(() {});
    }
  }

  void _startTimer() {
    _cancelTimer();
    //设置 1 秒回调一次
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      //更新界面
      setState(() {
        //秒数减一，因为一秒回调一次
        _seconds--;
      });
      if (_seconds < 0) {
        //倒计时秒数为0，取消定时器
        _cancelTimer();
        _updateCountDown();
        widget.onRefresh?.call();
      }
    });
  }

  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }
}

class MSXLaunchpadItemShimmerWidget extends StatelessWidget {
  const MSXLaunchpadItemShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: context.cvColors().bgFirst,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                width: 0.6, color: context.cvColors().bgStrokeTertiaryLine)),
        child: Column(
          children: [
            Container(
              height: 200,
            ).intoShimmer(context),
            const SizedBox(height: 14),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  height: 20,
                  width: 100,
                ).intoShimmer(context),
                const SizedBox(height: 8),
                SizedBox(
                  height: 14,
                  width: kJCScreenUtil.screenWidth - 64,
                ).intoShimmer(context),
              ],
            ),
            const SizedBox(height: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  height: 14,
                  width: 40,
                ).intoShimmer(context),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(
                      height: 14,
                      width: 80,
                    ).intoShimmer(context),
                    const SizedBox(
                      height: 14,
                      width: 120,
                    ).intoShimmer(context),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 8,
                  width: kJCScreenUtil.screenWidth - 64,
                ).intoShimmer(context),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 38,
              width: kJCScreenUtil.screenWidth - 64,
            ).intoShimmer(context),
          ],
        ),
      ),
    );
  }
}

/// poster
Widget pictureWidget(
    BuildContext context, {
      required MSXLaunchpadProductType? productType,
      required String poster,
      required bool firstIssue,
      required bool noviceExclusive,
      required bool jcExclusive,
      required MSXLaunchpadItemStatus? status,
      required int seconds,
    }) {
  List<Widget> tagWidgets = [];
  if (productType != null) {
    tagWidgets.add(_tagWidget(context, text: productType.name(context)));
  }
  if (noviceExclusive) {
    tagWidgets.add(_tagWidget(context,
        text: context.l10n().launchpad_novice_exclusive,
        tagType: MSX_TagType.novice));
  }

  if(productType == MSXLaunchpadProductType.ieo || firstIssue) {
    tagWidgets.add(_tagWidget(context,
        text: context.l10n().launchpad_first_issue,
        tagType: MSX_TagType.first));
  }

  if (jcExclusive) {
    tagWidgets.add(_tagWidget(context,
        text: context.l10n().launchpad_jc_exclusive, tagType: MSX_TagType.jc));
  }

  return Stack(
    clipBehavior: Clip.none,
    children: [
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xFF1D1D1D),
        ),
        child: AspectRatio(
          aspectRatio: 400 / 235,
          child: MSXJCNetWorkImage(
            poster,
            fit: BoxFit.contain,
            placeholderWidget: Container(
              color: context.cvColors().blackWhiteA8,
            ),
          ),
        ),
      ),
      PositionedDirectional(
        top: 8,
        start: 8,
        end: 8,
        child: Wrap(
          spacing: 8,
          children: tagWidgets,
        ),
      ),
      PositionedDirectional(
        bottom: 0,
        start: 0,
        end:0,
        child: Visibility(
          visible: status != MSXLaunchpadItemStatus.closed,
          child: Container(
            height: 24,
            decoration: BoxDecoration(
              color: context.cvColors().blackWhiteA60,
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(12.0),
                bottomRight: Radius.circular(12.0),
              ),
            ),
            child: Container(
              margin: EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Row(
                //去掉倒计时间距
                // mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    status?.title(context) ?? '',
                    style: context.font12().copyWith(
                        color: context.cvColors().textWhite),
                  ),
                  Visibility(
                    visible: status != MSXLaunchpadItemStatus.closed,
                    child: MSXJCCountdownWidget(
                        values: MSXJCPledgeMineMath.second2DHMS(seconds)),
                  ),
                ],
              ),
            ),
          ),
        ),
      )
    ],
  );
}

enum MSX_TagType {
  // 普通
  normal,
  // 新手专享
  novice,
  // 首发
  first,
  // jc专享
  jc,
}

/// 标签
Widget _tagWidget(BuildContext context,
    {required String text, MSX_TagType tagType = MSX_TagType.normal}) {
  EdgeInsetsGeometry padding;
  Decoration? decoration;
  String? assetPath;
  Color textColor;
  switch (tagType) {
    case MSX_TagType.normal:
      padding = const EdgeInsetsDirectional.symmetric(horizontal: 8);
      decoration = BoxDecoration(
        color: context.cvColors().main,
        borderRadius: BorderRadius.circular(4),
      );
      textColor = context.cvColors().textIconStaticPrimaryWhite;
      break;
    case MSX_TagType.first:
      padding = const EdgeInsetsDirectional.symmetric(horizontal: 8);
      decoration = BoxDecoration(
        color: context.cvColors().orange,
        borderRadius: BorderRadius.circular(4),
      );
      textColor = context.cvColors().textIconStaticPrimaryWhite;
      break;
    case MSX_TagType.novice:
      padding = const EdgeInsetsDirectional.symmetric(horizontal: 8);
      decoration = BoxDecoration(
        color: Color(0xFF14AE69),
        borderRadius: BorderRadius.circular(4),
      );
      textColor = context.cvColors().textIconStaticPrimaryWhite;
      break;
    case MSX_TagType.jc:
      padding = const EdgeInsetsDirectional.only(start: 8);
      decoration = const BoxDecoration(
        color: Color(0xFFFF7A01),
        borderRadius:
        BorderRadiusDirectional.horizontal(start: Radius.circular(4)),
      );
      assetPath = MsximageAsset.assetSvgMsxLaunchpadJcTagAdd;
      textColor = context.cvColors().textIconStaticPrimaryWhite;
      break;

  }

  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IntrinsicWidth(
        child: Container(
          height: 20,
          padding: padding,
          alignment: AlignmentDirectional.center,
          decoration: decoration,
          child: Text(
            text,
            style: context
                .h6()
                .copyWith(color: textColor, fontWeight: MSXFontWeightXT.medium,fontSize: 12),
          ),
        ),
      ),
      if (assetPath != null)
        SvgPicture.asset(assetPath, height: 20).toRtl(context),
    ],
  );
}
