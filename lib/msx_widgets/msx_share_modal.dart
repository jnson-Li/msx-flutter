import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Share 海报类型，对应设计稿 Type
enum MSXShareModalType {
  /// 3:4 图片占位，页脚叠在底部
  image,

  /// 黑底 + wordmark + 虚线插槽
  slot,
}

/// Footer 登录态，对应设计稿 Share/footer Type
enum MSXShareLoginState {
  /// 邀请码标题 + 奖励描述
  loggedIn,

  /// 仅一行奖励文案
  loggedOut,
}

/// 由 Type / 登录态 / Multiline 推导出的显隐和字号，供渲染与单测共用
class MSXShareModalVisual {
  const MSXShareModalVisual({
    required this.showLogo,
    required this.showSlot,
    required this.showReferralTitle,
    required this.showRewardSubtitle,
    required this.titleSize,
    required this.subtitleSize,
    required this.maxLines,
  });

  final bool showLogo;
  final bool showSlot;
  final bool showReferralTitle;
  final bool showRewardSubtitle;
  final double titleSize;
  final double subtitleSize;
  final int maxLines;

  static MSXShareModalVisual resolve({
    required MSXShareModalType type,
    required MSXShareLoginState loginState,
    required bool multiline,
  }) {
    final loggedIn = loginState == MSXShareLoginState.loggedIn;
    // Multiline 只压缩字号并限制行数，不改变登录态文案结构
    final double titleSize;
    if (!loggedIn && multiline) {
      titleSize = MSXUIConstants.textSize12;
    } else {
      titleSize = MSXUIConstants.textSize14;
    }
    return MSXShareModalVisual(
      showLogo: type == MSXShareModalType.slot,
      showSlot: type == MSXShareModalType.slot,
      showReferralTitle: loggedIn,
      showRewardSubtitle: loggedIn,
      titleSize: titleSize,
      subtitleSize: loggedIn && multiline
          ? MSXUIConstants.textSize10
          : MSXUIConstants.textSize12,
      maxLines: multiline ? 2 : 1,
    );
  }
}

/// 设计系统 Share 分享弹窗海报，还原 Figma MSX Share
///
/// 默认 Type=3:4、Logged In、Multiline=False。卡片固定 358×478，
/// 页脚白底叠在底部；弹出由 [showMSXShareModal] 负责。
class MSXShareModal extends StatelessWidget {
  const MSXShareModal({
    super.key,
    this.type = MSXShareModalType.image,
    this.loginState = MSXShareLoginState.loggedIn,
    this.multiline = false,
    this.referralCode = defaultReferralCode,
    this.referralTitle,
    this.rewardPrefix = defaultRewardPrefix,
    this.rewardHighlight = defaultRewardHighlight,
    this.rewardSuffix = defaultRewardSuffix,
    this.image,
    this.child,
    this.qrData = defaultQrData,
  });

  /// 3:4 图片或分享插槽，对应 Type
  final MSXShareModalType type;

  /// 已登录 / 未登录页脚，对应 Share/footer Type
  final MSXShareLoginState loginState;

  /// 长文案压缩字号并截断，对应 Multiline
  final bool multiline;

  /// 邀请码，拼进默认标题
  final String referralCode;

  /// 已登录标题，空时使用 Referral Code: [referralCode]
  final String? referralTitle;

  /// 奖励文案前缀
  final String rewardPrefix;

  /// 品牌绿高亮金额
  final String rewardHighlight;

  /// 奖励文案后缀
  final String rewardSuffix;

  /// 3:4 业务图；空时画占位
  final ImageProvider? image;

  /// 分享插槽内容；空时画品牌绿虚线框
  final Widget? child;

  /// 页脚二维码内容，由业务传入邀请或落地页地址
  final String qrData;

  static const cardKey = Key('msx_share_modal_card');
  static const imageKey = Key('msx_share_modal_image');
  static const logoKey = Key('msx_share_modal_logo');
  static const slotKey = Key('msx_share_modal_slot');
  static const footerKey = Key('msx_share_modal_footer');
  static const titleKey = Key('msx_share_modal_title');
  static const subtitleKey = Key('msx_share_modal_subtitle');
  static const qrKey = Key('msx_share_modal_qr');

  static const defaultWidth = 358.0;
  static const defaultHeight = 478.0;
  static const footerOverlap = MSXUIConstants.px_66;
  static const qrSize = MSXUIConstants.px_50;
  static const logoWidth = MSXUIConstants.px_64;
  static const logoHeight = MSXUIConstants.px_24;
  static const slotWidth = 326.0;
  static const slotHeight = 316.0;
  static const slotTop = 60.0;

  static const wordmarkAsset = 'assets/images/logo/black_wordmark.svg';

