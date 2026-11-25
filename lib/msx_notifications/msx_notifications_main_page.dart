import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_biz/msx_settings/msx_index.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notifications_cache.dart';
import 'package:msx/msx_notifications/msx_notifications_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_type_item_widget.dart'; // 新增
import 'package:msx/msx_notifications/msx_widget/msx_notification_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_horizontal_safe_area.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/generated/jc_assets.dart';

/// 消息中心
class MSXNotificationsMainPage extends StatefulWidget {
  const MSXNotificationsMainPage({
    super.key,
    this.tag,
    this.repository,
    this.enableCache,
  });

  final MSXNotificationTag? tag;
  final MSXNotificationsRepository? repository;
  @visibleForTesting
  final bool? enableCache;

  @override
  State<MSXNotificationsMainPage> createState() => MSX_NotificationsMainPageState();
}

class MSX_NotificationsMainPageState extends State<MSXNotificationsMainPage> {
  List<MSXUserLetterGroupModel>? _list;
  late final _repository = widget.repository ?? MSXNotificationsRepository();
  int _loadId = 0;
  bool _isLoading = false;
  bool _readingAll = false;

  String get _cacheUserId => MSXUserInfoManager().userId ?? '';

  bool get _useCache => widget.enableCache ?? (widget.repository == null);

  @override
  void initState() {
    super.initState();
    if (widget.tag != MSXNotificationTag.copyTrading) {
      final cached = _useCache
          ? MSXNotificationsCache.getGroups(_cacheUserId)
          : null;
      if (cached != null) {
        _list = cached;
        _isLoading = false;
      } else {
        _isLoading = true;
      }
      _getData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().notifications,
        actions: [
          InkWell(
            key: const ValueKey('notifications-read-all'),
            onTap: _readAll,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsNotificationClean,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop),
              ),
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: () {
              context.push(MSXSettingsRouters.settingsNotificationPath);
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 5, left: 5, bottom: 5),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsNotificationSetting,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcATop),
              ),
            ),
          ),
        ],
      ),
      body: widget.tag == MSXNotificationTag.copyTrading
          ? MSXNotificationsPage(type: MSXNotificationType.system, tag: widget.tag,hasTitle: false,)
          // 导航栏已独立避让系统边缘，正文按剩余宽度渲染通知和未读角标。
          : MSXHorizontalSafeArea(child: _buildGroupList(context)),
    );
  }

  Widget _buildGroupList(BuildContext context) {
    final groups = _list;
    if (_isLoading && (groups == null || groups.isEmpty)) {
      return ListView.builder(
        padding: const EdgeInsets.only(top: 8),
        itemCount: 4,
        itemBuilder: (context, index) => const MSXNotificationShimmerWidget(),
      );
    }
    if (groups == null || groups.isEmpty) {
      return const Center(child: MSXEmptyDataWidget());
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8),
      itemCount: groups.length,
      itemBuilder: (context, index) {
        final item = groups[index];
        return MSXNotificationTypeItemWidget(
          type: item.type,
          typeCode: item.effectiveTypeCode,
          title: item.name,
          iconDay: item.iconDay,
          iconNight: item.iconNight,
          unreadCount: item.unreadNum ?? 0,
          content: item.content ?? '',
          createTime: item.createTime ?? 0,
          onTap: () {
            _navigateToNotificationsPage(
              type: item.type,
              typeCode: item.effectiveTypeCode,
              title: item.name,
            );
          },
        );
      },
    );
  }

  Future<void> _navigateToNotificationsPage({
    MSXNotificationType? type,
    String? typeCode,
    String? title,
  }) async {
    await Navigator.push(
      context,
      MSXPerformancePageRoute(
        builder: (context) => MSXNotificationsPage(
          type: type,
          typeCode: typeCode,
          title: title,
          repository: _repository,
        ),
      ),
    );
    if (mounted) await _getData();
  }

  Future<void> _getData() async {
    final id = ++_loadId;
    if (_list == null && !_isLoading && mounted) {
      setState(() => _isLoading = true);
    }
    try {
      final groups = await _repository.getUserLetterGroup();
      if (!mounted || id != _loadId) return;
      if (groups != null && _useCache) {
        MSXNotificationsCache.saveGroups(_cacheUserId, groups);
      }
      setState(() {
        _isLoading = false;
        if (groups != null) {
          _list = groups;
        }
      });
    } catch (error) {
      logger.e('Notification groups failed: ${error.runtimeType}');
      if (!mounted || id != _loadId) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _readAll() async {
    if (_readingAll) return;
    _readingAll = true;
    try {
      final success = await _repository.userLetterRead();
      if (!mounted || success != true) return;
      _loadId++;
      setState(() {
        for (final group in _list ?? <MSXUserLetterGroupModel>[]) {
          group.unreadNum = 0;
        }
      });
      if (_useCache && _list != null) {
        MSXNotificationsCache.saveGroups(_cacheUserId, _list!);
      }
      XCMToast.success(context.l10n().notification_read);
      await _getData();
    } catch (error) {
      logger.e('Mark all notifications read failed: ${error.runtimeType}');
    } finally {
      _readingAll = false;
    }
  }
}
