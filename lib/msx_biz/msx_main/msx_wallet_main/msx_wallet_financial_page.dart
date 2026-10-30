import 'dart:async';

import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_tab_helper.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_financial_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_coin_page.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_hold_product.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_tab_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_functions_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_wallet_head_widget.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_placeholder_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_track/msx_wallet_main_tracker.dart';

/// 理财
class MSXWalletFinancialPage extends ConsumerStatefulWidget {
  const MSXWalletFinancialPage({Key? key}) : super(key: key);

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXWalletFinancialState();
}

class MSXWalletFinancialState extends ConsumerState<MSXWalletFinancialPage>
    with SingleTickerProviderStateMixin {
  final MSXWalletFinancialController _mController =
      Get.find<MSXWalletFinancialController>();
  late TabController _tabController;
  StreamSubscription? _loginStatusSubscription;

  /// 页面可见时间戳
  int? _visibleTimestamp;

  /// 是否已上报加载时长
  bool _hasReportedLoadTime = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _mController.tabIndex.value = _tabController.index;
      });
    });
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (event.isLogin) {
        _mController.onRefresh();
      } else {
        setState(() {
          _mController.setTotalAssets("0", "0");
        });
      }
    });
  }

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    super.dispose();
  }

  /// 上报停留时长
  void _trackStayTime() {
    if (_visibleTimestamp != null) {
      final leaveTimestamp = DateTime.now().millisecondsSinceEpoch;
      MSXWalletMainTracker.trackWalletStayTime(
        visibleTime: _visibleTimestamp!,
        leaveTime: leaveTimestamp,
        subTab: 'Earn',
      );
      _visibleTimestamp = null;
    }
  }

  /// 上报加载时长
  void _trackLoadTime() {
    if(_mController.isWaitingLoad.value) return;
    if (!_hasReportedLoadTime && _visibleTimestamp != null) {
      _hasReportedLoadTime = true;
      final endTime = DateTime.now().millisecondsSinceEpoch;
      final loadTimeDiff = endTime - _visibleTimestamp!;
      MSXWalletMainTracker.trackWalletLoadTime(
        subTab: 'Earn',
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
        _mController.getCoinConvertRateList();
        _mController.getOneClickFinance(toRefresh: false);
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = ref.watch(coinCovertDataProvider);
    if (next != _mController.blanceModel.value.coinCovert.value) {
      if (_mController.blanceModel.value.coinCovert.value.isNotEmpty) {
        _mController.blanceModel.value.coinCovert.value = next;
        _mController.getCoinConvertRateList();
      } else {
        _mController.blanceModel.value.coinCovert.value = next;
      }
    }
    final fiatNext = ref.watch(fiatConvertProvider);
    if (fiatNext != _mController.blanceModel.value.fiatConvert.value) {
      if (_mController.blanceModel.value.fiatConvert.value.isNotEmpty) {
        _mController.blanceModel.value.fiatConvert.value = fiatNext;
        _mController.getCoinConvertRateList();
      } else {
        _mController.blanceModel.value.fiatConvert.value = fiatNext;
      }
    }
    return ChildPageLifecycleWrapper(
      index: MSXWalletTabHelper.walletTypeToIndex(WALLET_FINANCIA),
      wantKeepAlive: true,
      onLifecycleEvent: _onLifecycleEvent,
      child: Obx(() {
        _trackLoadTime();
        return buildBody();
      }),
    );
  }

  Widget buildBody() {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: _mController.isWaitingLoad.value
          ? const MSXWalletShimmerWidget(
              rowNum: 2,
              type: 2,
            )
          : SmartRefresher(
              controller: _mController.refreshController,
              enablePullUp: false,
              enablePullDown: true,
              onRefresh: () {
                _mController.onRefresh();
              },
              child: CustomScrollView(slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Column(
                    children: <Widget>[
                      _headerBuilder(context),
                      MSXWalletTabWidget(
                        tabController: _tabController,
                        tabs: [
                          context.l10n().finance_currency,
                          context.l10n().flutter_wallet_hold_product
                        ],
                      ),
                      const SizedBox(
                        height: MSXUIConstants.px_8,
                      )
                    ],
                  ),
                ),
                _mController.tabIndex.value == 0
                    ? MSXWalletFinancialCoinPage(
                        list: _mController.positionCurrency,
                        coinConfig: _mController.coinConfig,
                        isShowAsset:
                            _mController.blanceModel.value.isShowAsset.value,
                        convertDataUnit: getFiatSymbol(
                            _mController.blanceModel.value.fiatConvert.value),
                      )
                    : MSXWalletFinancialHoldProductPage(
                        list: _mController.positionProduct,
                        coinConfig: _mController.coinConfig,
                        isShowAsset:
                            _mController.blanceModel.value.isShowAsset.value,
                        convertDataUnit: getFiatSymbol(
                            _mController.blanceModel.value.fiatConvert.value)),
                // 底部让出80导航栏高度，避免滑到底部展示不全
                const SliverToBoxAdapter(child: SizedBox(height: 80)),
              ]),
            ),
    );
  }

  ///头部区域
  Widget _headerBuilder(BuildContext context) {
    return Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MSXWalletHeadWidget(
            type: WALLET_FINANCIA,
            jubitWalletBalanceModel: _mController.blanceModel.value,
            changeAssetStatus: () {
              _mController.settingStatus();
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Expanded(
                child: _revenueInfoWidget(
                    context.l10n().flutter_finance_cumulative_income,
                    _mController.cumulativeAmount.value,
                    _mController.cumulativeConvertAmount.value),
              ),
              Expanded(
                child: _revenueInfoWidget(
                    context.l10n().flutter_wallet_yesterday_earnings,
                    _mController.yesterdayAmount.value,
                    _mController.yesterdayConvertAmount.value),
              ),
              // ),
            ],
          ),
          const MSXWalletFunctionsWidget(
            type: WALLET_FINANCIA,
          ),
          MSXCommonDividerLine( color: context.cvColors().borderSubtle),
          const SizedBox(
            height: MSXUIConstants.px_3,
          )
        ]);
  }

  ///累计收益和昨日收益
  Widget _revenueInfoWidget(
      String title, String cumulativeAmount, String cumulativeConvertAmount) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: context.cvColors().textThird.s12W400),
        const SizedBox(
          height: MSXUIConstants.px_4,
        ),
        Text(
          cumulativeAmount,
          style: context.cvColors().textFirst.s14W500,
        ),
        const SizedBox(
          height: MSXUIConstants.px_4,
        ),
        Text(
          cumulativeConvertAmount,
          style: context.cvColors().textThird.s12W400,
        ),
      ],
    ).intoPadding(
        padding: const EdgeInsets.only(
            left: MSXUIConstants.commonPageMarginPro,
            bottom: MSXUIConstants.commonPageMarginPro,
            top: MSXUIConstants.px_12));
  }
}
