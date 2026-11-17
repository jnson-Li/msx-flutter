import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_keep_alive_wrapper.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_widgets/msx_custom_indicator.dart';
import 'package:msx/main.dart';

class MSXNotificationsPage extends StatefulWidget {
  const MSXNotificationsPage({
    super.key,
    this.type,
    this.typeCode,
    this.title,
    this.tag,
    this.onRead,
    this.hasTitle = true,
    this.repository,
  });

  final MSXNotificationType? type;

  final String? typeCode;

  final String? title;

  final MSXNotificationTag? tag;

  final VoidCallback? onRead;

  final bool? hasTitle;

  final MSXNotificationsRepository? repository;

  @override
  State<MSXNotificationsPage> createState() => MSXNotificationsPageState();
}

class MSXNotificationsPageState extends State<MSXNotificationsPage> {
  late final _repository = widget.repository ?? MSXNotificationsRepository();
  final _requestVersions = <int?, int>{};
  final _loadingTabs = <int?>{};
  int _pageIndex = 1;

  final RefreshController _refreshController1 = RefreshController();
  RefreshController? _refreshController2;

  List<MSXNotificationWidgetModel>? _list1;
  List<MSXNotificationWidgetModel>? _list2Futures; // 最新上线-合约

  String? get _effectiveTypeCode =>
      (widget.typeCode != null && widget.typeCode!.isNotEmpty)
          ? widget.typeCode
          : widget.type?.value.toString();

  bool get _isLatestOnline =>
      widget.type == MSXNotificationType.latestOnline ||
      _effectiveTypeCode == '2';

  bool get _isImportant =>
      widget.type == MSXNotificationType.important || _effectiveTypeCode == '4';

  bool get _showFuturesTab =>
      Global.channelConfigModel?.appConfig?.showFutures == true;

  @override
  void initState() {
    super.initState();
    if (_isLatestOnline) {
      _getData(transactionType: 1);
      _refreshController1.loadNoData();
      if (_showFuturesTab) {
        _refreshController2 = RefreshController();
        _getData(transactionType: 2);
        _refreshController2?.loadNoData();
      }
    } else {
      _getData();
      _refreshController1.loadNoData();
    }
  }

  @override
  void dispose() {
    super.dispose();
    EasyThrottle.cancelAll();
    _refreshController1.dispose();
    _refreshController2?.dispose();
  }

