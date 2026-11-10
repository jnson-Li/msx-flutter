import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_biz/msx_settings/msx_index.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_toast.dart';

import 'package:msx/msx_notifications/msx_enum/msx_notifications_enum.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notifications_page.dart';
import 'package:msx/msx_notifications/msx_widget/msx_notification_type_item_widget.dart'; // 新增
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/generated/jc_assets.dart';

/// 消息中心
class MSXNotificationsMainPage extends StatefulWidget {
  const MSXNotificationsMainPage({super.key, this.tag, this.repository});

  final MSXNotificationTag? tag;
  final MSXNotificationsRepository? repository;

  @override
  State<MSXNotificationsMainPage> createState() => MSX_NotificationsMainPageState();
}

class MSX_NotificationsMainPageState extends State<MSXNotificationsMainPage> {
  List<MSXUserLetterGroupModel>? _list;
  late final _repository = widget.repository ?? MSXNotificationsRepository();
  int _loadId = 0;
  bool _readingAll = false;

  @override
  void initState() {
    super.initState();
    if (widget.tag != MSXNotificationTag.copyTrading) {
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
          : ListView.builder(
              padding: const EdgeInsets.only(top: 8),
              itemCount: _getNotificationTypes().length,
              itemBuilder: (context, index) {
                final type = _getNotificationTypes()[index];
                final group = _list?.where((item) => item.type == type);
                final item = group == null || group.isEmpty ? null : group.first;
                return MSXNotificationTypeItemWidget(
                  type: type,
                  unreadCount: item?.unreadNum ?? 0,
                  content: item?.content ?? '',
                  createTime: item?.createTime ?? 0,
                  onTap: () {
                    _navigateToNotificationsPage(type);
                  },
                );
              },
            ),
    );
  }

  List<MSXNotificationType> _getNotificationTypes() {
    return [
      MSXNotificationType.system,
      MSXNotificationType.latestOnline,
      MSXNotificationType.popularActivity,
      MSXNotificationType.important
    ];
  }

  Future<void> _navigateToNotificationsPage(MSXNotificationType type) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MSXNotificationsPage(
          type: type,
          onRead: _getData,
          repository: _repository,
        ),
      ),
    );
    if (mounted) await _getData();
  }

  Future<void> _getData() async {
    final id = ++_loadId;
    try {
      final groups = await _repository.getUserLetterGroup();
      if (!mounted || id != _loadId || groups == null) return;
      setState(() => _list = groups);
    } catch (error) {
      logger.e('Notification groups failed: ${error.runtimeType}');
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
      XCMToast.success(context.l10n().notification_read);
      await _getData();
    } catch (error) {
      logger.e('Mark all notifications read failed: ${error.runtimeType}');
    } finally {
      _readingAll = false;
    }
  }
}
