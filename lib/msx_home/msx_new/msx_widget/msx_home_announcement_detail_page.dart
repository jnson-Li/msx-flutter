import 'package:flutter/material.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_announcement_repository.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_notifications/msx_notification_detail_page.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_untils/msx_help_center.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 公告正文使用公开接口；复用站内消息的原生 HTML、图片和链接渲染。
/// 报名走站内信详情页统一入口，但请求仍落到帮助中心公开报名接口。
class MSXHomeAnnouncementDetailPage extends StatefulWidget {
  const MSXHomeAnnouncementDetailPage({
    super.key,
    required this.notice,
    required this.categorySlug,
    required this.repository,
    this.imageBuilder,
    this.isLoggedIn,
    this.onLogin,
    this.onSignupResult,
    this.onOpenLink,
  });
  final MSXHomeAnnouncement notice;
  final String categorySlug;
  final MSXHomeAnnouncementRepository repository;
  @visibleForTesting
  final Widget Function(BuildContext context, String url)? imageBuilder;
  @visibleForTesting
  final bool Function()? isLoggedIn;
  @visibleForTesting
  final VoidCallback? onLogin;
  @visibleForTesting
  final void Function(bool success, String message)? onSignupResult;
  @visibleForTesting
  final void Function(BuildContext context, String url)? onOpenLink;

  @override
  State<MSXHomeAnnouncementDetailPage> createState() =>
      _MSXHomeAnnouncementDetailPageState();
}

class _MSXHomeAnnouncementDetailPageState
    extends State<MSXHomeAnnouncementDetailPage> {
  MSXHomeAnnouncementDetail? _detail;
  bool _loading = true;
  bool _failed = false;
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final version = ++_version;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final detail = await widget.repository.detail(widget.notice.id);
      if (!mounted || version != _version) return;
      setState(() => _detail = detail);
    } catch (error) {
      if (!mounted || version != _version) return;
      logger.e('Home announcement detail failed: ${error.runtimeType}');
      setState(() => _failed = true);
    } finally {
      if (mounted && version == _version) setState(() => _loading = false);
    }
  }

  void _openLink(BuildContext context, String url) {
    final link = url.trim();
    final app = MSXAppInfoManager();
    final target = Uri.tryParse(link);
    if (target == null) return;
    final base = MSXHelpCenter.announcementUrl({
          'categoryUrlSlug': widget.categorySlug,
          'urlSlug': widget.notice.slug,
          'uniqueId': widget.notice.id,
        }) ??
        '${app.getScheme()}://${app.h5Host}/';
    final uri = Uri.tryParse(base)?.resolveUri(target);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) return;
    final address = uri.toString();
    if (widget.onOpenLink != null) {
      widget.onOpenLink!(context, address);
    } else {
      pushToWebView(url: address);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    if (detail != null && !_loading) {
      final letter = MSXUserLetterModel(
        id: detail.id,
        title: detail.title,
        content: detail.content,
        createTime: detail.publishTime,
      );
      return MSXNotificationDetailPage(
        letterId: detail.id,
        initialLetter: letter,
        pageTitle: context.l10n().home_announcement,
        repository: _LoadedDetailRepository(letter, widget.repository),
        imageBuilder: widget.imageBuilder,
        onJumpUri: _openLink,
        isLoggedIn: widget.isLoggedIn,
        onNeedLogin: widget.onLogin,
        onShowSuccessToast: widget.onSignupResult == null
            ? null
            : (message) => widget.onSignupResult!(true, message),
        onShowErrorToast: widget.onSignupResult == null
            ? null
            : (message) => widget.onSignupResult!(false, message),
      );
    }
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().home_announcement),
      body: Center(
        child: _failed
            ? TextButton(
                onPressed: _load,
                child: Text(context.l10n().news_point_load_failed))
            : const MSXLogoLoadingIndicator(),
      ),
    );
  }
}

/// 已加载的公开详情适配现有详情页；报名仍走帮助中心公开接口。
class _LoadedDetailRepository extends MSXNotificationsRepository {
  _LoadedDetailRepository(this.letter, this._announcements);
  final MSXUserLetterModel letter;
  final MSXHomeAnnouncementRepository _announcements;

  @override
  Future<MSXUserLetterModel?> getUserLetterDetail({required String id}) async =>
      letter;

  @override
  Future<MSXActivitySignupResult> submitActivitySignup({
    required String uniqueId,
    required String lang,
  }) async {
    final data = await _announcements.signup(uniqueId);
    final success = data['success'] != false;
    final message = data['message']?.toString();
    return MSXActivitySignupResult(success: success, message: message);
  }
}
