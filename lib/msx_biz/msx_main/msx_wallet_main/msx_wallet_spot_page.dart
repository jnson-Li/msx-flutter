import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget_v2.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_search_box_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_item.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_asset_logo.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_safety_assets_rive_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_spot_coin_model.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_track/msx_wallet_main_tracker.dart';

class MSXWalletSpotPage extends ConsumerStatefulWidget {
  const MSXWalletSpotPage({Key? key}) : super(key: key);

  @override
  ConsumerState<MSXWalletSpotPage> createState() => MSXWalletSpotPageState();
}

class MSXWalletSpotPageState extends ConsumerState<MSXWalletSpotPage> {
  MSXWalletSpotController mController = Get.find<MSXWalletSpotController>();

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    super.initState();
    MSXEventsTrackUtil.track(MSXCommonEvent.pageEnter.name,properties: {
      MSXCommonEvent.pageId.name : 'asset_spot',
    });
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXWalletMainTracker.trackWalletStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Spot',
      );
      _visibleTimestamp = null;
    }
  }

  // 仅上报一次加载时长
  void _trackLoadTime() {
    if(mController.isWaitingLoad.value) return;
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXWalletMainTracker.trackWalletLoadTime(
        subTab: 'Spot',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        break;
      case LifecycleEvent.active:
        mController.getCoinConvertRateList();
        mController.gettingStatus();
        break;
      case LifecycleEvent.inactive:
        FocusManager.instance.primaryFocus?.unfocus();
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    mController.setContext(context);
    mController.isSubAccount.value = MSXUserInfoManager().isSubAccount();
    final next = ref.watch(coinCovertDataProvider);
    if (next != mController.balanceModel.value.coinCovert.value) {
      if (mController.balanceModel.value.coinCovert.value.isNotEmpty) {
        mController.balanceModel.value.coinCovert.value = next;
        mController.getCoinConvertRateList();
      } else {
        mController.balanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != mController.balanceModel.value.fiatConvert.value) {
      if (mController.balanceModel.value.fiatConvert.value.isNotEmpty) {
        mController.balanceModel.value.fiatConvert.value = fiatNext;
        mController.getCoinConvertRateList();
      } else {
        mController.balanceModel.value.fiatConvert.value = fiatNext;
      }
    }
    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(WALLET_SPOT),
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(
        () {
          _trackLoadTime();
          return GestureDetector(
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
            },
            child: MSXKeepAliveWrapper(
              child: mController.isWaitingLoad.value
                  ? const MSXWalletShimmerWidget(
                      rowNum: 4,
                    )
                  : Stack(
                      children: [
                        SmartRefresher(
                          controller: mController.refreshController,
                          enablePullUp: false,
                          enablePullDown: true,
                          onRefresh: () {
                            mController.onRefresh();
                          },
                          child: CustomScrollView(
                              controller: mController.controller,
                              slivers: <Widget>[
                                SliverToBoxAdapter(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: <Widget>[
                                      ///头部区域
                                      MSXWalletHeadWidget(
                                          jubitWalletBalanceModel: mController.balanceModel.value,
                                          type: WALLET_SPOT,
                                          changeAssetStatus: () {
                                            mController.changeAssetStatus(!mController
                                                .balanceModel.value.isShowAsset.value);
                                          }),

                                      ///功能区域
                                      const MSXWalletFunctionsWidgetV2(type: WALLET_SPOT),

                                      /// 小币种兑换ju, 暂时注释
                                      // const  MSXWalletSmallAssetsToJuInWidget(),
                                      if (Global.channelConfigModel?.appConfig?.hideWeb3Wallet == false) _buildSafetyWalletAreaWidget(),

                                      const SizedBox(height: 4),

                                      ///筛选区域
                                      _hideAccountAndSeachWidget(),
                                    ],
                                  ),
                                ),
                                SliverList(
                                  delegate: SliverChildBuilderDelegate(_itemBuilder,
                                      childCount:
                                          mController.list.isEmpty ? 1 : mController.list.length),
                                ),
                                SliverList(
                                  delegate: SliverChildBuilderDelegate(_offlineItemBuilder,
                                      childCount: 1),
                                ),
                                // 底部让出80导航栏高度，避免滑到底部展示不全
                                const SliverToBoxAdapter(child: SizedBox(height: 80)),
                              ]),
                        ),
                        MSXJCBackToTopWidget(controller: mController.controller),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }

  ///隐藏0币种和搜索功能
  Widget _hideAccountAndSeachWidget() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        InkWell(
            onTap: () {
              setState(() {
                mController.setVisibleSpotNoAsset(!mController.isShowZeroAsset.value);
              });
            },
            child: Row(
              children: [
                SvgPicture.asset(
                  context.asset(
                    mController.isShowZeroAsset.value
                        ? MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon
                        : MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon,
                  ),
                  width: MSXUIConstants.px_12,
                  height: MSXUIConstants.px_12,
                ),
                const SizedBox(
                  width: MSXUIConstants.px_4,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 1.0),
                  child: Text(
                    context.l10n().wallet_hide_zero_asset,
                    style: context.cvColors().textFirst.s12W400,
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                      fontWeight: MSXFontWeightXT.w400,
                      fontSize: MSXUIConstants.px_12,
                    ),
                  ),
                ),
              ],
            )),
        Center(
          child: MSXWalletSearchBoxWidget(
            hintText: context.l10n().jc_search,
            onEditingComplete: mController.searchCoin,
            onCleanComplete: mController.clearCoin,
          ),
        )
      ],
    ).intoPadding(
        padding: const EdgeInsets.symmetric(
      vertical: MSXUIConstants.px_14,
      horizontal: MSXUIConstants.commonPageMarginPro,
    ));
  }

  Widget _offlineItemBuilder(BuildContext context, int index) {
    if (mController.offLineAsset.isEmpty) {
      return const SizedBox();
    }

    List<MSXWalletSpotCoinModel> list = [];

    for (var balance in mController.offLineAsset) {
      late MSXWalletSpotCoinModel bean = MSXWalletSpotCoinModel();

      MSXCurrencyConfig? element =
          mController.offLineList.firstOrNullWhere((e) => e?.id == balance?.currencyId);

      bean.coinId = element?.id?.toString() ?? "0";
      bean.coinLogo = element?.logo ?? "";
      bean.coinName = element?.currency ?? "";
      bean.coinFullName = element?.fullName ?? "";
      bean.coinAvailableQuota = "0";
      bean.coinFreezeQuota = "0";
      bean.coinConvertAmount = "0";
      bean.depositStatus = element?.depositStatus ?? 1;
      bean.withdrawStatus = element?.withdrawStatus ?? 1;
      bean.transferEnabled = element?.transferEnabled ?? 1;
      bean.convertEnabled = element?.convertEnabled ?? 1;
      bean.coinPrecision = element?.maxPrecision ?? 8;
      bean.coinWeight = element?.weight ?? 8;
      bean.coinTotalAmount = balance?.totalAmount;
      bean.displayName = element?.displayName;
      bean.isListing = element?.isListing;
      list.add(bean);
    }

    List<Widget> offLineWidget = list.map((value) {
      Widget item = MSXWalletSpotItemWidget.createCoinItem(
          value,
          getFiatSymbol(mController.balanceModel.value.fiatConvert.value),
          mController.balanceModel.value.isShowAsset.value,
          list.last == value);
      return InkWell(
        child: item,
        onTap: () {
          String currencyName = value.coinName ?? '';
          // pushCoinDetail(coin: currencyName);
          context.push(MSXWalletMainRouters.spotBillPage(currency: currencyName));
        },
      );
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const MSXCommonDividerLine(),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: InkWell(
            onTap: () {
              showBasicDialog(
                  context: context,
                  positiveText: context.l10n().ok,
                  title: context.l10n().wallet_offline_asset,
                  content: context.l10n().wallet_offline_assets_desc);
            },
            child: Container(
              decoration: BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 1,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textDisable,
                  ),
                ),
              ),
              child: Text(
                context.l10n().wallet_offline,
                style: context.font11().copyWith(color: context.cvColors().textSecond),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 50),
          child: Column(
            children: offLineWidget,
          ),
        ),
      ],
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    if (mController.list.isEmpty && mController.offLineAsset.isEmpty) {
      return const MSXEmptyDataWidget();
    } else if (mController.list.isEmpty && mController.offLineAsset.isNotEmpty) {
      return const SizedBox();
    }
    final value = mController.list[index];
    Widget item = MSXWalletSpotItemWidget.createCoinItem(
        value!,
        getFiatSymbol(mController.balanceModel.value.fiatConvert.value),
        mController.balanceModel.value.isShowAsset.value,
        index == mController.list.length - 1);
    return InkWell(
      child: item,
      onTap: () {
        String currencyName = value.coinName ?? '';
        context.push(MSXWalletMainRouters.spotBillPage(currency: currencyName));
      },
    );
  }

  /// 保险库入口
  Widget _buildSafetyWalletAreaWidget() {
    return Obx(() {
      final safetyWalletInfo = mController.safetyWalletInfo.value;
      if (safetyWalletInfo == null) {
        return const SizedBox();
      }
      if (safetyWalletInfo.enable != true) {
        return const SizedBox();
      }

      String tag = '';
      String img = '';
      Color tagTextColor = Colors.white;
      Color tagBgColor = context.cvColors().bgSecond;
      Color borderColor = context.cvColors().borderSubtle;
      if (safetyWalletInfo.bindStatus == 0 || safetyWalletInfo.bindStatus == 2) {
        //未绑定
        tag = context.l10n().safewallet_status_unbind;
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconUnbind, noDark: false);
        tagTextColor = context.cvColors().textThird;
        // tagBgColor = context.cvColors().orangeA10;
        borderColor = context.cvColors().borderSubtle;
      } else if (safetyWalletInfo.bindStatus == 1 && safetyWalletInfo.openStatus == 0) {
        //已绑定未开启
        tag = context.l10n().safewallet_status_not_open;
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconNotOpen, noDark: false);
        tagTextColor = context.cvColors().textFirst;
        tagBgColor = context.cvColors().bgSecond;
      } else if (safetyWalletInfo.bindStatus == 1 && safetyWalletInfo.openStatus == 1) {
        //已绑定已开启
        tag = context.l10n().safewallet_status_guarding;
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconGuarding, noDark: false);
        tagTextColor = context.cvColors().main;
        tagBgColor = context.cvColors().orangeA10;
      } else if (safetyWalletInfo.bindStatus == 1 && safetyWalletInfo.openStatus == 2) {
        //已绑定已停用
        tag = context.l10n().safewallet_status_disable;
        img = context.asset(MsximageAsset.assetSvgMsxWalletsIconDisable, noDark: false);
        tagTextColor = context.cvColors().textThird;
        borderColor = context.cvColors().borderSubtle;
      } else {
        return const SizedBox();
      }
      return Container(
        padding: const EdgeInsets.only(left: 16, right: 16,bottom: 16),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (safetyWalletInfo.bindStatus == 0 || safetyWalletInfo.bindStatus == 2) {
              context.push(MSXWalletMainRouters.walletSpotSafetyWalletUnbindPagePath);
            } else {
              context.push(MSXWalletMainRouters.walletSpotSafetyWalletHomeAssetPagePath);
            }
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
              border: Border.all(color: context.cvColors().borderSubtle, width: 0.5),
            ),
            padding: const EdgeInsets.only(
              left: MSXUIConstants.px_10,
              right: MSXUIConstants.px_12,
              top: MSXUIConstants.px_12,
              bottom: MSXUIConstants.px_12,
            ),
            child: Row(
              children: [
                // 左侧图标
                SizedBox(
                    width: 60,
                    height: 60,
                    child: (safetyWalletInfo.bindStatus == 1 && safetyWalletInfo.openStatus == 1)
                        ? MSXSafetyAssetsRiveWidget(type: MSXSafetyAssetsRiveType.shieldSmall)
                        : const MSXSafetyAssetLogo(
                            isUnableImg: true,
                            imgBgHeight: 50,
                            imgBgWidth: 50,
                            imgWidth: 16,
                            imgHeight: 19,
                          )),
                const SizedBox(width: MSXUIConstants.px_6),
                // 中间内容
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 标题行 - 自适应布局
                      LayoutBuilder(
                        builder: (context, constraints) {
                          // 创建标题文本
                          final titleText = context.l10n().safewallet_spot_title;
                          final titleStyle = context.cvColors().textFirst.s14W500;

                          // 标签widget
                          final tagWidget = Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: MSXUIConstants.px_4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: tagBgColor,
                              border: (safetyWalletInfo.bindStatus == 1 &&
                                      safetyWalletInfo.openStatus == 1)
                                  ? null
                                  : Border.all(color: borderColor),
                              borderRadius: BorderRadius.circular(MSXUIConstants.px_4),
                            ),
                            child: Text(
                              tag,
                              style: context
                                  .cvColors()
                                  .textFirst
                                  .s11W500
                                  .copyWith(color: tagTextColor),
                            ),
                          );
                          final textPainter = TextPainter(
                            text: TextSpan(text: titleText, style: titleStyle),
                            textDirection: TextDirection.ltr,
                          );
                          textPainter.layout();
                          const estimatedTagWidth = 60.0;
                          const spacing = MSXUIConstants.px_4;
                          final availableWidth = constraints.maxWidth;
                          final needsWrapping =
                              textPainter.width + spacing + estimatedTagWidth > availableWidth;
                          if (needsWrapping) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    titleText,
                                    style: titleStyle,
                                    maxLines: null,
                                  ),
                                ),
                                const SizedBox(width: MSXUIConstants.px_4),
                                tagWidget,
                              ],
                            );
                          } else {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Text(
                                  titleText,
                                  style: titleStyle,
                                ),
                                const SizedBox(width: spacing),
                                tagWidget,
                              ],
                            );
                          }
                        },
                      ),
                      const SizedBox(height: MSXUIConstants.px_4),
                      // 描述文字
                      Text(
                        context.l10n().safewallet_spot_content,
                        style: context.cvColors().textThird.s12W400,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: MSXUIConstants.px_12),
                SvgPicture.asset(
                  width: MSXUIConstants.px_8,
                  height: MSXUIConstants.px_11,
                  MsximageAsset.assetSvgMsxWeb3IcWeb3TradeArrowRight,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textThird,
                    BlendMode.srcATop,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
