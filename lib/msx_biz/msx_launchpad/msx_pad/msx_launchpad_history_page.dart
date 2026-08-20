import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_starter/msx_starter_repository.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_enum/msx_launchpad_enum.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_widgets/msx_launchpad_item_widget.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_biz/msx_launchpad/msx_router/msx_launchpad_routers.dart';

class MSXLaunchpadHistoryPage extends StatefulWidget {
  const MSXLaunchpadHistoryPage({super.key});

  @override
  State<MSXLaunchpadHistoryPage> createState() => MSX_LaunchpadHistoryPageState();
}

class MSX_LaunchpadHistoryPageState extends State<MSXLaunchpadHistoryPage>
    with LifecycleAware, LifecycleMixin {
  final _refreshController = RefreshController(initialRefresh: false);

  /// 本地时间与系统时间的差值
  Duration _timeDifference = Duration.zero;

  List<MSXStarterIeoList>? _sourceIeoData;

  /// Launchpad 数据
  List<MSXStarterIeoList>? _ongoingList;
  List<MSXStarterIeoList>? _closingList;

  /// 筛选类型
  MSXLaunchpadProductType? _filterType;
  List<MSXStarterIeoList>? _showList;

  @override
  void dispose() {
    _refreshController.dispose();
    super.dispose();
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
    final data = _showList;
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().launchpad_historical_projects,
        actions: [
          InkWell(
            onTap: () {
              // 筛选
              showActionChooseBottomSheet(
                context,
                defaultSelectedItem:
                    _filterType?.name(context) ?? context.l10n().all,
                actions: [
                  context.l10n().all,
                  MSXLaunchpadProductType.discount.name(context),
                  MSXLaunchpadProductType.airDrop.name(context),
                  MSXLaunchpadProductType.overFund.name(context),
                ],
                itemClicked: (value) {
                  switch (value) {
                    case 1:
                      _filterType = MSXLaunchpadProductType.discount;
                      break;
                    case 2:
                      _filterType = MSXLaunchpadProductType.airDrop;
                      break;
                    case 3:
                      _filterType = MSXLaunchpadProductType.overFund;
                      break;
                    default:
                      _filterType = null;
                      break;
                  }
                  _filterData();
                },
              );
            },
            child: SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxSpotScreenIcon),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop)),
          ),
        ],
      ),
      body: SmartRefresher(
        controller: _refreshController,
        onRefresh: _onRefresh,
        child: ListView.builder(
          itemCount: data != null
              ? data.isEmpty
                  ? 1
                  : data.length
              : 5,
          itemBuilder: _itemBuilder,
        ),
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    final data = _showList;
    if (data == null) {
      return const MSXLaunchpadItemShimmerWidget();
    } else if (data.isEmpty) {
      return const MSXEmptyDataWidget();
    } else {
      final item = data[index];
      return MSXLaunchpadItemWidget(
        model: MSXLaunchpadItemWidgetModel.fromData(item,
            timeDifference: _timeDifference),
        onPressed: () {
          MSXLaunchpadRouters.goLaunchpadDetail(context,
              id: item.id ?? 0, name: item.name ?? '');
        },
        onRefresh: _onRefresh,
      );
    }
  }

  void _onRefresh() {
    _getSystemTime();
    _getIeo();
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
      _refreshController.refreshCompleted();
    }).onError((error, stackTrace) {
      _refreshController.refreshFailed();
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

      _ongoingList = underwayList + upcomingList;
      _closingList = closingList;

      _filterData();
    }
  }

  void _filterData() {
    var data = _closingList;
    if (data != null) {
      switch (_filterType) {
        case MSXLaunchpadProductType.ieo:
        case MSXLaunchpadProductType.discount:
          data = data
              .filter((element) =>
                  element.configFormName == MSXLaunchpadProductType.ieo ||
                  element.configFormName == MSXLaunchpadProductType.discount)
              .toList();
          break;
        case MSXLaunchpadProductType.airDrop:
          data = data
              .filter((element) =>
                  element.configFormName == MSXLaunchpadProductType.airDrop)
              .toList();
          break;
        case MSXLaunchpadProductType.overFund:
          data = data
              .filter((element) =>
                  element.configFormName == MSXLaunchpadProductType.overFund)
              .toList();
          break;
        case null:
          break;
      }
    }
    setState(() {
      _showList = data;
    });
  }
}
