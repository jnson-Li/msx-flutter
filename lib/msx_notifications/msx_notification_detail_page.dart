import 'package:flutter_html/flutter_html.dart';
import 'package:msx/msx_apis/msx_notifications/msx_notifications_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_notifications/msx_model/msx_notifications_model.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 站内信详情页，支持从服务端拉取详情并渲染 HTML 正文。
class MSXNotificationDetailPage extends StatefulWidget {
  const MSXNotificationDetailPage({
    super.key,
    required this.letterId,
    this.initialLetter,
    this.pageTitle,
    this.repository,
    this.onJumpUri,
  });

  final String letterId;
  final MSXUserLetterModel? initialLetter;
  final String? pageTitle;
  final MSXNotificationsRepository? repository;
  final void Function(BuildContext context, String uri)? onJumpUri;

  @override
  State<MSXNotificationDetailPage> createState() =>
      _MSXNotificationDetailPageState();
}

class _MSXNotificationDetailPageState extends State<MSXNotificationDetailPage> {
  late final _repository = widget.repository ?? MSXNotificationsRepository();
  MSXUserLetterModel? _detail;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _detail = widget.initialLetter;
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    if (widget.letterId.isEmpty) return;
    setState(() => _loading = _detail == null);
    try {
      final result = await _repository.getUserLetterDetail(id: widget.letterId);
      if (!mounted || result == null) return;
      setState(() => _detail = result);
    } catch (error) {
      logger.e('Notification detail failed: ${error.runtimeType}');
    } finally {
      if (mounted && _loading) setState(() => _loading = false);
    }
  }

  String _formatHtml(String raw) {
    if (raw.isEmpty) return '';
    final hasTag = RegExp(r'<[a-zA-Z][^>]*>').hasMatch(raw);
    return hasTag ? raw : raw.replaceAll('\n', '<br/>');
  }

  void _reportClickAndJump(String url) {
    final groupCode = _detail?.groupCode;
    if (groupCode != null && groupCode.isNotEmpty) {
      _repository
          .reportUserLetterClick(groupCode: groupCode)
          .onError((error, stackTrace) {
        logger.w('Report notification detail click failed: ${error.runtimeType}');
        return null;
      });
    }
    if (widget.onJumpUri != null) {
      widget.onJumpUri!(context, url);
    } else {
      pushTo(context, uri: url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final colors = context.cvColors();
    final content = _formatHtml(detail?.content ?? '');
    final appClickUrl = detail?.appClickUrl ?? '';
    return Scaffold(
      appBar: MSXJCAppBar(title: widget.pageTitle ?? ''),
      body: SafeArea(
        child: _loading && detail == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if ((detail?.title ?? '').isNotEmpty)
                      Text(
                        detail!.title!,
                        style: colors.textFirst.s18W600,
                      ),
                    if ((detail?.subtitle ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        detail!.subtitle!,
                        style: colors.textSecond.s14W400,
                      ),
                    ],
                    if ((detail?.createTime ?? 0) > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        formatTime(detail!.createTime!),
                        style: colors.textThird.s12W400,
                      ),
                    ],
                    if ((detail?.hotActivityImageUrl ?? '').isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: MSXJCNetWorkImage(
                          detail!.hotActivityImageUrl!,
                          fit: BoxFit.fitWidth,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    MSXCommonDividerLine(color: colors.borderSubtle),
                    const SizedBox(height: 16),
                    if (content.isNotEmpty)
                      Html(
                        data: content,
                        style: {
                          'body': Style(
                            color: colors.textSecond,
                            fontSize: FontSize(14),
                            lineHeight: const LineHeight(1.6),
                            margin: Margins.zero,
                            padding: HtmlPaddings.zero,
                          ),
                          'p': Style(
                            margin: Margins.only(bottom: 8),
                            padding: HtmlPaddings.zero,
                          ),
                          'a': Style(
                            color: colors.main,
                            textDecoration: TextDecoration.none,
                          ),
                        },
                        onLinkTap: (url, attributes, element) {
                          if (url == null || url.isEmpty) return;
                          _reportClickAndJump(url);
                        },
                      ),
                    if (appClickUrl.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _reportClickAndJump(appClickUrl),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            context.l10n().see_more,
                            style: colors.main.s14W500,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
