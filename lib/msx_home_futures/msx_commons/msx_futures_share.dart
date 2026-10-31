import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:intl/intl.dart';
import 'package:rive/rive.dart' as rive;
import 'package:screenshot/screenshot.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_copy_trade_share_widget.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_position_share_widget.dart';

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
  double floatRealised =
      positionMath.mathFloatProfit(isMathOwn: true).toDouble();

  ///
  String value = "--";
  if (coinType == MSXKlineMarketType.uType ||
      coinType == MSXKlineMarketType.simUType ||
      coinType == MSXKlineMarketType.forceType ||
      coinType == MSXKlineMarketType.deUType) {
    late int maxF = symbolModel.quoteCoinDisplayPrecision;
    value =
        floatRealised.toString().toDecimalString(minDigits: maxF, scale: maxF)!;
  } else if (coinType == MSXKlineMarketType.cType ||
      coinType == MSXKlineMarketType.simCType ||
      coinType == MSXKlineMarketType.deCType) {
    late int maxF = symbolModel.baseCoinDisplayPrecision;
    value =
        floatRealised.toString().toDecimalString(minDigits: maxF, scale: maxF)!;
  }
  value = floatRealised < 0 ? value : "+$value";

  ///
  double rate_100 = positionModel.isolatedMargin.isNullOrEmpty
      ? 0
      : (floatRealised / positionModel.isolatedMargin.toDouble()) * 100;
  String futuresRoiValue =
      "${rate_100.toDecimalString(minDigits: 2, scale: 2) ?? "0.00"}%";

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
  double marginSum = 0;
  // 总收益
  double profitSum = 0;

  modelList.forEachIndexed((index, item) {
    ///
    final positionMath =
        MSXFuturesPositionMath(coinType: coinType, position: item);

    // 累加每个仓位保证金
    marginSum +=
        item.isolatedMargin.isNullOrEmpty ? 0 : item.isolatedMargin.toDouble();

    // 累加每个仓位的浮动盈亏
    profitSum += positionMath.mathFloatProfit(isMathOwn: true).toDouble();
  });

  ///
  String value = "--";
  value = profitSum
      .toString()
      .toDecimalString(minDigits: 4, scale: 4, mode: MSXRoundingMode.floor)!;
  value = profitSum < 0 ? value : "+$value";

  final rate_100 =
      marginSum == 0.decimal ? 0 : (profitSum / marginSum.toDouble()) * 100;
  final futuresRoiValue =
      "${rate_100.toDecimalString(minDigits: 2, scale: 2, mode: MSXRoundingMode.floor) ?? "0.00"}%";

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
    rawRoi: rate_100.toDouble(),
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

  /// 未实现盈亏只需要考虑自己的仓位
  double floatRealised = orderModel.closeProfit.toDouble();

  ///
  String value = "--";
  if (coinType == MSXKlineMarketType.uType ||
      coinType == MSXKlineMarketType.simUType ||
      coinType == MSXKlineMarketType.forceType ||
      coinType == MSXKlineMarketType.deUType) {
    late int maxF = symbolModel.quoteCoinDisplayPrecision;
    value = floatRealised.toString().toDecimalString(
        minDigits: maxF, scale: maxF, mode: MSXRoundingMode.floor)!;
  } else if (coinType == MSXKlineMarketType.cType ||
      coinType == MSXKlineMarketType.simCType ||
      coinType == MSXKlineMarketType.deCType) {
    late int maxF = symbolModel.baseCoinDisplayPrecision;
    value = floatRealised.toString().toDecimalString(
        minDigits: maxF, scale: maxF, mode: MSXRoundingMode.floor)!;
  }
  value = floatRealised < 0 ? value : "+$value";

  ///
  double rate_100 = marginFrozen == 0.decimal
      ? 0
      : (orderModel.closeProfit.toDouble() / marginFrozen.toDouble()) * 100;
  String futuresRoiValue =
      "${rate_100.toDecimalString(minDigits: 2, scale: 2) ?? "0.00"}%";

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
  // 未实现盈亏只需要考虑自己的仓位
  final floatRealised = model.closeProfit?.toDouble() ?? 0;
  //
  late String value = "--";
  if (coinType == MSXKlineMarketType.uType ||
      coinType == MSXKlineMarketType.simUType ||
      coinType == MSXKlineMarketType.forceType ||
      coinType == MSXKlineMarketType.deUType) {
    late int maxF = symbolModel!.quoteCoinDisplayPrecision;
    value = floatRealised.toString().toDecimalString(
        minDigits: maxF, scale: maxF, mode: MSXRoundingMode.floor)!;
  } else if (coinType == MSXKlineMarketType.cType ||
      coinType == MSXKlineMarketType.simCType ||
      coinType == MSXKlineMarketType.deCType) {
    late int maxF = symbolModel!.baseCoinDisplayPrecision;
    value = floatRealised.toString().toDecimalString(
        minDigits: maxF, scale: maxF, mode: MSXRoundingMode.floor)!;
  }
  value = floatRealised < 0 ? value : "+$value";

  final closeProfit = model.closeProfit?.toDouble() ?? 0;
  final rate_100 = marginFrozen == 0.decimal
      ? 0
      : (closeProfit / marginFrozen.toDouble()) * 100;
  final futuresRoiValue =
      "${rate_100.toDecimalString(minDigits: 2, scale: 2, mode: MSXRoundingMode.floor) ?? "0.00"}%";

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
      rawRoi: rate_100.toDouble(),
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
  double profitSum = 0;
  modelList.forEachIndexed((index, item) {
    var symbolModel = MSXFuturesDataCenter.getSymbolModel(
        coinType: coinType, symbol: item.symbol!);
    // 保证金
    marginSum +=
        item.releaseMargin(coinType: coinType, symbolModel: symbolModel);
    // 已实现盈亏
    profitSum += item.closeProfit?.toDouble() ?? 0;
  });
  late String value = "--";
  value = profitSum
      .toString()
      .toDecimalString(minDigits: 4, scale: 4, mode: MSXRoundingMode.floor)!;
  value = profitSum < 0 ? value : "+$value";

  final rate_100 =
      marginSum == 0.decimal ? 0 : (profitSum / marginSum.toDouble()) * 100;
  final futuresRoiValue =
      "${rate_100.toDecimalString(minDigits: 2, scale: 2, mode: MSXRoundingMode.floor) ?? "0.00"}%";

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
    rawRoi: rate_100.toDouble(),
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

