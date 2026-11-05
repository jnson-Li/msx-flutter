import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_prefs.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_balance_model.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_balance_chart_view.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_overview_controller.dart';

/// 币币现货记录弹窗「资产」：资金历史记录。币币现货不承接充提，隐藏充值、提现，默认停在划转。
String msxSpotAssetHistoryRoute() {
  return MSXRouterManifest.spotFundsHistoryMain(
    MSXSpotFundsHistoryTag.MSXTransfer,
    includeDepositWithdraw: false,
  );
}

/// 币币现货记录弹窗「订单」：币币现货全部订单，与现货交易页底部入口一致。
String msxSpotOrderRecordsRoute() {
  return MSXRouterManifest.spotAllOrdersPage(bizType: MSXBizType.spot);
}

class MSXWalletHeadWidget extends StatefulWidget {
  const MSXWalletHeadWidget(
      {super.key,
      required this.type,
      required this.jubitWalletBalanceModel,
      required this.changeAssetStatus,
      this.overViewCall,
      this.isWaitingLoad = false});

  final int type;
  final MSXWalletBalanceModel jubitWalletBalanceModel;
  final Function changeAssetStatus;
  final Function? overViewCall;
  final bool isWaitingLoad;

  @override
  State<MSXWalletHeadWidget> createState() => MSXWalletHeadWidgetState();
}

class MSXWalletHeadWidgetState extends State<MSXWalletHeadWidget> {
  final _mController = Get.find<MSXWalletOverviewController>();

