import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_page_lifecycle_host.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_repositorys/msx_futures_singleton.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/main.dart';

class MSXJCHomeFuturesPage extends ConsumerStatefulWidget {
  const MSXJCHomeFuturesPage({
    super.key,
    required this.openFuturesDrawer,
    required this.symbolChangeController,
    this.isContractDemo = false,
    this.tabMarginTop,
    this.embedInParentTab = false,
    this.marketType = MSXKlineMarketType.uType,
    this.pageListKey,
  });

  /// 左边的菜单栏
  final ValueChanged<MSXKlineMarketType> openFuturesDrawer;
  //
  final MSXSymbolChangeController symbolChangeController;

  /// 是否是模拟盘
  final bool isContractDemo;

  /// 嵌入父级 Tab 时传 0，避免重复预留状态栏高度
  final double? tabMarginTop;

  /// 嵌入「交易」顶部分页时不再渲染合约自身的 Tab（现货 / 合约已在外层）
  final bool embedInParentTab;

  /// 外层 RWA 合约入口复用同一交易 UI，但请求和状态通过独立市场类型隔离。
  final MSXKlineMarketType marketType;

  /// 外层交易 Tab 用它校验当前市场开户，并在 RWA 子 Tab 重新选中时刷新配置。
  final GlobalKey<MSX_JCHomeFuturesPageListState>? pageListKey;

  @override
  ConsumerState<MSXJCHomeFuturesPage> createState() => MSX_JCHomeFuturesPageState();
}