///分享弹框 type(分享的类型1：持仓页面，2：历史委托)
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
        enableDrag: false,
        context: context,
        backgroundColor: context.cvColors().maskBackground,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
        builder: (context) {
          return MSXFuturesSharePage(
              type,
              bean,
              DateFormat('yyyy-MM-dd HH:mm')
                  .format(DateTime.fromMillisecondsSinceEpoch(shareTime)),
              priceText,
              shareUserInfo,
              coinType: coinType, isCopyTrade: isCopyTrade);
        }).whenComplete(() {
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
  }) : super(key: key);

  @override
  ConsumerState<MSXFuturesSharePage> createState() => MSX_FuturesSharePage();
}

class MSX_FuturesSharePage extends ConsumerState<MSXFuturesSharePage> {
  bool leverage = true;
  bool price = true;

  // MSXJCCoinSelectedPrice priceTypeData = MSXJCCoinSelectedPrice.NEW;
  final ScreenshotController _screenshotController = ScreenshotController();

  List<String> posterList = [
    MsximageAsset.assetWebpMsxFuturesSharePosterBg1,
    MsximageAsset.assetWebpMsxFuturesSharePosterBg2,
  ];

  var currPosterIndex = 0;

  /// 缓存
  // final _localDataStore = LocalDataStore();

  MSXKlineMarketType get coinType {
    return widget.coinType;
  }

  /// 需要分享的海报
  late Widget poster;
  Uint8List? currPosterUint8List = null;
  var _showPopup = false;
  var _showUserInfo = true;
  var _showPNL = true;
  bool _showLeverage = true;
  bool _showPrice = true;
  bool _showRoi = true;