  // 记录是否已经展示过数据
  bool _hasShownData = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 检查是否已经有有效数据
    _checkIfHasData();
  }

  /// 检查是否已经有有效数据
  void _checkIfHasData() {
    final model = widget.jubitWalletBalanceModel;

    bool hasValidData = false;

    if (model.totalAssetsAmount.value.isNotEmpty &&
        model.totalAssetsAmount.value != "0.00" &&
        model.totalAssetsAmount.value != "0") {
      hasValidData = true;
    }

    if (hasValidData) {
      _hasShownData = true;
    }
  }

  /// 判断是否应该显示骨架占位
  bool get _shouldShowSkeleton {
    return widget.isWaitingLoad && !_hasShownData;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // 动态检查数据状态
      _checkIfHasData();

      return Skeletonizer(
        enabled: _shouldShowSkeleton,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              flex: widget.type == WALLET_OVERVIEW ? 7 : 9,
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () {
                        if (!widget.isWaitingLoad) {
                          widget.changeAssetStatus.call();
                        }
                      },
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                                widget.type == WALLET_CONTRACT
                                    ? context.l10n().home_total_asset_future
                                    : context.l10n().home_total_asset,
                                style: context.cvColors().textFirst.s14W400),
                             Padding(
                                padding: const EdgeInsets.all(4.0),
                                child: SvgPicture.asset(
                                  context.asset(
                                      widget.jubitWalletBalanceModel.isShowAsset.value
                                          ? MsximageAsset.assetSvgMsxIconsWalletIconSeeEyes
                                          : MsximageAsset.assetSvgMsxIconsWalletIconHideEyes,
                                      noDark: true),
                                  colorFilter: ColorFilter.mode(
                                      context.cvColors().textFirst, BlendMode.srcIn),
                                  height: MSXUIConstants.px_14,
                                  width: MSXUIConstants.px_14,
                                ),
                              ),
                          ]),
                    ),
                    const SizedBox(
                      height: MSXUIConstants.px_9,
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: AutoSizeText(
                            widget.jubitWalletBalanceModel.isShowAsset.value == true
                                ? (widget.jubitWalletBalanceModel.totalAssetsAmount.value)
                                : getHideAssetText(),
                            style: context.cvColors().textFirst.s32W600,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            minFontSize: 8,
                            maxLines: 1,
                            strutStyle: const StrutStyle(
                              forceStrutHeight: true,
                              fontSize: 32.0,
                              fontWeight: MSXFontWeightXT.w600,
                              height: 1,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () {
                            if (!widget.isWaitingLoad && widget.type != WALLET_STOCK) {
                              showCurrencyChose();
                            }
                          },
                          child: Row(
                            children: [
                              Text(
                                widget.jubitWalletBalanceModel.coinCovert.value.toUpperCase(),
                                style: context.cvColors().textFirst.s14W500,
                                strutStyle: const StrutStyle(
                                  forceStrutHeight: true,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(
                                width: MSXUIConstants.px_2,
                              ),
                              if (widget.type != WALLET_STOCK)
                                context.walletDropDownImage()
                            ],
                          ),
                        )
                      ],
                    ),
                    const SizedBox(
                      height: MSXUIConstants.px_8,
                    ),
                    Text(
                        widget.jubitWalletBalanceModel.isShowAsset.value == true
                            ? "≈${getFiatSymbol(widget.jubitWalletBalanceModel.fiatConvert.value)}${widget.jubitWalletBalanceModel.totalAssetsConvertAmount.value}"
                            : "≈${getFiatSymbol(widget.jubitWalletBalanceModel.fiatConvert.value)}${getHideAssetText()}",
                        style: context.cvColors().textThird.s12W400),
                  ],
              ),
            ),
            Flexible(
              flex: widget.type == WALLET_OVERVIEW ? 3 : 1,
              child: _getHeadRightWidget(),
            )
          ],
        ).intoPadding(
          padding: EdgeInsets.only(
              top: widget.type == WALLET_STOCK ? MSXUIConstants.px_16 : MSXUIConstants.px_24,
              left: MSXUIConstants.commonPageMarginPro,
              right: MSXUIConstants.commonPageMarginPro,
              bottom: MSXUIConstants.px_12),
        ),
      );
    });
  }

  ///todo折线图头部右边布局
  Widget _getHeadRightWidget() {
    if (widget.type == WALLET_OVERVIEW) {
      return getChartPic();
      return const SizedBox();
    } else {
      return InkWell(
          onTap: () {
            if (!widget.isWaitingLoad) {
              _pushRecordPage();
            }
          },
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsOrderHistory,
                noDark: true),
            width: MSXUIConstants.px_20,
            height: MSXUIConstants.px_20,
            colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
          ));
    }
  }

  Widget getChartPic() {
    if (widget.jubitWalletBalanceModel.kCartType.value == 0) {
      return InkWell(
          onTap: () {
            if (!widget.isWaitingLoad && widget.overViewCall != null) {
              widget.overViewCall!.call();
            }
          },
          child: SizedBox(
            width: 84,
            height: 64,
            child: Visibility(
              visible: !_mController.initTrendItems.isEmptyOrNull,
              child: MSXBalanceChartView(
                controllerTag: 'assets_head_chart',
                initDataType: _mController.balanceChartInitType.value,
                onlyChartDisplaySize: const Size(86, 64),
                onlyChartDisplay: true,
                renderLineColor: MSXJCBaseColor.primary5,
                initTrendItems: _mController.initTrendItems ?? [],
              ),
            ),
          ));
    } else {
      return const SizedBox(
        width: 100,
        height: 100,
      );
    }
  }

  ///跳转历史
  void _pushRecordPage() {
    ///现货
    if (widget.type == WALLET_SPOT) {
      if (!MSXUserInfoManager().isLogin()) {
        pushToLogin();
        return;
      }
      showWalletRecordEntrySheet(
        context,
        onAssets: () => context.push(msxSpotAssetHistoryRoute()),
        onOrders: () => context.push(msxSpotOrderRecordsRoute()),
      );
    }

    ///合约
    else if (widget.type == WALLET_CONTRACT) {
      pushFuturesUFundingRecords(index: 3);
    } else if (widget.type == WALLET_STOCK) {
      pushFundingRecords(context, index: MSXSpotFundsHistoryTag.MSXTransfer);
    } else if (widget.type == WALLET_FINANCIA) {
      pushFinanceFundingRecords(context);
    } else if (widget.type == WALLET_ONCHAIN) {
      pushChainRecords(context);
    } else if (widget.type == WALLET_FOUNDS) {
      context.push(MSXPayRouterManifest.MSXPayTransferRecordPage);
    }
  }

  //设置金额显示状态
  void changeAssetStatus(bool isShowAsset) {
    MSXWalletPrefs.setAssetIsEyes(isShowAsset);
    gettingStatus();
  }

  //获取金额显示状态
  void gettingStatus() async {
    MSXWalletPrefs.getAssetIsEyes().then((value) {
      if (value == null) {
        widget.jubitWalletBalanceModel.isShowAsset.value = true;
        changeAssetStatus(widget.jubitWalletBalanceModel.isShowAsset.value);
      } else {
        widget.jubitWalletBalanceModel.isShowAsset.value = value;
      }
    });
  }

  /// 法币切换弹框
  void showCurrencyChose() {
    showJCModalBottomSheet(context, null, const MSXWalletSelectFiatCurrency(), 520);
  }
}
