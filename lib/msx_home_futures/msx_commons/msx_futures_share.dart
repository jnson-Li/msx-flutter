import 'package:msx/main.dart';
import 'package:msx/msx_untils/msx_share_util.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:intl/intl.dart';
import 'package:screenshot/screenshot.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_copy_trade_share_widget.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_position_share_widget.dart';

/// 分享收益展示文案：以 Decimal 按 [scale] 和 [mode] 精确格式化，非负时补“+”。
String formatShareProfit(
  Decimal profit, {
  required int scale,
  MSXRoundingMode mode = MSXRoundingMode.truncate,
}) {
  final text = profit
          .toString()
          .toDecimalString(minDigits: scale, scale: scale, mode: mode) ??
      '--';
  return profit < Decimal.zero ? text : '+$text';
}

/// 分享收益率（百分数）= 收益 / 保证金 × 100，全程 Decimal/Rational 运算；
/// 保证金为 0 时返回 0，与原有兜底一致。
Decimal shareRoiPercent(Decimal profit, Decimal margin) {
  if (margin == Decimal.zero) return Decimal.zero;
  return ((profit * Decimal.fromInt(100)) / margin)
      .toDecimal(scaleOnInfinitePrecision: 18);
}

/// 分享收益率展示文案：保留两位小数并追加“%”，舍入方式由各入口沿用原规则传入。
String formatShareRoi(
  Decimal roiPercent, {
  MSXRoundingMode mode = MSXRoundingMode.truncate,
}) {
  final text = roiPercent
          .toString()
          .toDecimalString(minDigits: 2, scale: 2, mode: mode) ??
      '0.00';
  return '$text%';
}

/// 当前持仓分享
MSXJCFuturesShareModel showShareDialogDelData(
  WidgetRef ref,
  BuildContext context,
  MSXKlineMarketType coinType,
  MSXJCCoinSelectedPrice priceType,
  MSXFuturesPositionModel positionModel,
) {
  MSXFuturesSymbolModel symbolModel = MSXFuturesDataCenter.getSymbolModel(
      coinType: coinType, symbol: positionModel.symbol);
  final pricePrecision = symbolModel.pricePrecision;

  ///
  final positionMath =
      MSXFuturesPositionMath(coinType: coinType, position: positionModel);

  /// BTCUSDT
  String title = symbolModel.showName(context);

  /// 永续/交割
  String futureType = symbolModel.futureType(context);

  /// 平空 | 30X
  String positionSideLabel = positionModel.positionSide == "LONG"
      ? context.l10n().jc_make_long
      : context.l10n().jc_make_short;

  /// 未实现盈亏只需要考虑自己的仓位
  final floatRealised = positionMath.mathFloatProfit(isMathOwn: true).decimal;

  ///
  String value = "--";
  // RWA 合约以 U 本位结算，分享盈亏沿用计价币精度。
  if (coinType == MSXKlineMarketType.uType ||
      coinType == MSXKlineMarketType.rwaFutures ||
      coinType == MSXKlineMarketType.simUType ||
      coinType == MSXKlineMarketType.forceType ||
      coinType == MSXKlineMarketType.deUType) {
    value = formatShareProfit(floatRealised,
        scale: symbolModel.quoteCoinDisplayPrecision);
  } else if (coinType == MSXKlineMarketType.cType ||
      coinType == MSXKlineMarketType.simCType ||
      coinType == MSXKlineMarketType.deCType) {
    value = formatShareProfit(floatRealised,
        scale: symbolModel.baseCoinDisplayPrecision);
  }

  /// 收益率 = 未实现盈亏 / 逐仓保证金，保证金缺失时为 0
  final rate_100 =
      shareRoiPercent(floatRealised, positionModel.isolatedMargin.decimal);
  String futuresRoiValue = formatShareRoi(rate_100);

  late String titleLabelName = "";
  late String? newPriceText = "";
  // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
  final latestSymbol = symbolModel.symbol;
  final latestPrice = ref.read(futuresStateProvider(type: coinType)
      .select((v) => v.latestTradeOrTickerPriceFor(latestSymbol)));
  final markPriceM = ref.read(futuresStateProvider(type: coinType)
      .select((v) => v.allMarkPriceMap))[symbolModel.symbol];
  if (priceType == MSXJCCoinSelectedPrice.MARK) {
    titleLabelName = context.l10n().futures_mark_price;
    newPriceText = markPriceM?.p.decimal.formatString(digits: pricePrecision);
  } else {
    titleLabelName = context.l10n().jc_last_price;
    newPriceText = latestPrice.decimal.formatString(digits: pricePrecision);
  }

  /// 用户信息
  late MSXProfileInfo profileInfoM = ref.read(futuresStateProvider(type: coinType)
      .select((value) => value.profileInfoM));

  /// 开仓价格
  late String openPrice = positionModel.entryPrice
          .toDecimalString(minDigits: pricePrecision, scale: pricePrecision) ??
      "--";

  final positionType = positionModel.positionType == "CROSSED"
      ? context.l10n().full_warehouse
      : context.l10n().futures_isolated;
  var bean = MSXJCFuturesShareModel(
      positionSide: positionModel.positionSide,
      positionSideLabel: positionSideLabel,
      positionTypeLabel: positionType,
      floatRealised: floatRealised,
      title: title,
      futureType: futureType,
      leverage: positionModel.leverage,
      futuresRoiValue: futuresRoiValue,
      rawRoi: rate_100,
      value: value,
      buySymble: symbolModel.buySymble,
      openPrice: openPrice,
      titleLabelName: titleLabelName,
      newPriceText: newPriceText ?? "--",
      inviteCode: profileInfoM.inviteCode ?? "",
      inviteCodeImage:
          MSXInvitationUtils.getInvitationUrl(profileInfoM.inviteCode ?? ""),
      symbol: symbolModel.symbol,
      qrAddress: MSXInvitationUtils.getContractShareUrl(
          profileInfoM.inviteCode ?? "", symbolModel.symbol, coinType));
  return bean;
}

