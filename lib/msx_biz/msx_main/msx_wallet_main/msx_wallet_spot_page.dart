import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_back_to_top_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget_v2.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_hide_zero_asset_toggle.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_search_box_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_spot_item.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_spot_coin_model.dart';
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
                                          msxWalletBalanceModel: mController.balanceModel.value,
                                          type: WALLET_SPOT,
                                          changeAssetStatus: () {
                                            mController.changeAssetStatus(!mController
                                                .balanceModel.value.isShowAsset.value);
                                          }),

                                      ///功能区域
                                      const MSXWalletFunctionsWidgetV2(type: WALLET_SPOT),

                                      /// 小币种兑换ju, 暂时注释
                                      // const  MSXWalletSmallAssetsToJuInWidget(),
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
        MSXWalletHideZeroAssetToggle(
          hideZeroAsset: !mController.isShowZeroAsset.value,
          tips: context.l10n().wallet_spot_hide_zero_asset_tips,
          onToggle: () {
            setState(() {
              mController.setVisibleSpotNoAsset(!mController.isShowZeroAsset.value);
            });
          },
        ),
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

}
