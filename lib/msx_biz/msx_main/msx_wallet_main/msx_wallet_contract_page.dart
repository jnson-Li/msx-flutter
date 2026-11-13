import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_contract_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_search_box_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_balance_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget_v2.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_contract_item.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_track/msx_wallet_main_tracker.dart';

class MSXWalletContractPage extends ConsumerStatefulWidget {
  const MSXWalletContractPage({Key? key}) : super(key: key);

  @override
  ConsumerState<MSXWalletContractPage> createState() => MSXWalletContractPageState();
}

class MSXWalletContractPageState extends ConsumerState<MSXWalletContractPage> {
  final MSXWalletContractController _mController = Get.find<MSXWalletContractController>();

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    // 页面销毁时兜底停止轮询，Controller 由 GetX 持有，生命周期比页面长。
    _mController.stopPolling();
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXWalletMainTracker.trackWalletStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Futures',
      );
      _visibleTimestamp = null;
    }
  }

  // 仅上报一次加载时长
  void _trackLoadTime() {
    if (_mController.isWaitingLoad.value) return;
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXWalletMainTracker.trackWalletLoadTime(
        subTab: 'Futures',
        loadTimeDiff: loadTimeDiff,
      );
    }
  }

  void _lifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
        break;
      case LifecycleEvent.invisible:
        _trackStayTime();
        _mController.stopPolling();
        break;
      case LifecycleEvent.active:
        _mController.onRefresh();
        // 当前 Tab 可见且位于最上层时才轮询，离开或被盖住时在下面停止。
        _mController.startPolling();
        break;
      case LifecycleEvent.inactive:
        FocusManager.instance.primaryFocus?.unfocus();
        _mController.stopPolling();
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    _mController.setContext(context);
    // 监听开通合约后刷新数据
    ref.listen(openFutureProvider.select((v) => v.isOpen), (previous, next) {
      if (previous != true && next == true) {
        _mController.onRefresh();
      }
    });
    _mController.isSubAccount.value = MSXUserInfoManager().isSubAccount();
    final next = ref.watch(coinCovertDataProvider);
    if (next != _mController.balanceModel.value.coinCovert.value) {
      if (_mController.balanceModel.value.coinCovert.value.isNotEmpty) {
        _mController.balanceModel.value.coinCovert.value = next;
      } else {
        _mController.balanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != _mController.balanceModel.value.fiatConvert.value) {
      if (_mController.balanceModel.value.fiatConvert.value.isNotEmpty) {
        _mController.balanceModel.value.fiatConvert.value = fiatNext;
      } else {
        _mController.balanceModel.value.fiatConvert.value = fiatNext;
      }
    }
    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(WALLET_CONTRACT),
      onLifecycleEvent: _lifecycleEvent,
      wantKeepAlive: true,
      child: Obx(
        () {
          _trackLoadTime();
          return GestureDetector(
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              child: MSXKeepAliveWrapper(
                child: _mController.isWaitingLoad.value
                    ? const MSXWalletShimmerWidget(
                        rowNum: 3,
                      )
                    : SmartRefresher(
                        controller: _mController.refreshController,
                        enablePullUp: false,
                        enablePullDown: true,
                        onRefresh: () {
                          //重置暂未开通合约状态
                          MSXKlineMarketType.uType.setIsRefuseOpenFuture(false);
                          _mController.onRefresh();
                        },
                        child: CustomScrollView(slivers: <Widget>[
                          SliverToBoxAdapter(
                            child: Column(
                              children: <Widget>[
                                _headerBuilder(context),
                              ],
                            ),
                          ),
                          SliverList(
                            delegate: SliverChildBuilderDelegate(_itemBuilder,
                                childCount:
                                    _mController.list.isEmpty ? 1 : _mController.list.length),
                          ),
                          // 底部让出80导航栏高度，避免滑到底部展示不全
                          const SliverToBoxAdapter(child: SizedBox(height: 80)),
                        ]),
                      ),
              ));
        },
      ),
    );
  }

  /// shimmer view
  Widget _shimmerWidget() {
    List<Widget> list = [];
    list.add(const MSXWalletContractHeaderShimmerWidget());
    for (var i = 0; i < 10; i++) {
      list.add(const MSXWalletContractItemShimmerWidget());
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(), child: list.intoColumn());
  }

  /// 法币切换弹框
  void showCurrencyChose() {
    showJCModalBottomSheet(context, context.l10n().change_coin_perform_setting,
        const MSXWalletSelectFiatCurrency(), 620);
  }

  Widget _headerBuilder(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MSXWalletHeadWidget(
          type: WALLET_CONTRACT,
          msxWalletBalanceModel: _mController.balanceModel.value,
          changeAssetStatus: () {
            _mController.changeAssetStatus(!_mController.balanceModel.value.isShowAsset.value);
          },
        ),
        MSXWalletBalanceWidget(msxWalletBalanceModel: _mController.balanceModel.value),
        const MSXWalletFunctionsWidgetV2(type: WALLET_CONTRACT),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            [
              InkWell(
                  onTap: () {
                    setState(() {
                      _mController.setVisibleContractNoAsset(!_mController.isShowZeroAsset.value);
                    });
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SvgPicture.asset(
                          context.asset(
                              _mController.isShowZeroAsset.value
                                  ? MsximageAsset.assetSvgMsxIconsCommonSquareUncheckedIcon
                                  : MsximageAsset.assetSvgMsxIconsCommonSquareCheckedIcon,
                              noDark: true),
                          width: MSXUIConstants.px_12,
                          height: MSXUIConstants.px_12,
                          colorFilter:
                              ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn)),
                      const SizedBox(
                        width: MSXUIConstants.px_4,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3.0),
                        child: Stack(
                          children: [
                            InkWell(
                              onTap: () {
                                showCommonTipsBottomSheetDialog(context,
                                    title: context.l10n().wallet_hide_zero_asset,
                                    content: context
                                        .l10n()
                                        .flutter_wallet_little_asset_tips
                                        .format([_mController.limitAmount.value]),
                                    useInverseButtonStyle: true);
                              },
                              child: Text(
                                context.l10n().wallet_hide_zero_asset,
                                style: context.cvColors().textFirst.s12W400,
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: -1,
                              child: CustomPaint(
                                painter: MSXDashedUnderlinePainter(
                                  color: context.cvColors().textFirst,
                                  strokeWidth: 2,
                                  dashWidth: 3,
                                  dashSpace: 2,
                                ),
                                size: const Size(double.infinity, 1),
                              ),
                            )
                          ],
                        ),
                      ),
                    ],
                  )),
            ].intoRow(
              mainAxisAlignment: MainAxisAlignment.start,
            ),
            Center(
              child: MSXWalletSearchBoxWidget(
                hintText: context.l10n().jc_search,
                onEditingComplete: _mController.searchCoin,
                onCleanComplete: _mController.clearCoin,
              ),
            ),
          ],
        ).intoPadding(
            padding: const EdgeInsets.only(
          left: MSXUIConstants.commonPageMarginPro,
          right: MSXUIConstants.commonPageMarginPro,
          top: MSXUIConstants.px_12,
          bottom: MSXUIConstants.px_12,
        )),
        const SizedBox(
          height: MSXUIConstants.px_8,
        ),
      ],
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    if (_mController.list.isEmpty) {
      return MSXEmptyDataWidget(
        icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
      );
    }
    final value = _mController.list[index];
    Widget item = MSXWalletContractItemWidget.createCoinItem(
      value!,
      _mController.balanceModel.value.isShowAsset.value,
      _mController.type.value,
    );
    return InkWell(child: item);
  }
}