/// 多仓位分享
MSXJCFuturesShareModel shareModelList(
  WidgetRef ref,
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required MSXJCCoinSelectedPrice priceType,
  required List<MSXFuturesPositionModel> modelList,
}) {
  // 总保证金
  Decimal marginSum = Decimal.zero;
  // 总收益
  Decimal profitSum = Decimal.zero;

  modelList.forEachIndexed((index, item) {
    ///
    final positionMath =
        MSXFuturesPositionMath(coinType: coinType, position: item);

    // 累加每个仓位保证金
    marginSum += item.isolatedMargin.decimal;

    // 累加每个仓位的浮动盈亏
    profitSum += positionMath.mathFloatProfit(isMathOwn: true).decimal;
  });

  final value =
      formatShareProfit(profitSum, scale: 4, mode: MSXRoundingMode.floor);

  final rate_100 = shareRoiPercent(profitSum, marginSum);
  final futuresRoiValue = formatShareRoi(rate_100, mode: MSXRoundingMode.floor);

  late String titleLabelName = "";
  late String? newPriceText = "";

  // 用户信息
  late MSXProfileInfo profileInfoM = ref.read(futuresStateProvider(type: coinType)
      .select((value) => value.profileInfoM));

  var bean = MSXJCFuturesShareModel(
    positionSide: '',
    positionSideLabel: '',
    floatRealised: profitSum,
    title: '',
    futureType: '',
    leverage: 0,
    futuresRoiValue: futuresRoiValue,
    rawRoi: rate_100,
    value: value,
    buySymble: 'USDT',
    openPrice: '',
    titleLabelName: titleLabelName,
    newPriceText: newPriceText,
    inviteCode: profileInfoM.inviteCode ?? "",
    inviteCodeImage:
        MSXInvitationUtils.getInvitationUrl(profileInfoM.inviteCode ?? ""),
    symbol: '',
    qrAddress: MSXInvitationUtils.getContractShareUrl(
        profileInfoM.inviteCode ?? "", null, coinType),
    positions: modelList.length,
  );
  return bean;
}

