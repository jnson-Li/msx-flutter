import 'package:msx/msx_rwa/msx_rwa_market_policy.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';
import 'package:msx/msx_biz/msx_futures/msx_index.dart';
import 'package:msx/msx_common/msx_events/msx_home_tab_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_futures_config_availability.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/msx_welfare_center/msx_enum/msx_welfare_center_enum.dart';
import 'package:msx/msx_welfare_center/msx_service/msx_future_coupon_badge_service.dart';
import 'package:msx/msx_apis/msx_welfare_center/msx_welfare_center_repository.dart';
import 'package:msx/msx_welfare_center/msx_model/msx_welfare_center_coupon_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'dart:async';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_open_dialog.dart';

int countActiveFuturesPositions(Iterable<MSXFuturesPositionModel> positions) {
  return positions
      .where((position) => position.positionSize.decimal > 0.decimal)
      .length;
}

// 合约交易底部持仓，当前委托
class MSXJCFuturesTradeTabWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesTradeTabWidget({
    super.key,
    required this.coinType,
    required this.tabController,
  });

  final TabController tabController;

  /// 所属市场由入口传入，独立 RWA 页面不依赖普通合约页面祖先。
  final MSXKlineMarketType coinType;

  @override
  ConsumerState<MSXJCFuturesTradeTabWidget> createState() {
    return MSXJCFuturesTradeTabWidgetState();
  }
}

