import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notifications_cache.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_Routers.dart';

class MSXNotificationsPage extends StatefulWidget {
  const MSXNotificationsPage({
    super.key,
    this.type,
    this.typeCode,
    this.title,
    this.tag,
    this.hasTitle = true,
    this.repository,
    this.enableCache,
  });

  final MSXNotificationType? type;

  final String? typeCode;

  final String? title;

  final MSXNotificationTag? tag;

  final bool? hasTitle;

  final MSXNotificationsRepository? repository;

  @visibleForTesting
  final bool? enableCache;

  @override
  State<MSXNotificationsPage> createState() => MSXNotificationsPageState();
}

class MSXNotificationsPageState extends State<MSXNotificationsPage> {
  late final _repository = widget.repository ?? MSXNotificationsRepository();
  int _requestVersion = 0;
  bool _isLoading = false;
  int _pageIndex = 1;

  final RefreshController _refreshController1 = RefreshController();

  List<MSXNotificationWidgetModel>? _list1;

  String? get _effectiveTypeCode =>
      (widget.typeCode != null && widget.typeCode!.isNotEmpty)
          ? widget.typeCode
          : widget.type?.value.toString();

  bool get _isImportant =>
      widget.type == MSXNotificationType.important || _effectiveTypeCode == '4';

  String get _cacheUserId => MSXUserInfoManager().userId ?? '';

  String get _cacheKey => '${widget.tag?.value ?? ''}:${_effectiveTypeCode ?? ''}';

  bool get _useCache => widget.enableCache ?? (widget.repository == null);

  @override
  void initState() {
    super.initState();
    if (_useCache) {
      _list1 = MSXNotificationsCache.getFirstPage(_cacheUserId, _cacheKey);
    }
    _getData();
    _refreshController1.loadNoData();
  }

  @override
  void dispose() {
    super.dispose();
    EasyThrottle.cancelAll();
    _refreshController1.dispose();
  }

  Widget singleListWidget() {
    final mList = _list1;
    return SafeArea(
      child: SmartRefresher(
        controller: _refreshController1,
        enablePullUp: true,
        onRefresh: _onRefresh,
        onLoading: _onLoading,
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
              return _itemBuilder(context: context, index: index);
            }),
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
        body: singleListWidget());
  }

  void _onRefresh() {
    _getData();
  }

  void _onLoading() {
    _getData(isRefresh: false);
  }

  /// 数据请求
  void _getData({bool isRefresh = true}) {
    if (!isRefresh && _isLoading) return;
    if (!isRefresh && (_list1 == null || _list1!.isEmpty)) {
      _refreshController1.loadNoData();
      return;
    }
    final version = ++_requestVersion;
    _isLoading = true;
    bool isCurrent() => mounted && _requestVersion == version;
    final nextPageIndex = isRefresh ? 1 : (_pageIndex + 1);

    _repository
        .getUserLetterList(
            tag: widget.tag?.value,
            type: widget.type?.value,
            typeCode: _effectiveTypeCode,
            since: (_isImportant || isRefresh) ? null : _list1?.last.id,
            pageIndex: _isImportant ? nextPageIndex : null)
        .then((value) {
      if (!isCurrent()) return;
      if (_isImportant) _pageIndex = nextPageIndex;
      final list = value?.list ?? [];
      var readList = <String>[];
      for (var element in list) {
        if ((element.appClickUrl == null || element.appClickUrl!.isEmpty) &&
            element.isRead != 1) {
          element.isRead = 1;
          readList.add(element.id.toString());
        }
      }
      _readLetters(readList);
      if (isRefresh) {
        final refreshed = list
            .mapNotNull(
                (element) => MSXNotificationWidgetModel.fromLetter(element))
            .toList();
        if (_useCache) {
          MSXNotificationsCache.saveFirstPage(_cacheUserId, _cacheKey, refreshed);
        }
        _refreshController1.refreshCompleted(
            resetFooterState: list.length == 10);
        setState(() {
          _list1 = refreshed;
        });
      } else {
        if (list.length < 10) {
          _refreshController1.loadNoData();
        } else {
          _refreshController1.loadComplete();
        }
        setState(() {
          _list1?.addAll(list
              .mapNotNull(
                  (element) => MSXNotificationWidgetModel.fromLetter(element))
              .toList());
        });
      }
    }).onError((error, stackTrace) {
      if (!isCurrent()) return;
      if (isRefresh) {
        _refreshController1.refreshFailed();
      } else {
        _refreshController1.loadFailed();
      }
      logger.e(error.toString());
    }).whenComplete(() {
      if (isCurrent()) _isLoading = false;
    });
  }

  Widget? _itemBuilder({required BuildContext context, required int index}) {
    final list = _list1;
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
    final isQuestionnaire =
        data.webClickUrl?.contains('/futures/satisfication') == true;
    // 拦截合约下单问卷
    if (isQuestionnaire) {
      if (data.groupCode != null && data.groupCode!.isNotEmpty) {
        _repository
            .reportUserLetterClick(groupCode: data.groupCode!)
            .onError((error, stackTrace) {
          logger.w('Report notification click failed: ${error.runtimeType}');
          return null;
        });
      }
      context.push(MSXRouterManifest.futuresQuestionnaire);
      return;
    }
    final letterId = data.id ?? '';
    if (letterId.isEmpty) return;
    final pageTitle = (widget.title != null && widget.title!.isNotEmpty)
        ? widget.title!
        : (widget.type?.name(context) ?? '');
    Navigator.push(
      context,
      MSXPerformancePageRoute(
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

  void _readLetters(List<String> letterIds) {
    if (letterIds.isEmpty) return;
    _handleReadRequest(
      _repository.userLetterReadBatch(letterIds),
      count: letterIds.length,
    );
  }

  void _readLetter(String? letterId) {
    _handleReadRequest(
      _repository.userLetterRead(userLetterId: letterId),
      count: 1,
    );
  }

  void _handleReadRequest(Future<bool?> request, {required int count}) {
    request.onError((error, stackTrace) {
      logger.e('Mark notifications read failed (count=$count): ${error.runtimeType}');
      return null;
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