MSXJCFuturesShareModel shareModelWithOrderModel(
  WidgetRef ref,
  BuildContext context,
  MSXKlineMarketType coinType,
  MSXJCCoinSelectedPrice priceType,
  MSXFuturesOrderModel orderModel,
  Decimal marginFrozen,
) {
  ///
  MSXFuturesSymbolModel symbolModel = MSXFuturesDataCenter.getSymbolModel(
      coinType: coinType, symbol: orderModel.symbol);
  final pricePrecision = symbolModel.pricePrecision;

  /// BTCUSDT
  String title = symbolModel.showName(context);
  // 永续/交割
  String futureType = symbolModel.futureType(context);

  /// 平空 | 30X
  String positionSideLabel = orderModel.positionSide == "LONG"
      ? context.l10n().jc_make_long
      : context.l10n().jc_make_short;

  /// 已平仓收益
  final floatRealised = orderModel.closeProfit.decimal;

  ///
  String value = "--";
  // RWA 合约以 U 本位结算，分享盈亏沿用计价币精度。
  if (coinType == MSXKlineMarketType.uType ||
      coinType == MSXKlineMarketType.rwaFutures ||
      coinType == MSXKlineMarketType.simUType ||
      coinType == MSXKlineMarketType.forceType ||
      coinType == MSXKlineMarketType.deUType) {
    value = formatShareProfit(floatRealised,
        scale: symbolModel.quoteCoinDisplayPrecision,
        mode: MSXRoundingMode.floor);
  } else if (coinType == MSXKlineMarketType.cType ||
      coinType == MSXKlineMarketType.simCType ||
      coinType == MSXKlineMarketType.deCType) {
    value = formatShareProfit(floatRealised,
        scale: symbolModel.baseCoinDisplayPrecision,
        mode: MSXRoundingMode.floor);
  }

  /// 收益率 = 已平仓收益 / 冻结保证金
  final rate_100 = shareRoiPercent(floatRealised, marginFrozen);
  String futuresRoiValue = formatShareRoi(rate_100);

  late String titleLabelName = "";
  late String? newPriceText = "";
  // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
  final latestSymbol = symbolModel.symbol;
  final latestPrice = ref.read(futuresStateProvider(type: coinType)
      .select((v) => v.latestTradeOrTickerPriceFor(latestSymbol)));
  final markPriceM = ref.read(futuresStateProvider(type: coinType)
      .select((v) => v.allMarkPriceMap))[symbolModel.symbol];
  if (priceType == MSXJCCoinSelectedPrice.MARK) {
    titleLabelName = context.l10n().futures_mark_price;
    newPriceText = markPriceM?.p.decimal.formatString(digits: pricePrecision);
  } else {
    titleLabelName = context.l10n().jc_last_price;
    newPriceText = latestPrice.decimal.formatString(digits: pricePrecision);
  }

  /// 用户信息
  late MSXProfileInfo profileInfoM = ref.read(futuresStateProvider(type: coinType)
      .select((value) => value.profileInfoM));

  /// 开仓价格
  late String openPrice = orderModel.avgPrice
          .toDecimalString(minDigits: pricePrecision, scale: pricePrecision) ??
      "--";
  var bean = MSXJCFuturesShareModel(
      positionSide: orderModel.positionSide,
      positionSideLabel: positionSideLabel,
      floatRealised: floatRealised,
      title: title,
      futureType: futureType,
      leverage: orderModel.leverage,
      futuresRoiValue: futuresRoiValue,
      rawRoi: rate_100,
      value: value,
      buySymble: symbolModel.buySymble,
      openPrice: openPrice,
      titleLabelName: titleLabelName,
      newPriceText: newPriceText ?? "--",
      inviteCode: profileInfoM.inviteCode ?? "",
      inviteCodeImage:
          MSXInvitationUtils.getInvitationUrl(profileInfoM.inviteCode ?? ""),
      symbol: symbolModel.symbol,
      qrAddress: MSXInvitationUtils.getContractShareUrl(
          profileInfoM.inviteCode ?? "", symbolModel.symbol, coinType));
  return bean;
}