class MSXJCFuturesTradeTabWidgetState
    extends ConsumerState<MSXJCFuturesTradeTabWidget> {
  MSXKlineMarketType get _coinType {
    return widget.coinType;
  }

  // 顶部高度
  double tabHeight = 30;

  // 持仓列表数量
  int _allPositionListCount = 0;

  // 委托列表数量
  int _allEntrustCount = 0;

  // 当前带单/跟单数量
  int _allLeaderCount = 0;

  // 卡券数量
  int _couponsCount = 0;

  StreamSubscription<MSXUserLoginStatusEvent>? _loginStatusSubscription;

  bool _didAddListen = false;

  @override
  void initState() {
    super.initState();
    // 监听登录状态变化
    _loginStatusSubscription =
        eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (mounted) {
        // 登录状态改变时，触发重建以更新 tab 列表
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _configTabCount();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 市场监听在依赖就绪后统一注册一次，避免重复进入造成等价订阅。
    if (!_didAddListen) {
      _didAddListen = true;
      _addListen();
    }
  }

  @override
  void dispose() {
    _loginStatusSubscription?.cancel();
    super.dispose();
  }

  /// 过滤列表数据的通用方法
  List<T> _filterListBySymbol<T>(List<T> list, bool isHideOther, String symbol,
      String Function(T) getSymbolName) {
    if (!isHideOther) return list;
    return list
        .where(
            (item) => getSymbolName(item).toLowerCase() == symbol.toLowerCase())
        .toList();
  }

  void _configTabCount({String? title}) {
    if (!mounted) {
      return;
    }
    final leaderState = ref.read(leaderApplyStateProvider);
    if (leaderState == null) {
      return;
    }
    final isLeader = leaderState == 1 || leaderState == 2;
    // 是否隐藏其他合约数据
    final symbol =
        ref.read(futuresStateProvider(type: _coinType)).symbolM.symbol;
    final isHideOther = ref.read(hideOtherSymbolProvider);

    // 获取持仓列表
    final allPositionList = ref.read(futuresStateProvider(type: _coinType)
        .select((value) => value.allPositionList));
    final positionList = allPositionList
        .where((m) => m.positionSize.decimal > 0.decimal)
        .toList();

    final allEntrustList = ref.read(allEntrustProvider(_coinType));

    final copyTradeType = ref.read(copyTradeListTypeProvider);
    int leaderCount = 0;

    if (isLeader) {
      final summaryList = ref.read(leaderSummaryListProvider);
      final detailsList = ref.read(leaderListProvider);
      final allList = copyTradeType == MSXJCCurrentTrackType.details
          ? detailsList
          : summaryList;
      final filteredList = _filterListBySymbol(
          allList, isHideOther, symbol, (item) => item.symbolName);
      leaderCount = filteredList.length;
    } else {
      final summaryList = ref.read(followerSummaryListProvider);
      final detailsList = ref.read(followerListProvider);
      final allList = copyTradeType == MSXJCCurrentTrackType.details
          ? detailsList
          : summaryList;
      final filteredList = _filterListBySymbol(
          allList, isHideOther, symbol, (item) => item.symbolName);
      leaderCount = filteredList.length;
    }

    // 获取卡券数量（状态为active的卡券）
    int couponsCount = _couponsCount;
    if (MSXUserInfoManager().isLogin()) {
      final repository = MSXWelfareCenterRepository();
      repository
          .welfareUserCoupon(
        status: MSXWelfareCenterCouponStatus.active,
        limit: 100,
      )
          .then((result) {
        if (!mounted) return;
        List<MSXWelfareCenterCouponModel> showModel = [];
        if (result != null && result.items != null) {
          for (var item in result.items!) {
            if (item != null) {
              if (item.couponType ==
                  MSXWelfareCenterCouponType.futureExperience) {
                if (item.symbols != null &&
                    item.symbols!.contains(ref
                        .read(futuresStateProvider(type: _coinType))
                        .symbolM
                        .symbol)) {
                  showModel.add(item);
                }
              } else {
                showModel.add(item);
              }
            }
          }
          final count =
              showModel.whereType<MSXWelfareCenterCouponModel>().length;
          if (count != _couponsCount) {
            setState(() {
              _couponsCount = count;
            });
          }
        } else {
          setState(() {
            _couponsCount = 0;
          });
        }
      }).onError((error, stackTrace) {
        // 获取失败时保持原值，不更新
      });
    } else {
      // 未登录时，卡券数量设为0
      if (_couponsCount != 0) {
        setState(() {
          _couponsCount = 0;
        });
      }
    }

    // 只在数据真正变化时才调用setState
    if (!mounted) return;
    if (_allPositionListCount != positionList.length ||
        _allEntrustCount != allEntrustList.length ||
        _allLeaderCount != leaderCount ||
        _couponsCount != couponsCount) {
      setState(() {
        _allPositionListCount = positionList.length;
        _allEntrustCount = allEntrustList.length;
        _allLeaderCount = leaderCount;
        _couponsCount = couponsCount;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // 顶部数量直接监听底部列表对应的 Provider，避免列表更新后仍使用旧缓存。
    final positionCount = countActiveFuturesPositions(ref.watch(
        futuresStateProvider(type: _coinType)
            .select((value) => value.allPositionList)));
    final entrustCount = ref.watch(allEntrustProvider(_coinType)).length;
    double labelPaddingSize = MSXAppInfoManager().languageIsEn() ? 8 : 10;
    double paddingSize = 16 - labelPaddingSize;
    final isSimType = _coinType == MSXKlineMarketType.simUType ||
        _coinType == MSXKlineMarketType.simCType;
    List<Widget> tabs = [];

    if (!mounted) {
      return const SizedBox.shrink();
    }

    // 标题和内容、TabController 共用可见页规则，RWA 的卡券入口须一起移除。
    final futuresPageTypes = visibleFuturesPages(
      market: _coinType,
      pageTypes: ref.read(futuresStateProvider(type: _coinType)).futuresPageTypes,
    );

    /// 币本位只有持仓和委托
    if (!shouldLoadOrdinaryCopyTrade(_coinType) || _coinType.isCBased || _coinType.isDemoFutures()) {
      futuresPageTypes.remove(MSXJCFuturesPageType.leader);
    }

    final leaderState = ref.watch(leaderApplyStateProvider);
    final isLeader = leaderState == 1 || leaderState == 2;

    if (!isLeader) {
      futuresPageTypes.remove(MSXJCFuturesPageType.leader);
    }

    for (var element in futuresPageTypes) {
      final title = element.title(context, isLeader);
      if (element == MSXJCFuturesPageType.position) {
        tabs.add(_buildTradeTab('$title($positionCount)'));
      } else if (element == MSXJCFuturesPageType.orders) {
        tabs.add(_buildTradeTab('$title($entrustCount)'));
      } else if (element == MSXJCFuturesPageType.coupons) {
        final couponTitle =
            _couponsCount > 0 ? '$title($_couponsCount)' : title;
        tabs.add(_buildTradeTab(couponTitle));
      } else if (element == MSXJCFuturesPageType.leader) {
        tabs.add(
          Visibility(
            visible: _coinType.isUBased &&
                !isSimType &&
                MSXUserInfoManager().isSubAccount() == false,
            child: _buildTradeTab('$title($_allLeaderCount)'),
          ),
        );
      }
    }

    return Container(
      width: double.infinity,
      height: 40,
      decoration: BoxDecoration(
          // 横栏作为吸顶内容独立绘制背景，避免 Sliver 复用旧图层时露出白色或黑色底色。
          color: context.cvColors().bgFirst,
          border: Border(
              bottom: BorderSide(
                  color: context.cvColors().borderSubtle, width: 0.5))),
      child: Row(
        children: [
          Expanded(
              child: TabBar(
            dividerHeight: 0,
            tabAlignment: TabAlignment.start,
            controller: widget.tabController,
            isScrollable: true,
            indicator: const MSXJCCustomIndicator(radius: 1),
            labelStyle: context.cvColors().textFirst.s14W500,
            unselectedLabelStyle: context.cvColors().textThird.s14W500,
            padding: EdgeInsets.fromLTRB(paddingSize, 0, paddingSize, 0),
            labelColor: context.cvColors().textFirst,
            unselectedLabelColor: context.cvColors().textThird,
            labelPadding:
                EdgeInsets.fromLTRB(labelPaddingSize, 0, labelPaddingSize, 0),
            physics: const NeverScrollableScrollPhysics(),
            // 禁止 pageView 滑动
            tabs: tabs,
          )),
          InkWell(
            onTap: () {
              // 跳转到全部订单页面
              _pushRecordVC();
            },
            child: Padding(
              padding: const EdgeInsets.only(
                left: 16,
                right: 16,
              ),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxSpotOrder,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird, BlendMode.srcIn),
              ),
            ),
          )
        ],
      ),
    );
  }

  /// 统一 Tab 文案行高并靠近底部对齐，避免中英文数字混排时视觉基线偏移。
  Widget _buildTradeTab(String title) {
    return Tab(
      height: 40,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Text(
            title,
            strutStyle: const StrutStyle(
              fontSize: 14,
              height: 20 / 14,
              forceStrutHeight: true,
            ),
          ),
        ),
      ),
    );
  }

  /// 跳转到订单记录的页面
  void _pushRecordVC() {
    if (!mounted) {
      return;
    }
    if (!MSXUserInfoManager().isLogin()) {
      pushToLogin();
      return;
    }

    /// - 这边有个判断有没有开通合约，要是没有有个弹窗 -
    final symbolM = ref.read(futuresStateProvider(type: _coinType)).symbolM;
    // 是否已开通合约
    if (_coinType.isOpenFuture != true) {
      validIsOpenFutures(context, symbolM, coinType: _coinType);
      return;
    }
    if (mounted) {
      context.push(MSXJCFuturesRouters.historyRecordPage(coinType: _coinType));
    }
  }

  void _addListen() {
    ref.listenManual(futuresStateProvider(type: _coinType).select((v) => v.symbolM),
        (previous, next) {
      if (mounted) {
        _configTabCount(title: "symbolM");
        eventBus.fire(MSXFuturesCouponsRefreshEvent(coinType: _coinType));
      }
    });
    // 限价市价
    ref.listenManual(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allLimitMarketEntrustList), (previous, next) {
      if (mounted) {
        _configTabCount(title: "allLimitMarketEntrustList");
      }
    });
    // 止盈止损
    ref.listenManual(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allStopPLEntrustList), (previous, next) {
      if (mounted) {
        _configTabCount(title: "allStopPLEntrustList");
      }
    });
    // 计划委托
    ref.listenManual(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allPlanEntrustList), (previous, next) {
      if (mounted) {
        _configTabCount(title: "allPlanEntrustList");
      }
    });
    // 跟踪委托
    ref.listenManual(
        futuresStateProvider(type: _coinType)
            .select((v) => v.allTrackOrdersList), (previous, next) {
      if (mounted) {
        _configTabCount(title: "allTrackOrdersList");
      }
    });
    // 所有的持仓
    ref.listenManual(
        futuresStateProvider(type: _coinType).select((v) => v.allPositionList),
        (previous, next) {
      if (mounted) {
        _configTabCount(title: "allPositionList");
      }
    });
    // 数量单位类型
    ref.listenManual(futuresStateProvider(type: _coinType).select((v) => v.unitType),
        (previous, next) {
      if (mounted) {
        _configTabCount(title: "unitType");
      }
    });
    // 用户资金列表
    ref.listenManual(
        futuresStateProvider(type: _coinType).select((v) => v.balanceModelList),
        (previous, next) {
      if (mounted) {
        _configTabCount(title: "balanceModelList");
      }
    });
    // 监听杠杆分层数据
    ref.listenManual(
        futuresStateProvider(type: _coinType).select((v) => v.allLeverList),
        (previous, next) {
      if (mounted) {
        _configTabCount(title: "allLeverList");
      }
    });
    // 是否隐藏其他合约
    ref.listenManual(hideOtherSymbolProvider, (previous, next) {
      if (mounted) {
        _configTabCount(title: "hideOtherSymbolProvider");
      }
    });
    ref.listenManual(leaderSummaryListProvider, (previous, next) {
      if (mounted) {
        _configTabCount(title: "leaderListProvider(2)");
      }
    });
    ref.listenManual(followerSummaryListProvider, (previous, next) {
      if (mounted) {
        _configTabCount(title: "followerListProvider(2)");
      }
    });
    ref.listenManual(copyTradeListTypeProvider, (previous, next) {
      if (mounted) {
        _configTabCount(title: "copyTradeListTypeProvider");
      }
    });
    // 监听卡券数量变化
    if (Get.isRegistered<MSXFutureCouponBadgeService>()) {
      final service = Get.find<MSXFutureCouponBadgeService>();
      service.availableCoupons.listen((_) {
        if (mounted) {
          _configTabCount(title: "availableCoupons");
        }
      });
    }
  }
}