class MSX_JCHomeFuturesPageState extends ConsumerState<MSXJCHomeFuturesPage>
    with SingleTickerProviderStateMixin {
  ///
  final List<String> _tabs = [];

  ///
  late List<Widget> tabPages;

  /// 模拟盘的监听
  late MSXSymbolChangeController _demoSymbolChangeC;

  ///
  final MSXJCTabControl _tabControl = MSXJCTabControl();

  @override
  void initState() {
    super.initState();

    /// 合约单利初始化
    kJCFuturesSingleton.init();
    _demoSymbolChangeC = MSXSymbolChangeController();
    if (widget.isContractDemo == true) {
      /// 模拟盘
      tabPages = [
        ChildPageLifecycleWrapper(
          index: 0,
          wantKeepAlive: true,
          child: MSXJCHomeFuturesPageList(
            coinType: MSXKlineMarketType.simUType,
            openFuturesDrawer: (coinType) {
              // 显示侧边栏
              widget.openFuturesDrawer(coinType);
            },
            symbolChangeController: _demoSymbolChangeC,
          ),
        ),
      ];
    } else {

      if(Global.channelConfigModel?.appConfig?.hideFollowOrder == true){
        tabPages = [
          ChildPageLifecycleWrapper(
            index: 0,
            wantKeepAlive: true,
            child: MSXJCHomeFuturesPageList(
              key: widget.pageListKey,
              coinType: widget.marketType,
              openFuturesDrawer: (coinType) {
                // 显示侧边栏
                widget.openFuturesDrawer(coinType);
              },
              symbolChangeController: widget.symbolChangeController,
            ),
          ),
        ];
      }else{
        tabPages = [
          ChildPageLifecycleWrapper(
            index: 0,
            wantKeepAlive: true,
            child: MSXJCHomeFuturesPageList(
              key: widget.pageListKey,
              coinType: widget.marketType,
              openFuturesDrawer: (coinType) {
                // 显示侧边栏
                widget.openFuturesDrawer(coinType);
              },
              symbolChangeController: widget.symbolChangeController,
            ),
          ),
          const ChildPageLifecycleWrapper(
            index: 1,
            wantKeepAlive: true,
            child: SizedBox(),
          ),
        ];
      }
    }
    if (!widget.isContractDemo) {
      eventBus.onSticky<MSXFuturesTabSelectEvent>().listen((event) {
        if (event.type == kFuturesU) {
          // U本位
          _tabControl.animateTo(0);
        } else if (event.type == kFuturesC) {
          // 币本位
          _tabControl.animateTo(1);
        } else if (event.type == kFuturesSim) {
          openContractDemo();
        }
      });
      eventBus.onSticky<MSXFuturesPageTabSelectEvent>().listen((event) {
        if (event.type == MSXKlineMarketType.uType.value) {
          // U本位
          _tabControl.animateTo(0);
        } else if (event.type == MSXKlineMarketType.cType.value) {
          // 币本位
          _tabControl.animateTo(1);
        } else {
          openContractDemo();
        }
      });
    }
  }

  /// build
  @override
  Widget build(BuildContext context) {
    List<String> list = [];
    if (widget.isContractDemo == true) {
      list = [
        context.l10n().futures_u_market,
      ];
    } else {
      if(Global.channelConfigModel?.appConfig?.hideFollowOrder == true){
        list = [context.l10n().futures_u_market,];
      }else{
        list = [context.l10n().futures_u_market, context.l10n().futures_follow_order];
      }
    }
    _tabs.clear();
    _tabs.addAll(list);
    return _bodyContainerWidget();
  }

  Widget _bodyContainerWidget() {
    if (widget.embedInParentTab) {
      return Container(
        color: context.cvColors().bgFirst,
        child: MSXFuturesPageLifecycleHost(
          embedded: true,
          child: tabPages.isNotEmpty ? tabPages.first : const SizedBox(),
        ),
      );
    }
    return MSXFuturesPageLifecycleHost(
      embedded: false,
      child: Container(
        color: context.cvColors().bgFirst,
        child: Stack(
          children: [
            MSXJCTabController(
              titles: _tabs,
              isShowLine: true,
              tabPages: tabPages,
              control: _tabControl,
              marginTop: widget.tabMarginTop,
              marginLeft: 16,
              callback: (index) {
                if (index == 1) {
                  // 跟单二期
                  _tabControl.animateTo(1);
                }
              },
              normalCallback: (index) {
              },
            ),
            if (widget.isContractDemo)
              Positioned(
                  right: 11,
                  top: MediaQuery.of(context).padding.top,
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: Container(
                      height: 26,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.only(left: 12, right: 12),
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.all(Radius.circular(3.0)),
                        color: context.cvColors().inputBackground,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(context.asset(MsximageAsset.assetPngMsxIconsIconBack),
                              width: 7.5, height: 12),
                          const SizedBox(
                            width: 4,
                          ),
                          Container(
                            alignment: Alignment.center,
                            margin: const EdgeInsets.only(
                              top: 4,
                            ),
                            child: Text(
                              context.l10n().futures_demo_back,
                              style: context.h3().copyWith(
                                    color: context.cvColors().blackWhiteA80,
                                    fontWeight: FontWeight.w600,
                                    height: 1,
                                  ),
                            ),
                          )
                        ],
                      ),
                    ),
                  ))
            else
              const SizedBox(),
          ],
        ),
      ),
    );
  }

  /// 打开模拟盘
  void openContractDemo() {
    // 刷新模拟盘杠杆模式
    ref.read(visibleMarketTypeProvider.notifier).update((state) => MSXKlineMarketType.simUType);
    ref.read(leverModelProvider(MSXKlineMarketType.simUType).notifier).getLeverageMode();
    Navigator.push(
      context,
      MSXPerformancePageRoute(builder: (context) {
        return MSXJCHomeFuturesPage(
          openFuturesDrawer: (coinType) {
            kJCFuturesSingleton.currentCoinType = coinType;
          },
          symbolChangeController: widget.symbolChangeController,
          isContractDemo: true,
        );
      }),
    ).then((value) {
      ref.invalidate(visibleMarketTypeProvider);
      ref.read(leverModelProvider(widget.marketType).notifier).getLeverageMode();
    });
  }
}