// 仓位历史的分享
MSXJCFuturesShareModel shareModelWithPositionHistoryModel(
  WidgetRef ref,
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required MSXJCCoinSelectedPrice priceType,
  required MSXJCPositionHistoryModel model,
  required MSXFuturesSymbolModel? symbolModel,
}) {
  if (symbolModel == null) {
    symbolModel = MSXFuturesDataCenter.getSymbolModel(
        coinType: coinType, symbol: model.symbol!);
  }
  // 保证金
  final marginFrozen =
      model.releaseMargin(coinType: coinType, symbolModel: symbolModel);
  //
  final pricePrecision = symbolModel.pricePrecision;
  // BTCUSDT
  final title = symbolModel.showName(context);
  // 永续/交割
  final futureType = symbolModel.futureType(context);
  // 平空 | 30X
  late String positionSideLabel = model.positionSide == "LONG"
      ? context.l10n().jc_make_long
      : context.l10n().jc_make_short;
  // 已平仓收益
  final floatRealised = (model.closeProfit ?? '').decimal;
  //
  late String value = "--";
  // RWA 合约以 U 本位结算，分享盈亏沿用计价币精度。
  if (coinType == MSXKlineMarketType.uType ||
      coinType == MSXKlineMarketType.rwaFutures ||
      coinType == MSXKlineMarketType.simUType ||
      coinType == MSXKlineMarketType.forceType ||
      coinType == MSXKlineMarketType.deUType) {
    value = formatShareProfit(floatRealised,
        scale: symbolModel.quoteCoinDisplayPrecision,
        mode: MSXRoundingMode.floor);
  } else if (coinType == MSXKlineMarketType.cType ||
      coinType == MSXKlineMarketType.simCType ||
      coinType == MSXKlineMarketType.deCType) {
    value = formatShareProfit(floatRealised,
        scale: symbolModel.baseCoinDisplayPrecision,
        mode: MSXRoundingMode.floor);
  }

  // 收益率 = 已平仓收益 / 释放保证金
  final rate_100 = shareRoiPercent(floatRealised, marginFrozen);
  final futuresRoiValue = formatShareRoi(rate_100, mode: MSXRoundingMode.floor);

  late String titleLabelName = "";
  late String? newPriceText = "";
  // 最新价展示和估算与盘口共用价格来源；当前币对随最近成交刷新。
  final latestSymbol = symbolModel.symbol;
  final latestPrice = ref.read(futuresStateProvider(type: coinType)
      .select((v) => v.latestTradeOrTickerPriceFor(latestSymbol)));
  final markPriceM = ref.read(futuresStateProvider(type: coinType)
      .select((v) => v.allMarkPriceMap))[symbolModel.symbol];
  if (priceType == MSXJCCoinSelectedPrice.MARK) {
    titleLabelName = context.l10n().futures_mark_price;
    newPriceText = markPriceM?.p.decimal.formatString(digits: pricePrecision);
  } else {
    titleLabelName = context.l10n().jc_last_price;
    newPriceText = latestPrice.decimal.formatString(digits: pricePrecision);
  }
  // 用户信息
  late MSXProfileInfo profileInfoM = ref.read(futuresStateProvider(type: coinType)
      .select((value) => value.profileInfoM));
  // 平仓价格
  late String closePrice =
      model.closePrice?.toDecimalString(scale: pricePrecision) ?? "--";
  if ((model.force ?? false) &&
      (model.liqPrice?.decimal ?? Decimal.zero) > Decimal.zero) {
    closePrice = model.liqPrice?.toDecimalString(scale: pricePrecision) ?? "--";
  }

  var bean = MSXJCFuturesShareModel(
      positionSide: model.positionSide!,
      positionSideLabel: positionSideLabel,
      floatRealised: floatRealised,
      title: title,
      futureType: futureType,
      leverage: model.startLeverage ?? 0,
      futuresRoiValue: futuresRoiValue,
      rawRoi: rate_100,
      value: value,
      buySymble: symbolModel.buySymble,
      openPrice: closePrice,
      titleLabelName: titleLabelName,
      newPriceText: newPriceText ?? "--",
      inviteCode: profileInfoM.inviteCode ?? "",
      inviteCodeImage:
          MSXInvitationUtils.getInvitationUrl(profileInfoM.inviteCode ?? ""),
      symbol: symbolModel.symbol,
      qrAddress: MSXInvitationUtils.getContractShareUrl(
          profileInfoM.inviteCode ?? "", symbolModel.symbol, coinType));
  return bean;
}

