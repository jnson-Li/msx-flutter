import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

import 'msx_web_game_models.dart';
import 'msx_web_game_oauth_controller.dart';
import 'msx_web_game_theme.dart';

/// OAuth 授权与隐私协议弹窗，对应 RN `OAuthModal.tsx`。
///
/// 作为全屏遮罩叠在页面最上层（含标题栏），[MSXWebGameOAuthController.modal] 变为可见时显示。
/// 配色按页面最终主题 [theme] 取值。
class MSXWebGameOAuthOverlay extends StatelessWidget {
  const MSXWebGameOAuthOverlay({
    super.key,
    required this.controller,
    required this.theme,
  });

  final MSXWebGameOAuthController controller;

  /// 返回当前页面主题（dark / light）。
  final String Function() theme;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final state = controller.modal.value;
      if (!state.visible) return const SizedBox.shrink();
      final colors = MSXOAuthModalColors.of(theme());
      final isPrivacy = state.mode == MSXOAuthModalMode.privacy;
      // 授权弹窗：全屏半透明遮罩 + 居中卡片，隐私协议模式的卡片更宽并固定高度。
      return Positioned.fill(
        child: Material(
          color: colors.overlay,
          // 小屏、大字号或权限列表很长时，卡片超出屏幕高度会整体滚动，
          // 保证取消/确认按钮始终可以滑到并点击。
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isPrivacy ? 40 : 0,
                  vertical: 16,
                ),
                child: isPrivacy
                    ? _PrivacyCard(
                        state: state, colors: colors, controller: controller)
                    : _OAuthCard(
                        state: state, colors: colors, controller: controller),
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// 授权确认卡片：应用图标、名称、权限列表、提示和操作按钮。
class _OAuthCard extends StatelessWidget {
  const _OAuthCard({
    required this.state,
    required this.colors,
    required this.controller,
  });

  final MSXOAuthModalState state;
  final MSXOAuthModalColors colors;
  final MSXWebGameOAuthController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final info = state.appInfo;
    final permissions = info?.permissions ?? const <String>[];
    final width = MediaQuery.sizeOf(context).width * 0.85;

    return Container(
      width: width,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colors.oauthCard,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Color(0x26000000), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 头部：应用图标（缺失时用首字母占位）和应用名称。
          Center(
            child: Column(
              children: [
                _AppIcon(info: info, colors: colors),
                const SizedBox(height: 10),
                Text(
                  info?.name ?? info?.appId ?? '...',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: colors.oauthTitle,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.web_game_oauth_subtitle,
            style: TextStyle(fontSize: 14, color: colors.oauthSubtitle),
          ),
          const SizedBox(height: 10),
          // 权限列表：接口未给出时展示默认权限说明。
          for (final permission in permissions.isEmpty
              ? [l10n.web_game_oauth_perm_default]
              : permissions)
            _BulletRow(text: permission, colors: colors),
          if (info?.description != null && info!.description!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              info.description!,
              style: TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  color: colors.oauthDescription),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            l10n.web_game_oauth_tip,
            style: TextStyle(
                fontSize: 12, height: 17 / 12, color: colors.oauthTip),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _DialogButton(
                  label: l10n.cancel,
                  background: colors.oauthCancelBg,
                  foreground: colors.oauthCancelText,
                  height: 46,
                  radius: 10,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  onTap: state.loading ? null : controller.onCancel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DialogButton(
                  label: l10n.web_game_oauth_confirm,
                  background: colors.oauthConfirmBg,
                  foreground: colors.oauthConfirmText,
                  loaderColor: colors.loader,
                  loading: state.loading,
                  height: 46,
                  radius: 10,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  onTap: state.loading ? null : controller.onConfirm,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 隐私协议卡片：标题、可滚动的协议正文和取消/同意按钮。
class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard({
    required this.state,
    required this.colors,
    required this.controller,
  });

  final MSXOAuthModalState state;
  final MSXOAuthModalColors colors;
  final MSXWebGameOAuthController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final agreement = state.appInfo?.extraInfo?['privacyAgreement'];
    final agreementMap = agreement is Map ? agreement : null;
    final content = agreementMap != null &&
            agreementMap['enabled'] == true &&
            agreementMap['content'] is String
        ? agreementMap['content'] as String
        : '';
    final rawTitle = agreementMap?['title'];
    final title = rawTitle is String && rawTitle.trim().isNotEmpty
        ? rawTitle.trim()
        : l10n.web_game_privacy_title;

    return Container(
      width: double.infinity,
      height: 332,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      decoration: BoxDecoration(
        color: colors.privacyCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: colors.privacyTitle,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Scrollbar(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 4),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    content,
                    style:
                        TextStyle(fontSize: 14, color: colors.privacyContent),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _DialogButton(
                  label: l10n.cancel,
                  background: colors.privacyCancelBg,
                  foreground: colors.privacyCancelText,
                  height: 39,
                  radius: 8,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  onTap: state.loading ? null : controller.onCancel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DialogButton(
                  label: l10n.web_game_privacy_confirm,
                  background: colors.privacyConfirmBg,
                  foreground: colors.privacyConfirmText,
                  loaderColor: colors.loader,
                  loading: state.loading,
                  height: 39,
                  radius: 8,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  onTap: state.loading ? null : controller.onConfirm,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 应用图标：有图标地址时展示网络图片，否则展示应用名首字母。
class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.info, required this.colors});

  final MSXWebGameAppInfo? info;
  final MSXOAuthModalColors colors;

  @override
  Widget build(BuildContext context) {
    final iconUrl = info?.iconUrl;
    final name = info?.name;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 64,
        height: 64,
        child: iconUrl != null && iconUrl.isNotEmpty
            ? Image.network(iconUrl, fit: BoxFit.cover)
            : ColoredBox(
                color: colors.iconPlaceholderBg,
                child: Center(
                  child: Text(
                    name != null && name.isNotEmpty
                        ? name.substring(0, 1)
                        : '?',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.text, required this.colors});

  final String text;
  final MSXOAuthModalColors colors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•',
              style: TextStyle(
                  fontSize: 14, height: 20 / 14, color: colors.oauthBullet)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                  fontSize: 14, height: 20 / 14, color: colors.oauthPermText),
            ),
          ),
        ],
      ),
    );
  }
}

/// 弹窗按钮：加载中显示菊花并半透明，[onTap] 为 null 时不可点。
class _DialogButton extends StatelessWidget {
  const _DialogButton({
    required this.label,
    required this.background,
    required this.foreground,
    required this.height,
    required this.radius,
    required this.fontSize,
    required this.fontWeight,
    required this.onTap,
    this.loaderColor,
    this.loading = false,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? loaderColor;
  final bool loading;
  final double height;
  final double radius;
  final double fontSize;
  final FontWeight fontWeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: loading ? 0.6 : 1,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: loaderColor,
                      ),
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: fontWeight,
                        color: foreground,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
