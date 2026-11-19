import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_copy.dart';
import 'package:msx/msx_untils/msx_image_download_util.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_modal.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// 把 [boundaryKey] 对应的区域截图并保存到相册；保存结果由保存工具提示。
Future<bool> saveConsoleBoundaryImage(
  BuildContext context,
  GlobalKey boundaryKey,
) async {
  try {
    final boundary = boundaryKey.currentContext?.findRenderObject()
        as RenderRepaintBoundary?;
    if (boundary == null) {
      return false;
    }
    final image = await boundary.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null || !context.mounted) {
      return false;
    }
    return MSXImageSaverService.saveBase64ImageResult(
      context: context,
      base64String: base64Encode(bytes.buffer.asUint8List()),
      customFileName: 'msx_invite_${DateTime.now().millisecondsSinceEpoch}',
    );
  } catch (error) {
    logger
        .e('partner console save image failed: errorType=${error.runtimeType}');
    if (context.mounted) {
      XCMToast.error(context.l10n().partner_console_save_failed);
    }
    return false;
  }
}

/// 邀请二维码，白底保证深色模式下也能被扫描。
class MSXConsoleInviteQrCode extends StatelessWidget {
  const MSXConsoleInviteQrCode(
      {super.key, required this.link, this.size = 144});

  final String link;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(MSXUIConstants.spacing6),
      child: QrImageView(
        data: link,
        size: size - MSXUIConstants.spacing12,
        padding: EdgeInsets.zero,
        backgroundColor: Colors.white,
      ),
    );
  }
}