// 多历史仓位分享
MSXJCFuturesShareModel shareHistoryModelList(
  WidgetRef ref,
  BuildContext context, {
  required MSXKlineMarketType coinType,
  required MSXJCCoinSelectedPrice priceType,
  required List<MSXJCPositionHistoryModel> modelList,
}) {
  // 总保证金
  Decimal marginSum = 0.decimal;
  // 总收益
  Decimal profitSum = Decimal.zero;
  modelList.forEachIndexed((index, item) {
    var symbolModel = MSXFuturesDataCenter.getSymbolModel(
        coinType: coinType, symbol: item.symbol!);
    // 保证金
    marginSum +=
        item.releaseMargin(coinType: coinType, symbolModel: symbolModel);
    // 已实现盈亏
    profitSum += (item.closeProfit ?? '').decimal;
  });
  final value =
      formatShareProfit(profitSum, scale: 4, mode: MSXRoundingMode.floor);

  final rate_100 = shareRoiPercent(profitSum, marginSum);
  final futuresRoiValue = formatShareRoi(rate_100, mode: MSXRoundingMode.floor);

  late String titleLabelName = "";
  late String? newPriceText = "";

  // 用户信息
  late MSXProfileInfo profileInfoM = ref.read(futuresStateProvider(type: coinType)
      .select((value) => value.profileInfoM));

  var bean = MSXJCFuturesShareModel(
    positionSide: '',
    positionSideLabel: '',
    floatRealised: profitSum,
    title: '',
    futureType: '',
    leverage: 0,
    futuresRoiValue: futuresRoiValue,
    rawRoi: rate_100,
    value: value,
    buySymble: 'USDT',
    openPrice: '',
    titleLabelName: titleLabelName,
    newPriceText: newPriceText,
    inviteCode: profileInfoM.inviteCode ?? "",
    inviteCodeImage:
        MSXInvitationUtils.getInvitationUrl(profileInfoM.inviteCode ?? ""),
    symbol: '',
    qrAddress: MSXInvitationUtils.getContractShareUrl(
        profileInfoM.inviteCode ?? "", null, coinType),
    positions: modelList.length,
  );
  return bean;
}

/// 分享弹框 type(分享的类型1：持仓页面，2：历史委托)
bool isBottomSheetOpen = false;

void showShareDialog({
  required BuildContext context,
  required MSXFuturesShareType type,
  required MSXJCFuturesShareModel bean,
  required int shareTime,
  required String priceText,
  MSXKlineMarketType coinType = MSXKlineMarketType.uType,
  bool isCopyTrade = false,
  MSXUserInfoModel? shareUserInfo, // 分享的用户信息，不传则使用登录用户信息
}) {
  if (!isBottomSheetOpen) {
    isBottomSheetOpen = true;
    showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MSXFuturesSharePage(
          type,
          bean,
          DateFormat('yyyy-MM-dd HH:mm')
              .format(DateTime.fromMillisecondsSinceEpoch(shareTime)),
          priceText,
          shareUserInfo,
          coinType: coinType,
          isCopyTrade: isCopyTrade,
        );
      },
    ).whenComplete(() {
      // 当底部弹出框关闭时，将标志位设置为false
      isBottomSheetOpen = false;
    });
  }
}

class MSXFuturesSharePage extends ConsumerStatefulWidget {
  final MSXFuturesShareType type;
  final MSXJCFuturesShareModel bean;
  final String shareTime;
  final String priceText;
  final MSXUserInfoModel? shareUserInfo; // 分享的用户信息，不传则使用登录用户信息
  final MSXKlineMarketType coinType;
  final bool isCopyTrade; // 是否是跟单的分享
  const MSXFuturesSharePage(
    this.type,
    this.bean,
    this.shareTime,
    this.priceText,
    this.shareUserInfo, {
    Key? key,
    this.coinType = MSXKlineMarketType.uType,
    required this.isCopyTrade,
    this.moreImageCapture,
    this.moreImageShare,
  }) : super(key: key);