  late rive.FileLoader fileLoader;
  rive.ViewModelInstanceAssetImage? imageProperty = null;

  late rive.ViewModelInstance viewModelInstance;

  @override
  void initState() {
    super.initState();
    fileLoader = rive.FileLoader.fromAsset(
      MsximageAsset.assetRivMsxRiveShareImage,
      riveFactory: rive.Factory.flutter,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.bean.rawRoi < 0) {
      currPosterIndex = 1;
      _showPopup = true;
    } else {
      _showPopup = true;
      //_buildPoster();
    }
  }

  @override
  void dispose() {
    fileLoader.dispose();
    imageProperty?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
      },
      child: Container(
        color: Colors.transparent,
        child: Stack(
          children: [
            // 分享截图的内容
            // 收益率<0 加载海报widget
            Align(
              alignment: Alignment.topCenter,
              child: GestureDetector(
                onTap: () {},
                child: Padding(
                  padding: const EdgeInsets.only(top: 100),
                  child: Transform.scale(
                    scale: 0.95,
                    child: Screenshot(
                        controller: _screenshotController,
                        child: _buildShareContent()),
                  ),
                ),
              ),
            ),
            // widget.bean.rawRoi < 0
            //     ? Align(
            //         alignment: Alignment.topCenter,
            //         child: GestureDetector(
            //           onTap: () {},
            //           child: Padding(
            //             padding: EdgeInsets.only(top: 100),
            //             child: Transform.scale(
            //               scale: 0.95,
            //               child: Screenshot(
            //                   controller: _screenshotController,
            //                   child: _buildShareContent()),
            //             ),
            //           ),
            //         ),
            //       )
            //     :
            //     // 收益率>=0 加载绑定图片的动画
            //     currPosterUint8List != null
            //         ? GestureDetector(
            //             onTap: () {},
            //             child: Center(
            //               child: SizedBox(
            //                 width: 375,
            //                 child: rive.RiveWidgetBuilder(
            //                   fileLoader: fileLoader,
            //                   dataBind: rive.DataBind.auto(),
            //                   controller: (file) =>
            //                       rive.RiveWidgetController(file),
            //                   onLoaded: (state) async {
            //                     viewModelInstance = state.viewModelInstance!;
            //                     imageProperty =
            //                         viewModelInstance.image('share_image')!;
            //                     final renderImage = await rive.Factory.flutter
            //                         .decodeImage(currPosterUint8List!);
            //                     if (renderImage != null) {
            //                       imageProperty?.value = renderImage;
            //                     }
            //                     Future.delayed(Duration(milliseconds: 2000),
            //                         () {
            //                       setState(() {
            //                         _showPopup = true;
            //                       });
            //                     });
            //                   },
            //                   onFailed: (error, stackTrace) {},
            //                   builder: (context, state) {
            //                     if (state is rive.RiveFailed) {
            //                       return ErrorWidget.withDetails(
            //                         message: state.error.toString(),
            //                         error: FlutterError(state.error.toString()),
            //                       );
            //                     }
            //                     if (state is rive.RiveLoaded) {
            //                       return rive.RiveWidget(
            //                           fit: rive.Fit.contain,
            //                           controller: state.controller);
            //                     }
            //                     return const Center(
            //                         child: CircularProgressIndicator());
            //                   },
            //                 ),
            //               ),
            //             ),
            //           )
            //         : SizedBox(),

            // 底部弹窗
            AnimatedPositioned(
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              bottom: _showPopup ? 0 : -300,
              left: 0,
              right: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                opacity: _showPopup ? 1.0 : 0.0,
                child: widget.isCopyTrade
                    ? _shareCopyTradePositionBottom()
                    : _shareBottom(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future _capture(Function(Uint8List value) func) async {
   // if (widget.bean.rawRoi < 0) {
      _screenshotController.capture().then((value) {
        func(value!);
      }).onError((error, stackTrace) {
        logger.e(error.toString());
      });
    // } else {
    //   _screenshotController.captureFromWidget(poster).then((value) {
    //     func(value);
    //   }).onError((error, stackTrace) {
    //     logger.e(error.toString());
    //   });
    // }
  }

  /// 分享跟单的底部按钮
  Widget _shareCopyTradePositionBottom() {
    final List<Widget> buttons;
    if (widget.type == MSXFuturesShareType.leader) {
      buttons = [
        // 显示收益率
        MSXShareCheckbox(
          value: _showRoi,
          title: context.l10n().futures_total_revenue,
          textStyle: context.cvColors().white.s14W400,
          onChanged: (value) {
            _showRoi = !_showRoi;
            //if (widget.bean.rawRoi < 0)
              setState(() {});
            // else
            //   _buildPoster();
          },
        ),
      ];
    } else {
      buttons = [
        // 显示杠杆倍数
        MSXShareCheckbox(
          value: _showLeverage,
          title: context.l10n().ct_share_show_lever,
          textStyle: context.cvColors().white.s14W400,
          onChanged: (value) {
            _showLeverage = !_showLeverage;
            //if (widget.bean.rawRoi < 0)
              setState(() {});
            // else
            //   _buildPoster();
          },
        ),
        // 显示收益
        MSXShareCheckbox(
          value: _showPNL,
          title: context.l10n().display_pnl,
          textStyle: context.cvColors().white.s14W400,
          onChanged: (value) {
            _showPNL = !_showPNL;
            //if (widget.bean.rawRoi < 0)
              setState(() {});
            // else
            //   _buildPoster();
          },
        ),
        // 显示价格
        MSXShareCheckbox(
          value: _showPrice,
          title: context.l10n().ct_share_show_price,
          textStyle: context.cvColors().white.s14W400,
          onChanged: (value) {
            _showPrice = !_showPrice;
            //if (widget.bean.rawRoi < 0)
              setState(() {});
            // else
            //   _buildPoster();
          },
        ),
      ];
    }

    return GestureDetector(
        onTap: () {},
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: buttons,
            ),
            const SizedBox(height: 35),
            Container(
              decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8))),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 24, bottom: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _imageButton(
                            context,
                            title: context.l10n().jc_save_pic,
                            asset: MsximageAsset.assetSvgMsxFuturesShareSave,
                            onPressed: () {
                              _capture(_save);
                            },
                          ),
                          // const SizedBox(width: 44),
                          _imageButton(
                            context,
                            title: context.l10n().more,
                            asset: MsximageAsset.assetSvgMsxFuturesShareMore,
                            onPressed: () {
                              _capture(_share);
                            },
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        const SizedBox(width: 16),
                        // 切换模版
                        /*Expanded(
                            child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: 8,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgSecond,
                              borderRadius: BorderRadius.circular(30)),
                          child: Text(context.l10n().change_template,
                              style: context.cvColors().textFirst.s14W500),
                        ).onTap(() {
                          showShareTemplateDialog(context: context, currIndex: currPosterIndex)
                              .then((index) {
                            index?.let((value) {
                              setState(() {
                                currPosterIndex = value;
                                if (widget.bean.rawRoi < 0)
                                  setState(() {});
                                else
                                  _buildPoster();
                              });
                            });
                          });
                        })),*/
                        const SizedBox(width: 16),
                        Expanded(
                            child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgSecond,
                              borderRadius: BorderRadius.circular(30)),
                          child: Text(context.l10n().cancel,
                              style: context.cvColors().textFirst.s14W500),
                        ).onTap(() {
                          Navigator.pop(context);
                        })),
                        const SizedBox(width: 16),
                      ],
                    ),
                    const SizedBox(height: 20)
                  ],
                ),
              ),
            )
          ],
        ));
  }

  /// 底部 各种操作按钮 UI
  Widget _shareBottom() {
    return GestureDetector(
        onTap: () {},
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // 显示用户信息
                MSXShareCheckbox(
                  value: _showUserInfo,
                  title: context.l10n().display_user_info,
                  textStyle: context.cvColors().white.s14W400,
                  onChanged: (value) {
                    _showUserInfo = !_showUserInfo;
                    //if (widget.bean.rawRoi < 0)
                      setState(() {});
                    // else
                    //   _buildPoster();
                  },
                ),
                // 显示收益
                MSXShareCheckbox(
                  value: _showPNL,
                  title: context.l10n().display_pnl,
                  textStyle: context.cvColors().white.s14W400,
                  onChanged: (value) {
                    _showPNL = !_showPNL;
                    //if (widget.bean.rawRoi < 0)
                      setState(() {});
                    // else
                    //   _buildPoster();
                  },
                ),
              ],
            ),
            const SizedBox(height: 35),
            Container(
              decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8))),
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 24, bottom: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _imageButton(
                            context,
                            title: context.l10n().jc_save_pic,
                            asset: MsximageAsset.assetSvgMsxFuturesShareSave,
                            onPressed: () {
                              _capture(_save);
                            },
                          ),
                          // const SizedBox(width: 44),
                          _imageButton(
                            context,
                            title: context.l10n().more,
                            asset: MsximageAsset.assetSvgMsxFuturesShareMore,
                            onPressed: () {
                              _capture(_share);
                            },
                          ),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        const SizedBox(width: 16),
                        // 切换模版
                        /*Expanded(
                            child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: 8,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgSecond,
                              borderRadius: BorderRadius.circular(30)),
                          child: Text(context.l10n().change_template,
                              style: context.cvColors().textFirst.s14W500),
                        ).onTap(() {
                          showShareTemplateDialog(context: context, currIndex: currPosterIndex)
                              .then((index) {
                            index?.let((value) {
                              setState(() {
                                currPosterIndex = value;
                                if (widget.bean.rawRoi < 0)
                                  setState(() {});
                                else
                                  _buildPoster();
                              });
                            });
                          });
                        })),
                        const SizedBox(width: 16),*/
                        Expanded(
                            child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                          ),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgSecond,
                              borderRadius: BorderRadius.circular(30)),
                          child: Text(context.l10n().cancel,
                              style: context.cvColors().textFirst.s14W500),
                        ).onTap(() {
                          Navigator.pop(context);
                        })),
                        const SizedBox(width: 16),
                      ],
                    ),
                    const SizedBox(height: 20)
                  ],
                ),
              ),
            )
          ],
        ));
  }

  Widget _imageButton(
    BuildContext context, {
    required String title,
    required String asset,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            child: Center(
              child: SvgPicture.asset(
                context.asset(asset, noDark: true),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: context.cvColors().textFirst.s12W400,
          ),
        ],
      ),
    );
  }

  Widget _buildShareContent() {
    if (widget.isCopyTrade) {
      return copyTradeShareWidget(
        context: context,
        leverage: leverage,
        bean: widget.bean,
        type: widget.type,
        priceText: widget.priceText,
        bg: posterList[currPosterIndex],
        showLeverage: _showLeverage,
        showPNL: _showPNL,
        showPrice: _showPrice,
        showRoi: _showRoi,
        shareUserInfo: widget.shareUserInfo,
      );
    } else {
      return futuresPositionShareWidget(
        context: context,
        leverage: leverage,
        bean: widget.bean,
        type: widget.type,
        shareTime: widget.shareTime,
        priceText: widget.priceText,
        bg: posterList[currPosterIndex],
        showUserInfo: _showUserInfo,
        showPNL: _showPNL,
        shareUserInfo: widget.shareUserInfo,
      );
    }
  }

  void _save(Uint8List value) async {
    try {
      MSXLoading.show();
      await MSXHostAppRepository()
          .hostAppInfoApi
          .downloadImg(uint8ListTob64(value))
          .then((value) {
        if (value) {
          Navigator.of(context).pop();
        }
      });
      MSXLoading.dismiss();
    } catch (_) {
      MSXLoading.dismiss();
    }
  }

  void _share(Uint8List value) {
    MSXHostAppRepository()
        .hostAppInfoApi
        .shareSocial(2, null, uint8ListTob64(value), 2)
        .then((success) {
      if (success) {
        XCMToast.message(context.l10n().share_share_success);
      }
    });
    Navigator.of(context).pop();
  }
}
