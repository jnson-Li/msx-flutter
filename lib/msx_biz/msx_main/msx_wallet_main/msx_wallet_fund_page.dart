import 'package:msx/msx_common/logger.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_balance_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_fund_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_track/msx_wallet_main_tracker.dart';

/// 资产页面
class MSXWalletFundHomePage extends ConsumerStatefulWidget {
  const MSXWalletFundHomePage({Key? key}) : super(key: key);

  @override
  ConsumerState<MSXWalletFundHomePage> createState() => MSXWalletFoundHomePageState();
}

class MSXWalletFoundHomePageState extends ConsumerState<MSXWalletFundHomePage> {
  final _ScrollController = ScrollController(keepScrollOffset: false);
  late MSXWalletFundController _mController;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    if (!Get.isRegistered<MSXWalletFundController>()) {
      _mController = Get.put(MSXWalletFundController());
    } else {
      _mController = Get.find<MSXWalletFundController>();
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(coinCovertDataProvider);
    if (next != _mController.balanceModel.value.coinCovert.value) {
      if (_mController.balanceModel.value.coinCovert.value.isNotEmpty) {
        _mController.balanceModel.value.coinCovert.value = next;
        _mController.getCoinConvertRateList();
      } else {
        _mController.balanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != _mController.balanceModel.value.fiatConvert.value) {
      if (_mController.balanceModel.value.fiatConvert.value.isNotEmpty) {
        _mController.balanceModel.value.fiatConvert.value = fiatNext;
        _mController.getCoinConvertRateList();
      } else {
        _mController.balanceModel.value.fiatConvert.value = fiatNext;
      }
    }
    return VisibilityDetector(
      key: const Key('wallet_fund_page'),
      onVisibilityChanged: (VisibilityInfo info) {
        if (info.visibleFraction > 0.5) {
          _visibleTimestamp = DateTime.now().millisecondsSinceEpoch;
          Future.delayed(const Duration(milliseconds: 100), () {
            _mController.onRefresh();
          });
        } else {
          _trackStayTime();
        }
      },
      child: ChildPageLifecycleWrapper(
        index: 6,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleEvent,
        child: Obx(
          () {
            if (!_hasReportedLoadTime &&
                _visibleTimestamp != null &&
                !_mController.isWaitingLoad.value) {
              _hasReportedLoadTime = true;
              final endTime = DateTime.now().millisecondsSinceEpoch;
              final loadTimeDiff = endTime - _visibleTimestamp!;
              MSXWalletMainTracker.trackWalletLoadTime(
                subTab: 'Funding',
                loadTimeDiff: loadTimeDiff,
              );
            }

            return GestureDetector(
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              child: MSXKeepAliveWrapper(
                child: _mController.isWaitingLoad.value
                    ? const MSXWalletShimmerWidget(
                        rowNum: 2,
                        type: 1,
                      )
                    : Stack(
                        children: [
                          SmartRefresher(
                              controller: _mController.refreshController,
                              enablePullUp: false,
                              enablePullDown: true,
                              onRefresh: () {
                                _mController.onRefresh();
                              },
                              child: CustomScrollView(
                                controller: _ScrollController,
                                slivers: <Widget>[
                                  SliverToBoxAdapter(
                                      child: Column(
                                    children: [
                                      MSXWalletHeadWidget(
                                        type: WALLET_FOUNDS,
                                        jubitWalletBalanceModel: _mController.balanceModel.value,
                                        changeAssetStatus: () {
                                          _mController.changeAssetStatus(
                                              !_mController.balanceModel.value.isShowAsset.value);
                                        },
                                      ),
                                      const MSXWalletFunctionsWidget(
                                        type: WALLET_FOUNDS,
                                      ),
                                    ],
                                  )),
                                  // SliverToBoxAdapter(
                                  //   child: _jucardWidget(),
                                  // ),
                                  SliverToBoxAdapter(
                                    child: (_mController.mFunds.value == null ||
                                            _mController.mFunds.value!.assets == null ||
                                            ((_mController.mFunds.value!.assets?.length ?? 0) <= 0))
                                        ? MSXEmptyDataWidget(
                                            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
                                          )
                                        : Container(),
                                  ),
                                  SliverList(
                                      delegate: SliverChildBuilderDelegate(_cryptoItem,
                                          childCount:
                                              (_mController.mFunds.value?.assets?.length?? 0))),
                                  // 底部让出80导航栏高度，避免滑到底部展示不全
                                  SliverToBoxAdapter(child: SizedBox(height: 80)),
                                ],
                              )),
                        ],
                      ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXWalletMainTracker.trackWalletStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Funding',
      );
      _visibleTimestamp = null;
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
        _mController.onRefresh();
        break;
      case LifecycleEvent.inactive:
        FocusManager.instance.primaryFocus?.unfocus();
        break;
      default:
    }
  }

  void clickButton() {
    ///卡片申请成功跳转卡片主页起他跳转到落地页
    if (_mController.applyState == JUCARD_CARD_APPLY_SUCCESS) {
      MSXCardRouters.startJuCardMainPage(context);
    } else {
      MSXCardRouters.startJuCardLanding(context);
    }
  }

  ///jucard 记录子项
  Widget _cryptoItem(BuildContext context, int index) {
    MSXAssets? assets = _mController.mFunds.value?.assets?[index];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1.0),
          child: SizedBox(
            width: MSXUIConstants.px_24,
            height: MSXUIConstants.px_24,
            child: MSXJCNetWorkImage(
              assets?.coinLogo ?? '',
              isCircle: true,
              fit: BoxFit.fill,
              placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
            ),
          ),
        ),
        const SizedBox(
          width: MSXUIConstants.px_12,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              assets?.currency?.toUpperCase() ?? '',
              style: context.cvColors().textFirst.s16W500.copyWith(height: 1.5),
            ),
            Visibility(
                visible: assets?.coinfullName?.isNotNullOrEmpty ?? false,
                child: Padding(
                  padding: const EdgeInsets.only(top: MSXUIConstants.px_1),
                  child: Text(
                    assets?.coinfullName ?? '',
                    style: context.cvColors().textThird.s12W400.copyWith(height: 1.3),
                  ),
                )),
          ],
        ),
        Expanded(
          child: Container(),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 2.0),
          child: Obx(() =>
             Text(
              _mController.balanceModel.value.isShowAsset.value == true
                  ? assets?.totalAmount ?? '0.00'
                  : getHideAssetText(),
              style: context.cvColors().textFirst.s16W500,
            ),
          ),
        )
      ],
    ).intoPadding(
        padding: const EdgeInsets.symmetric(
            vertical: MSXUIConstants.px_12, horizontal: MSXUIConstants.commonPageMarginPro));
  }
}