  /// 系统分享截图依赖；默认截取当前海报，测试可隔离渲染引擎。
  final Future<Uint8List?> Function()? moreImageCapture;

  /// 系统分享依赖；默认使用原生分享面板，测试可校验提交参数。
  final MSXSystemImageShare? moreImageShare;

  @override
  ConsumerState<MSXFuturesSharePage> createState() => MSX_FuturesSharePage();
}

class MSX_FuturesSharePage extends ConsumerState<MSXFuturesSharePage> {
  final ScreenshotController _screenshotController = ScreenshotController();

  /// 分享信息中的盈亏与收益率可多选，默认只选中盈亏；至少保留一项。
  bool _showPNL = true;
  bool _showRoi = false;

  /// 跟单分享专属选项，默认全部展示，与改版前一致。
  /// leader：_copyShowRoi 控制「总收益」；跟单员：杠杆、收益额、价格各自独立开关。
  bool _copyShowRoi = true;
  bool _copyShowLeverage = true;
  bool _copyShowPNL = true;
  bool _copyShowPrice = true;

  MSXKlineMarketType get coinType {
    return widget.coinType;
  }

  String _buildShareText() {
    final code = widget.bean.inviteCode;
    final codeLine =
        code.isNotEmpty ? '${context.l10n().jc_invitation_code}: $code\n' : '';
    final url = _buildShareUrl();
    return '立即加入MSX\n和我一起开启财富之旅\n$codeLine$url';
  }

  String _buildShareUrl() {
    if (widget.bean.qrAddress.isNotEmpty) {
      return widget.bean.qrAddress;
    }
    if (widget.bean.inviteCodeImage.isNotEmpty) {
      return widget.bean.inviteCodeImage;
    }
    return MSXInvitationUtils.getInvitationUrl(widget.bean.inviteCode);
  }

  void _onTelegram() {
    final text = _buildShareText();
    final url = _buildShareUrl();
    MSXHostAppRepository().shareToTelegram(text: text, url: url);
  }

  void _onX() {
    final text = _buildShareText();
    MSXHostAppRepository().shareToX(text: text);
  }

  void _onCopy() {
    final text = _buildShareText();
    MSXHostAppRepository().copyShareText(context, text);
  }

  Future<void> _capture(void Function(Uint8List value) func,
      {Future<Uint8List?> Function()? capture}) async {
    try {
      final value = await (capture?.call() ?? _screenshotController.capture());
      if (value != null) {
        func(value);
      }
    } catch (e) {
      logger.e('Futures share screenshot capture error: $e');
    }
  }

