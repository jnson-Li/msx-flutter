import 'package:flutter/material.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_share_util.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:msx/msx_widgets/msx_share_text.dart';

/// 生成麦点文章详情 H5 分享链接：如 https://host/zh-CN/news-details/{id}，有邀请码时附带 ref
String buildNewsPointArticleWebUrl(int articleId, {String? inviteCode}) {
  final base = MSXAppInfoManager().getBaseH5('news-details/$articleId');
  if (inviteCode != null && inviteCode.isNotEmpty) {
    final delimiter = base.contains('?') ? '&' : '?';
    return '$base${delimiter}ref=$inviteCode';
  }
  return base;
}

/// 弹出麦点文章详情分享底部弹窗
Future<void> showMSXNewsPointShareBottomSheet(
  BuildContext context, {
  required int articleId,
  String? articleTitle,
  String? inviteCode,
  String? customUrl,
  String? customSlogan,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return MSXNewsPointShareBottomSheet(
        articleId: articleId,
        articleTitle: articleTitle,
        inviteCode: inviteCode,
        customUrl: customUrl,
        customSlogan: customSlogan,
      );
    },
  );
}

/// 麦点文章详情分享底部弹窗：包含标题「分享」、关闭按钮「✕」及 4 个标准分享动作（Telegram、X、复制、更多）
class MSXNewsPointShareBottomSheet extends StatefulWidget {
  final int articleId;
  final String? articleTitle;
  final String? inviteCode;
  final String? customUrl;
  final String? customSlogan;

  const MSXNewsPointShareBottomSheet({
    super.key,
    required this.articleId,
    this.articleTitle,
    this.inviteCode,
    this.customUrl,
    this.customSlogan,
  });

  @override
  State<MSXNewsPointShareBottomSheet> createState() =>
      _MSXNewsPointShareBottomSheetState();
}

class _MSXNewsPointShareBottomSheetState
    extends State<MSXNewsPointShareBottomSheet> {
  String? _inviteCode;

  @override
  void initState() {
    super.initState();
    _inviteCode = widget.inviteCode;
    if (_inviteCode == null && MSXUserInfoManager().isLogin()) {
      MSXInvitationRepository().getProfileInfo().then((value) {
        final code = value?.inviteCode;
        if (mounted && code != null && code.isNotEmpty) {
          setState(() {
            _inviteCode = code;
          });
        }
      }).catchError((_) {});
    }
  }

  String _resolveUrl() {
    if (widget.customUrl != null && widget.customUrl!.trim().isNotEmpty) {
      return widget.customUrl!.trim();
    }
    return buildNewsPointArticleWebUrl(widget.articleId,
        inviteCode: _inviteCode);
  }

  String _resolveShareText(BuildContext context) {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    return buildNewsPointShareText(
      url: _resolveUrl(),
      slogan: widget.customSlogan,
      isZh: isZh,
    );
  }

  void _onTelegram(BuildContext context) {
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    final slogan =
        (widget.customSlogan != null && widget.customSlogan!.trim().isNotEmpty)
            ? widget.customSlogan!.trim()
            : buildNewsPointShareSlogan(isZh: isZh);
    MSXHostAppRepository().shareToTelegram(
      text: slogan,
      url: _resolveUrl(),
    );
  }

  void _onX(BuildContext context) {
    MSXHostAppRepository().shareToX(text: _resolveShareText(context));
  }

  void _onCopy(BuildContext context) {
    MSXHostAppRepository().copyShareText(context, _resolveShareText(context));
  }

  void _onMore(BuildContext context) {
    final navigator = Navigator.of(context);
    final text = _resolveShareText(context);
    navigator.pop();
    final rootContext = Global.navigatorKey.currentContext;
    if (rootContext != null) {
      MSXShareHelper.shareText(text, context: rootContext);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();

    return Container(
      decoration: BoxDecoration(
        color: colors.layerModel,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 顶部标题栏：左侧「分享」，右侧关闭按钮「✕」
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.l10n().share,
                    style: colors.textFirst.s18W700,
                  ),
                  IconButton(
                    key: const Key('msx_news_point_share_close_btn'),
                    splashRadius: 20,
                    icon: Icon(
                      Icons.close,
                      color: colors.textSecond,
                      size: 20,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            // 四个分享动作项：Telegram / X / 复制 / 更多
            MSXShareBottomActionWidget(
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              actions: [
                MSXShareActionItem.telegram(
                  onTap: () => _onTelegram(context),
                ),
                MSXShareActionItem.x(
                  onTap: () => _onX(context),
                ),
                MSXShareActionItem.copy(
                  onTap: () => _onCopy(context),
                ),
                MSXShareActionItem.more(
                  onTap: () => _onMore(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