  static const defaultReferralCode = 'AVZNUFOL';
  static const defaultReferralPrefix = 'Referral Code: ';
  static const defaultRewardPrefix = 'Sign up and win up to ';
  static const defaultRewardHighlight = '\$10,000+';
  static const defaultRewardSuffix = ' reward!';
  static const defaultQrData = 'https://www.msx.tech';

  String get _referralTitle =>
      referralTitle ?? '$defaultReferralPrefix$referralCode';

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXShareModalVisual.resolve(
      type: type,
      loginState: loginState,
      multiline: multiline,
    );
    // 海报卡：358×478、圆角 8，页脚 66 叠在底部，内容按 Type 铺满
    return SizedBox(
      key: cardKey,
      width: defaultWidth,
      height: defaultHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
        child: Stack(
          children: [
            Positioned.fill(child: _body(colors, visual)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MSXShareFooter(
                loginState: loginState,
                multiline: multiline,
                title: _referralTitle,
                rewardPrefix: rewardPrefix,
                rewardHighlight: rewardHighlight,
                rewardSuffix: rewardSuffix,
                qrData: qrData,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(MSXColors colors, MSXShareModalVisual visual) {
    if (type == MSXShareModalType.image) {
      return KeyedSubtree(
        key: imageKey,
        child: image == null
            ? const _ShareImagePlaceholder()
            : Image(
                image: image!,
                fit: BoxFit.cover,
                width: defaultWidth,
                height: defaultHeight,
              ),
      );
    }
    // 分享占位：纯黑底、左上 64×24 反色 wordmark、16/60 处虚线插槽
    return ColoredBox(
      color: colors.bgStaticTertiaryBlack,
      child: Stack(
        children: [
          if (visual.showLogo)
            Positioned(
              left: MSXUIConstants.spacing16,
              top: MSXUIConstants.px_20,
              child: SizedBox(
                key: logoKey,
                width: logoWidth,
                height: logoHeight,
                child: SvgPicture.asset(
                  wordmarkAsset,
                  width: logoWidth,
                  height: logoHeight,
                  fit: BoxFit.contain,
                  colorFilter: ColorFilter.mode(
                    colors.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ),
          if (visual.showSlot)
            Positioned(
              left: MSXUIConstants.spacing16,
              top: slotTop,
              child: SizedBox(
                key: slotKey,
                width: slotWidth,
                height: slotHeight,
                child: child ??
                    CustomPaint(
                      painter: _DashedRectPainter(color: colors.primary),
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Share 页脚：白底、下圆角 8，左侧文案 + 右侧 50 二维码
class MSXShareFooter extends StatelessWidget {
  const MSXShareFooter({
    super.key,
    this.loginState = MSXShareLoginState.loggedIn,
    this.multiline = false,
    this.title,
    this.rewardPrefix = MSXShareModal.defaultRewardPrefix,
    this.rewardHighlight = MSXShareModal.defaultRewardHighlight,
    this.rewardSuffix = MSXShareModal.defaultRewardSuffix,
    this.qrData = MSXShareModal.defaultQrData,
  });

  final MSXShareLoginState loginState;
  final bool multiline;
  final String? title;
  final String rewardPrefix;
  final String rewardHighlight;
  final String rewardSuffix;
  final String qrData;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final visual = MSXShareModalVisual.resolve(
      type: MSXShareModalType.image,
      loginState: loginState,
      multiline: multiline,
    );
    final titleText = title ??
        '${MSXShareModal.defaultReferralPrefix}${MSXShareModal.defaultReferralCode}';
    // 页脚始终白底 + 静态黑字，避免暗色主题把海报反色
    return Container(
      key: MSXShareModal.footerKey,
      width: MSXShareModal.defaultWidth,
      padding: const EdgeInsets.fromLTRB(
        MSXUIConstants.spacing16,
        MSXUIConstants.px_8,
        MSXUIConstants.px_12,
        MSXUIConstants.px_8,
      ),
      decoration: BoxDecoration(
        color: colors.white,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(MSXUIConstants.radius8),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _copyBlock(colors, visual, titleText),
          ),
          const SizedBox(width: MSXUIConstants.spacing8),
          SizedBox(
            key: MSXShareModal.qrKey,
            width: MSXShareModal.qrSize,
            height: MSXShareModal.qrSize,
            child: QrImageView(
              data: qrData,
              size: MSXShareModal.qrSize,
              padding: EdgeInsets.zero,
              backgroundColor: colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 已登录：14 邀请码 + 12/10 奖励；未登录：单行奖励，金额用品牌绿
  Widget _copyBlock(
    MSXColors colors,
    MSXShareModalVisual visual,
    String titleText,
  ) {
    final titleStyle = MSXJCBaseColor.black.s14W600.copyWith(
      fontSize: visual.titleSize,
      height: 1.3,
    );
    final rewardBase = visual.showRewardSubtitle
        ? colors.textSecond.s12W400.copyWith(
            fontSize: visual.subtitleSize,
            height: 1.3,
          )
        : titleStyle;
    final highlightStyle = rewardBase.copyWith(color: colors.main);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (visual.showReferralTitle)
          Text(
            titleText,
            key: MSXShareModal.titleKey,
            maxLines: visual.maxLines,
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          )
        else
          Text.rich(
            TextSpan(
              children: _rewardSpans(rewardBase, highlightStyle),
            ),
            key: MSXShareModal.titleKey,
            maxLines: visual.maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        if (visual.showRewardSubtitle) ...[
          const SizedBox(height: MSXUIConstants.px_2),
          Text.rich(
            TextSpan(
              children: _rewardSpans(rewardBase, highlightStyle),
            ),
            key: MSXShareModal.subtitleKey,
            maxLines: visual.maxLines,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  List<InlineSpan> _rewardSpans(TextStyle base, TextStyle highlight) {
    return [
      TextSpan(text: rewardPrefix, style: base),
      TextSpan(text: rewardHighlight, style: highlight),
      TextSpan(text: rewardSuffix, style: base),
    ];
  }
}

/// 居中弹出 Share 海报，点蒙层关闭
Future<void> showMSXShareModal(
  BuildContext context, {
  MSXShareModalType type = MSXShareModalType.image,
  MSXShareLoginState loginState = MSXShareLoginState.loggedIn,
  bool multiline = false,
  String referralCode = MSXShareModal.defaultReferralCode,
  String? referralTitle,
  String rewardPrefix = MSXShareModal.defaultRewardPrefix,
  String rewardHighlight = MSXShareModal.defaultRewardHighlight,
  String rewardSuffix = MSXShareModal.defaultRewardSuffix,
  ImageProvider? image,
  Widget? child,
  String qrData = MSXShareModal.defaultQrData,
  bool barrierDismissible = true,
  VoidCallback? onClose,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: context.cvColors().bgMask,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, __) {
      return SafeArea(
        child: Center(
          child: Material(
            type: MaterialType.transparency,
            child: MSXShareModal(
              type: type,
              loginState: loginState,
              multiline: multiline,
              referralCode: referralCode,
              referralTitle: referralTitle,
              rewardPrefix: rewardPrefix,
              rewardHighlight: rewardHighlight,
              rewardSuffix: rewardSuffix,
              image: image,
              child: child,
              qrData: qrData,
            ),
          ),
        ),
      );
    },
  ).whenComplete(() {
    onClose?.call();
  });
}

/// 3:4 占位：深色底 + 交叉参考线，提示业务替换图片
class _ShareImagePlaceholder extends StatelessWidget {
  const _ShareImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    return const CustomPaint(
      painter: _AspectPlaceholderPainter(),
      child: Center(
        child: Text(
          '3:4',
          style: TextStyle(
            color: Color(0xFFFFFFFF),
            fontSize: 56,
            fontWeight: FontWeight.w400,
            fontFamily: 'Switzer',
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _AspectPlaceholderPainter extends CustomPainter {
  const _AspectPlaceholderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = const Color(0xFF1A1D24);
    canvas.drawRect(Offset.zero & size, fill);
    final line = Paint()
      ..color = const Color(0xFF3A4150)
      ..strokeWidth = 1;
    canvas.drawLine(Offset.zero, Offset(size.width, size.height), line);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), line);
    canvas.drawLine(
      Offset(size.width / 2, 0),
      Offset(size.width / 2, size.height),
      line,
    );
    canvas.drawLine(
      Offset(0, size.height / 2),
      Offset(size.width, size.height / 2),
      line,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const dash = 4.0;
    const gap = 4.0;
    final rect = Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1);
    _drawDashedLine(canvas, paint, rect.topLeft, rect.topRight, dash, gap);
    _drawDashedLine(canvas, paint, rect.topRight, rect.bottomRight, dash, gap);
    _drawDashedLine(
        canvas, paint, rect.bottomRight, rect.bottomLeft, dash, gap);
    _drawDashedLine(canvas, paint, rect.bottomLeft, rect.topLeft, dash, gap);
  }

  void _drawDashedLine(
    Canvas canvas,
    Paint paint,
    Offset start,
    Offset end,
    double dash,
    double gap,
  ) {
    final delta = end - start;
    final length = delta.distance;
    if (length == 0) {
      return;
    }
    final direction = delta / length;
    var drawn = 0.0;
    while (drawn < length) {
      final next = (drawn + dash).clamp(0.0, length);
      canvas.drawLine(
          start + direction * drawn, start + direction * next, paint);
      drawn += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