  void _save(Uint8List value) async {
    try {
      MSXLoading.show();
      final success = await MSXHostAppRepository()
          .hostAppInfoApi
          .downloadImg(uint8ListTob64(value));
      MSXLoading.dismiss();
      if (success && mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      MSXLoading.dismiss();
    }
  }

  // 仅“更多”通过系统分享发送海报和当前完整文案，其他动作沿用各自流程。
  void _share(Uint8List value) {
    if (!mounted) return;
    final text = _buildShareText();
    Navigator.of(context).pop();
    final rootContext = Global.navigatorKey.currentContext;
    if (rootContext != null) {
      (widget.moreImageShare ?? MSXShareHelper.shareImageBytes)(
        context: rootContext,
        bytes: value,
        text: text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 顶部居中指示条
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 10, bottom: 12),
                  width: 33,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD2D5DC),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // 标题：分享
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  context.l10n().share,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // 海报卡片
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Screenshot(
                  controller: _screenshotController,
                  child: _buildPoster(),
                ),
              ),
              const SizedBox(height: 8),
              // 分享的信息选项行：跟单与普通持仓的可选项不同
              widget.isCopyTrade
                  ? _buildCopyTradeShareInfoSection()
                  : _buildShareInfoSection(),
              // 底部分享动作栏（复用 MSXShareBottomActionWidget）
              MSXShareBottomActionWidget(
                actions: [
                  MSXShareActionItem.telegram(onTap: _onTelegram),
                  MSXShareActionItem.x(onTap: _onX),
                  MSXShareActionItem.copy(onTap: _onCopy),
                  MSXShareActionItem.save(onTap: () => _capture(_save)),
                  MSXShareActionItem.more(
                    onTap: () => _capture(_share, capture: widget.moreImageCapture)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 海报：跟单入口使用跟单海报（跟单标题、多空/仓位类型、收益率、收益额、价格），
  /// 其余入口使用合约持仓海报。
  Widget _buildPoster() {
    if (widget.isCopyTrade) {
      return copyTradeShareWidget(
        context: context,
        leverage: true,
        type: widget.type,
        bean: widget.bean,
        priceText: widget.priceText,
        // 亏损使用第二张背景，与改版前一致
        bg: widget.bean.rawRoi < Decimal.zero
            ? MsximageAsset.assetWebpMsxFuturesSharePosterBg2
            : MsximageAsset.assetWebpMsxFuturesSharePosterBg1,
        showLeverage: _copyShowLeverage,
        showPNL: _copyShowPNL,
        showPrice: _copyShowPrice,
        showRoi: _copyShowRoi,
        shareUserInfo: widget.shareUserInfo,
      );
    }
    return futuresPositionShareWidget(
      context: context,
      leverage: true,
      type: widget.type,
      bean: widget.bean,
      shareTime: widget.shareTime,
      priceText: widget.priceText,
      showPNL: _showPNL,
      showRoi: _showRoi,
      shareUserInfo: widget.shareUserInfo,
    );
  }

  /// 跟单分享选项：带单员只可切换「总收益」，跟单员可分别切换杠杆、收益额和价格。
  /// 各选项相互独立（多选），与改版前的跟单分享行为一致。
  Widget _buildCopyTradeShareInfoSection() {
    final l10n = context.l10n();
    final List<Widget> items;
    if (widget.type == MSXFuturesShareType.leader) {
      items = [
        _buildCheckboxItem(
          label: l10n.futures_total_revenue,
          isSelected: _copyShowRoi,
          key: const Key('msx_copy_trade_share_checkbox_roi'),
          onTap: () => setState(() => _copyShowRoi = !_copyShowRoi),
        ),
      ];
    } else {
      items = [
        _buildCheckboxItem(
          label: l10n.ct_share_show_lever,
          isSelected: _copyShowLeverage,
          key: const Key('msx_copy_trade_share_checkbox_leverage'),
          onTap: () => setState(() => _copyShowLeverage = !_copyShowLeverage),
        ),
        _buildCheckboxItem(
          label: l10n.display_pnl,
          isSelected: _copyShowPNL,
          key: const Key('msx_copy_trade_share_checkbox_pnl'),
          onTap: () => setState(() => _copyShowPNL = !_copyShowPNL),
        ),
        _buildCheckboxItem(
          label: l10n.ct_share_show_price,
          isSelected: _copyShowPrice,
          key: const Key('msx_copy_trade_share_checkbox_price'),
          onTap: () => setState(() => _copyShowPrice = !_copyShowPrice),
        ),
      ];
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Wrap(spacing: 20, runSpacing: 8, children: items),
    );
  }

  Widget _buildShareInfoSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          const Text(
            '分享的信息',
            style: TextStyle(
              color: Color(0xFF87909F),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const Spacer(),
          // 盈亏与收益率相互独立，可同时勾选；取消最后一个已选项时忽略，避免海报无主值
          _buildCheckboxItem(
            label: '亏盈',
            isSelected: _showPNL,
            key: const Key('msx_futures_share_checkbox_pnl'),
            onTap: () {
              if (_showPNL && !_showRoi) return;
              setState(() => _showPNL = !_showPNL);
            },
          ),
          const SizedBox(width: 20),
          _buildCheckboxItem(
            label: '收益率',
            isSelected: _showRoi,
            key: const Key('msx_futures_share_checkbox_roi'),
            onTap: () {
              if (_showRoi && !_showPNL) return;
              setState(() => _showRoi = !_showRoi);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCheckboxItem({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    Key? key,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: isSelected ? Colors.black : Colors.transparent,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(
                  color: isSelected ? Colors.black : const Color(0xFFD2D5DC),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      size: 12,
                      color: Colors.white,
                    )
                  : null,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: Colors.black,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