/// 弹出「邀请好友」海报浮层：海报卡片 + 复制链接 / 下载海报。
Future<void> showMSXDashboardInviteShare(
  BuildContext context, {
  required String code,
  required String link,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => MSXDashboardInviteSharePanel(
      code: code,
      link: link,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

/// 邀请海报浮层内容。海报区域包在 RepaintBoundary 中，下载时截图保存。
class MSXDashboardInviteSharePanel extends StatefulWidget {
  const MSXDashboardInviteSharePanel({
    super.key,
    required this.code,
    required this.link,
    required this.onClose,
  });

  final String code;
  final String link;
  final VoidCallback onClose;

  static const copyKey = Key('partner_console_invite_share_copy');
  static const saveKey = Key('partner_console_invite_share_save');

  @override
  State<MSXDashboardInviteSharePanel> createState() =>
      _MSXDashboardInviteSharePanelState();
}

class _MSXDashboardInviteSharePanelState
    extends State<MSXDashboardInviteSharePanel> {
  final GlobalKey _posterKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final host = Uri.tryParse(widget.link)?.host ?? '';
    return MSXModal(
      title: l10n.partner_console_invite_title,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      onClose: widget.onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 海报：品牌标识、标题、二维码、邀请码和域名，居中排列
          RepaintBoundary(
            key: _posterKey,
            child: Container(
              margin: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.spacing32,
              ),
              padding: const EdgeInsets.symmetric(
                vertical: MSXUIConstants.spacing20,
                horizontal: MSXUIConstants.spacing16,
              ),
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.bgSecond,
                borderRadius: BorderRadius.circular(MSXUIConstants.radius12),
              ),
              child: Column(
                children: [
                  // 品牌标识：新版 Logo + MSX 字样，随主题切换深色版本
                  SvgPicture.asset(
                    context.asset(ImagesLogoAsset.assetSvgMsxUserAppLogoName),
                    height: MSXUIConstants.px_24,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: MSXUIConstants.spacing16),
                  Text(
                    l10n.partner_console_poster_title,
                    textAlign: TextAlign.center,
                    style: colors.textFirst.s20W600.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: MSXUIConstants.spacing16),
                  Text(
                    l10n.partner_console_poster_subtitle,
                    textAlign: TextAlign.center,
                    style: colors.textThird.s14W400.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: MSXUIConstants.spacing16),
                  MSXConsoleInviteQrCode(link: widget.link),
                  const SizedBox(height: MSXUIConstants.spacing16),
                  Text(
                    l10n.partner_console_invite_code_value(widget.code),
                    style: colors.textFirst.s16W500.copyWith(height: 1.3),
                  ),
                  const SizedBox(height: MSXUIConstants.spacing16),
                  Text(
                    l10n.partner_console_poster_scan_hint,
                    style: colors.textFirst.s14W400.copyWith(height: 1.3),
                  ),
                  if (host.isNotEmpty) ...[
                    const SizedBox(height: MSXUIConstants.spacing16),
                    Text(
                      host,
                      style: colors.textThird.s12W400.copyWith(height: 1.3),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _ShareFooter(
            secondaryKey: MSXDashboardInviteSharePanel.copyKey,
            secondaryLabel: l10n.partner_console_copy_link,
            onSecondary: () => copyConsoleText(context, widget.link),
            primaryKey: MSXDashboardInviteSharePanel.saveKey,
            primaryLabel: l10n.partner_console_download_poster,
            onPrimary: () => saveConsoleBoundaryImage(context, _posterKey),
          ),
        ],
      ),
    );
  }
}

/// 弹出「邀请二维码」浮层：二维码 + 邀请码，底部关闭 / 保存二维码。
Future<void> showMSXDashboardInviteQr(
  BuildContext context, {
  required String code,
  required String link,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => MSXDashboardInviteQrPanel(
      code: code,
      link: link,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

class MSXDashboardInviteQrPanel extends StatefulWidget {
  const MSXDashboardInviteQrPanel({
    super.key,
    required this.code,
    required this.link,
    required this.onClose,
  });

  final String code;
  final String link;
  final VoidCallback onClose;

  static const closeKey = Key('partner_console_invite_qr_close');
  static const saveKey = Key('partner_console_invite_qr_save');

  @override
  State<MSXDashboardInviteQrPanel> createState() =>
      _MSXDashboardInviteQrPanelState();
}

class _MSXDashboardInviteQrPanelState extends State<MSXDashboardInviteQrPanel> {
  final GlobalKey _qrKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return MSXModal(
      title: l10n.partner_console_invite_qr_title,
      showFooter: false,
      showClose: false,
      showDragHandle: true,
      onClose: widget.onClose,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            key: _qrKey,
            child: Container(
              color: colors.layerModel,
              padding: const EdgeInsets.all(MSXUIConstants.spacing8),
              child: Column(
                children: [
                  MSXConsoleInviteQrCode(link: widget.link, size: 180),
                  const SizedBox(height: MSXUIConstants.spacing16),
                  Text(
                    l10n.partner_console_invite_code_value(widget.code),
                    style: colors.textFirst.s16W500.copyWith(height: 1.3),
                  ),
                ],
              ),
            ),
          ),
          _ShareFooter(
            secondaryKey: MSXDashboardInviteQrPanel.closeKey,
            secondaryLabel: l10n.partner_console_close,
            onSecondary: widget.onClose,
            primaryKey: MSXDashboardInviteQrPanel.saveKey,
            primaryLabel: l10n.partner_console_save_qr,
            onPrimary: () => saveConsoleBoundaryImage(context, _qrKey),
          ),
        ],
      ),
    );
  }
}

class _ShareFooter extends StatelessWidget {
  const _ShareFooter({
    required this.secondaryKey,
    required this.secondaryLabel,
    required this.onSecondary,
    required this.primaryKey,
    required this.primaryLabel,
    required this.onPrimary,
  });

  final Key secondaryKey;
  final String secondaryLabel;
  final VoidCallback onSecondary;
  final Key primaryKey;
  final String primaryLabel;
  final VoidCallback onPrimary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(MSXUIConstants.spacing16),
      child: Row(
        children: [
          Expanded(
            child: KeyedSubtree(
              key: secondaryKey,
              child: MSXGeneralButton(
                label: secondaryLabel,
                style: MSXGeneralButtonStyle.secondary,
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: onSecondary,
              ),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing12),
          Expanded(
            child: KeyedSubtree(
              key: primaryKey,
              child: MSXGeneralButton(
                label: primaryLabel,
                size: MSXGeneralButtonSize.s40,
                expanded: true,
                onTap: onPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