  Widget singleListWidget({int? transactionType, RefreshController? refreshController}) {
    final mList = transactionType == 2 ? _list2Futures : _list1;
    return SafeArea(
      child: SmartRefresher(
        controller: refreshController ?? _refreshController1,
        enablePullUp: true,
        onRefresh: () => _onRefresh(transactionType: transactionType),
        onLoading: () => _onLoading(transactionType: transactionType),
        child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 0),
            itemCount: mList == null
                ? 5
                : mList.isEmpty
                    ? 1
                    : mList.length,
            separatorBuilder: (context, index) =>
                const MSXCommonDividerLine(),
            itemBuilder: (context, index) {
              return _itemBuilder(context: context, index: index, transactionType: transactionType);
            }),
      ),
    );
  }

  /// 最新上线 tab：hideFutures 时仅展示现货 Tab，否则展示现货 + 合约
  Widget popularWidget() {
    final tabCount = _showFuturesTab ? 2 : 1;
    final tabs = <Widget>[
      Tab(text: context.l10n().wallet_spot),
      if (_showFuturesTab) Tab(text: context.l10n().wallet_contract),
    ];
    final tabViews = <Widget>[
      MSXKeepAliveWrapper(
        child: singleListWidget(
            transactionType: 1, refreshController: _refreshController1),
      ),
      if (_showFuturesTab)
        MSXKeepAliveWrapper(
          child: singleListWidget(
              transactionType: 2, refreshController: _refreshController2),
        ),
    ];

    return DefaultTabController(
      length: tabCount,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 44,
            child: TabBar(
              labelColor: context.cvColors().textFirst,
              labelStyle: context.cvColors().textFirst.s16W700,
              unselectedLabelColor: context.cvColors().textThird,
              unselectedLabelStyle: context.cvColors().textThird.s16W700,
              indicatorWeight: 2,
              indicatorColor: context.cvColors().textFirst,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelPadding: const EdgeInsets.only(left: 16),
              indicator: const MSXJCCustomIndicator(indHeight: 2),
              tabs: tabs,
            ),
          ),
          const SizedBox(height: 1),
          MSXCommonDividerLine(color: context.cvColors().borderSubtle),
          Expanded(
            child: TabBarView(
              children: tabViews,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appBarTitle = (widget.title != null && widget.title!.isNotEmpty)
        ? widget.title!
        : (widget.type?.name(context) ?? '');
    return Scaffold(
        appBar: widget.hasTitle == true ? MSXJCAppBar(title: appBarTitle) : null,
        body: _isLatestOnline
            ? popularWidget()
            : singleListWidget());
  }

  _onRefresh({int? transactionType}) {
    _getData(transactionType: transactionType);
  }

  _onLoading({int? transactionType}) {
    _getData(isRefresh: false, transactionType: transactionType);
  }

  /// 数据请求
  void _getData({bool isRefresh = true, int? transactionType}) {
    final listForTab = transactionType == 2 ? _list2Futures : _list1;
    RefreshController? controller =
        transactionType == 2 ? _refreshController2 : _refreshController1;
    if (!isRefresh && _loadingTabs.contains(transactionType)) return;
    if (!isRefresh && (listForTab == null || listForTab.isEmpty)) {
      controller?.loadNoData();
      return;
    }
    final version = (_requestVersions[transactionType] ?? 0) + 1;
    _requestVersions[transactionType] = version;
    _loadingTabs.add(transactionType);
    bool isCurrent() => mounted && _requestVersions[transactionType] == version;
    final nextPageIndex = isRefresh ? 1 : (_pageIndex + 1);

    _repository.getUserLetterList(
            tag: widget.tag?.value,
            type: widget.type?.value,
            typeCode: _effectiveTypeCode,
            since: (_isImportant || isRefresh) ? null : listForTab?.last.id,
            pageIndex: _isImportant ? nextPageIndex : null,
            transactionType: transactionType)
        .then((value) {
      if (!isCurrent()) return;
      if (_isImportant) _pageIndex = nextPageIndex;
      final list = value?.list ?? [];
      var readList = <String>[];
      for (var element in list) {
        if ((element.appClickUrl == null || element.appClickUrl!.isEmpty) && element.isRead != 1) {
          element.isRead = 1;
          readList.add(element.id.toString());
        }
      }
      _readLetters(readList);
      if (isRefresh) {
        controller?.refreshCompleted(resetFooterState: list.length == 10);
        setState(() {
          transactionType == 2
              ? _list2Futures =
                  list.mapNotNull((element) => MSXNotificationWidgetModel.fromLetter(element)).toList()
              : _list1 = list
                  .mapNotNull((element) => MSXNotificationWidgetModel.fromLetter(element))
                  .toList();
        });
      } else {
        if (list.length < 10) {
          controller?.loadNoData();
        } else {
          controller?.loadComplete();
        }
        setState(() {
          transactionType == 2
              ? _list2Futures?.addAll(list
                  .mapNotNull((element) => MSXNotificationWidgetModel.fromLetter(element))
                  .toList())
              : _list1?.addAll(list
                  .mapNotNull((element) => MSXNotificationWidgetModel.fromLetter(element))
                  .toList());
        });
      }
    }).onError((error, stackTrace) {
      if (!isCurrent()) return;
      if (isRefresh) {
        controller?.refreshFailed();
      } else {
        controller?.loadFailed();
      }
      logger.e(error.toString());
    }).whenComplete(() {
      if (isCurrent()) _loadingTabs.remove(transactionType);
    });
  }

  Widget? _itemBuilder({required BuildContext context, required int index, int? transactionType}) {
    final list = transactionType == 2 ? _list2Futures : _list1;
    if (list != null) {
      if (list.isEmpty) {
        return const MSXEmptyDataWidget();
      }
      final data = list[index];
      return MSXNotificationWidget(
        model: data,
        onTap: () {
          EasyThrottle.throttle('read-notifications', const Duration(milliseconds: 500), () {
            _onTap(data);
            _onJump(data);
          });
        },
      );
    } else {
      return const MSXNotificationShimmerWidget();
    }
  }

  _onTap(MSXNotificationWidgetModel data) {
    setState(() {
      if (data.isRead == false) {
        data.isRead = true;
        _readLetter(data.id.toString());
      }
    });
  }

  _onJump(MSXNotificationWidgetModel data) {
    final uri = data.appClickUrl;
    final isQuestionnaire =
        data.webClickUrl?.contains('/futures/satisfication') == true;
    if ((isQuestionnaire || (uri != null && uri.isNotEmpty)) &&
        data.groupCode != null &&
        data.groupCode!.isNotEmpty) {
      _repository
          .reportUserLetterClick(groupCode: data.groupCode!)
          .onError((error, stackTrace) => null);
    }
    // 拦截合约下单问卷
    if (isQuestionnaire) {
      context.push(MSXRouterManifest.futuresQuestionnaire);
      return;
    }
    if (uri != null && uri.isNotEmpty) {
      pushTo(context, uri: uri);
      return;
    }
    final letterId = data.id ?? '';
    if (letterId.isEmpty) return;
    final pageTitle = (widget.title != null && widget.title!.isNotEmpty)
        ? widget.title!
        : (widget.type?.name(context) ?? '');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MSXNotificationDetailPage(
          letterId: letterId,
          pageTitle: pageTitle,
          repository: _repository,
          initialLetter: MSXUserLetterModel(
            id: data.id,
            title: data.title,
            subtitle: data.subtitle,
            content: data.content,
            createTime: data.time,
            hotActivityImageUrl: data.imageUrl,
            webClickUrl: data.webClickUrl,
            appClickUrl: data.appClickUrl,
            groupCode: data.groupCode,
            type: data.type,
          ),
        ),
      ),
    );
  }

  _readLetters(List<String> letterIds) {
    for (var letterId in letterIds) {
      _readLetter(letterId);
    }
  }

  _readLetter(String? letterId) {
    _repository.userLetterRead(userLetterId: letterId).then((value) {
      if (mounted) widget.onRead?.call();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 设置已读
  void setRead() {
    setState(() {
      _list1?.forEach((element) {
        element.isRead = true;
      });
    });
  }
}
