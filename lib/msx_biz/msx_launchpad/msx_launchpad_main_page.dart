import 'package:flutter_sticky_header/flutter_sticky_header.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_router/msx_launchpad_routers.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_main_bottom_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_share_widget.dart';
import 'package:msx/msx_common/msx_widget_extension.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_main_header_widget.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_item_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXLaunchpadMainPage extends StatefulWidget {
  const MSXLaunchpadMainPage({super.key});

  @override
  State<MSXLaunchpadMainPage> createState() => MSX_LaunchpadMainPageState();
}

class MSX_LaunchpadMainPageState extends State<MSXLaunchpadMainPage>
    with LifecycleAware, LifecycleMixin {
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);
  final ScrollController _scrollController = ScrollController();

  MSXLaunchpadMainHeaderWidgetModel? _headerModel;

  /// 本地时间与系统时间的差值
  Duration _timeDifference = Duration.zero;

  List<MSXStarterIeoList>? _sourceIeoData;

  /// Launchpad 数据
  // 进行中
  List<MSXStarterIeoList>? _ongoingList;

  // 最新结束
  MSXStarterIeoList? _latestClosed;

  // 历史涨幅最高
  MSXStarterIeoList? _highestClosed;

  @override
  void initState() {
    super.initState();
    MSXEventsTrackUtil.track(MSXLaunchpadEvent.launchpadPageView.name);
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _onRefresh();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().jc_launchpad,
        actions: [
          InkWell(
            onTap: () {
              showLaunchpadShareWidget(context);
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                  top: 5, start: 5, bottom: 5, end: 10),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxCopyNewShareImg,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcATop,
                ),
              ),
            ),
          ),
          InkWell(
            onTap: () {
              if (MSXUserInfoManager().isLogin() == false) {
                pushToLogin();
                return;
              }
              context.push(MSXLaunchpadRouters.launchpadRecord);
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                  top: 5, start: 10, bottom: 5),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxFinanceNewFinanceIconRecord,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                  context.cvColors().textFirst,
                  BlendMode.srcATop,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SmartRefresher(
        controller: _refreshController,
        onRefresh: _onRefresh,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            _headerWidget(context),
            _onGoingItemsListWidget(context),
            _closeItemWidget(context),
            _bottomWidget(),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  return SizedBox(height: kJCScreenUtil.bottomBarHeight + 10);
                },
                childCount: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 汇总数据
  Widget _headerWidget(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          return MSXLaunchpadMainHeaderWidget(model: _headerModel);
        },
        childCount: 1,
      ),
    );
  }

  /// 正在进行
  Widget _onGoingItemsListWidget(BuildContext context) {
    List<MSXStarterIeoList>? data;
    bool haveOngoing = false;
    final ongoing = _ongoingList;
    if (ongoing != null) {
      if (ongoing.isEmpty) {
        final close = _latestClosed;
        if (close != null) {
          data = [close];
        }
      } else {
        haveOngoing = true;
        data = ongoing;
      }
    }

    return SliverStickyHeader(
      sticky: false,
      header: _sectionHeaderWidget(context,
          isOngoing: true, ongoingCount: haveOngoing ? data?.length : null),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (data == null) {
              return const MSXLaunchpadItemShimmerWidget();
            } else {
              final item = data[index];
              return VisibilityDetector(
                key: Key(item.configFormName.toString()),
                onVisibilityChanged: (info) {
                  if (info.visibleFraction > 0.3) {
                    MSXEventsTrackUtil.track(
                        MSXLaunchpadEvent.launchpadProjectExposure.name,
                        properties: {
                          'project_id': item.id,
                          'project_name': item.name,
                        });
                  }
                },
                child: MSXLaunchpadItemWidget(
                  model: MSXLaunchpadItemWidgetModel.fromData(item,
                      timeDifference: _timeDifference),
                  statusStyle:
                      haveOngoing ? null : MSXLaunchpadItemStatus.underway,
                  onPressed: () {
                    MSXLaunchpadRouters.goLaunchpadDetail(context,
                        id: item.id ?? 0, name:  item.name ?? '');
                  },
                  onRefresh: _onRefresh,
                ),
              );
            }
          },
          childCount: data != null ? data.length : 1,
        ),
      ),
    );
  }

  /// 已结束
  Widget _closeItemWidget(BuildContext context) {
    MSXStarterIeoList? data = _highestClosed;

    return SliverStickyHeader(
      sticky: false,
      header: _sectionHeaderWidget(context, isOngoing: false, onTap: () {
        context.push(MSXLaunchpadRouters.launchpadHistory);
      }),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            if (data == null) {
              return const MSXLaunchpadItemShimmerWidget();
            } else {
              return VisibilityDetector(
                key: Key(data.configFormName.toString()),
                onVisibilityChanged: (info) {
                  if (info.visibleFraction > 0.3) {
                    MSXEventsTrackUtil.track(
                        MSXLaunchpadEvent.launchpadProjectExposure.name,
                        properties: {
                          'project_id': data.id,
                          'project_name': data.name,
                        });
                  }
                },
                child: MSXLaunchpadItemWidget(
                  model: MSXLaunchpadItemWidgetModel.fromData(data,
                      timeDifference: _timeDifference),
                  onPressed: () {
                    MSXLaunchpadRouters.goLaunchpadDetail(context,
                        id: data.id ?? 0, name: data.name ?? '');
                  },
                  onRefresh: _onRefresh,
                ),
              );
            }
          },
          childCount: 1,
        ),
      ),
    );
  }

  // 底部 widget
  Widget _bottomWidget() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          return const MSXLaunchpadMainBottomWidget();
        },
        childCount: 1,
      ),
    );
  }

  /// 分组头
  Widget _sectionHeaderWidget(BuildContext context,
      {required bool isOngoing, int? ongoingCount, VoidCallback? onTap}) {
    String title;
    if (isOngoing) {
      if (ongoingCount != null) {
        title = '${context.l10n().tag_ongoing}($ongoingCount)';
      } else {
        title = context.l10n().tag_ongoing;
      }
    } else {
      title = context.l10n().tag_closed;
    }
    return Container(
      height: 46,
      color: context.cvColors().bgFirst,
      padding: const EdgeInsetsDirectional.only(start: 20, end: 20, top: 26),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: context.h1().copyWith(fontWeight: MSXFontWeightXT.medium2),
          ),
          Visibility(
            visible: !isOngoing,
            child: InkWell(
              onTap: onTap,
              child: Row(
                children: [
                  Text(
                    context.l10n().flutter_more,
                    style:
                        context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                  ),
                  const SizedBox(width: 6),
                  SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                    width: 6,
                    height: 10,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcIn),
                  ).toRtl(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onRefresh() {
    _getStatisticData();
    _getSystemTime();
    _getIeo();
  }

  /// IEO 统计指标
  void _getStatisticData() {
    MSXStarterRepository().getIeoStatistic().then((value) {
      if (value != null) {
        setState(() {
          _headerModel = MSXLaunchpadMainHeaderWidgetModel.fromStatistic(value);
        });
      }
      _refreshController.refreshCompleted();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
      _refreshController.refreshFailed();
    });
  }

  /// 获取系统时间
  void _getSystemTime() {
    MSXStarterRepository().getServiceTime().then((value) {
      final serverTime = value?.serverTime;
      if (serverTime != null) {
        _timeDifference = DateTime.fromMillisecondsSinceEpoch(serverTime)
            .difference(DateTime.now());
        _disposalIeoData();
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// Launchpad
  void _getIeo() {
    MSXStarterRepository().getIeoConfigList().then((value) {
      _sourceIeoData = value;
      _disposalIeoData();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  void _disposalIeoData() {
    final data = _sourceIeoData;
    if (data != null) {
      final timeDifference = _timeDifference;
      final serverTime =
          DateTime.now().add(timeDifference).millisecondsSinceEpoch;
      // 进行中
      List<MSXStarterIeoList> underwayList = [];
      // 即将开始
      List<MSXStarterIeoList> upcomingList = [];
      // 结束
      List<MSXStarterIeoList> closingList = [];
      for (var element in data) {
        final startTime =
            element.startTime ?? DateTime.now().millisecondsSinceEpoch;
        final endTime =
            element.endTime ?? DateTime.now().millisecondsSinceEpoch;
        if (serverTime < startTime) {
          upcomingList.add(element);
        } else if (serverTime < endTime) {
          underwayList.add(element);
        } else {
          closingList.add(element);
        }
      }
      underwayList.sort((a, b) => (a.endTime ?? 0).compareTo(b.endTime ?? 0));
      upcomingList
          .sort((a, b) => (a.startTime ?? 0).compareTo(b.startTime ?? 0));
      closingList.sort((a, b) => (b.endTime ?? 0).compareTo(a.endTime ?? 0));

      // 最新结束
      final latestClosed = closingList.firstOrNull;
      closingList
          .sort((a, b) => (b.allTimeHigh ?? 0).compareTo(a.allTimeHigh ?? 0));
      // 历史涨幅最高
      MSXStarterIeoList? highestClosed;
      if (latestClosed != null) {
        highestClosed = closingList.first;
        if (highestClosed.id == latestClosed.id && closingList.length > 1) {
          highestClosed = closingList[1];
        }
      }

      setState(() {
        _ongoingList = underwayList + upcomingList;
        _latestClosed = latestClosed;
        _highestClosed = highestClosed;
      });
    }
  }
}
