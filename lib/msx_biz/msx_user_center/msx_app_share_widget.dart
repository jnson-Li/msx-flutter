import 'package:cached_network_image/cached_network_image.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';

void showJcAppShareWidget(
  BuildContext context, {
  String? code,
  bool? isPartner,
  MSXShareConfigItem? shareConfig,
  List<MSXShareConfigItem>? shareConfigList,
}) {
  showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return MSXAppShareWidget(
          otherCode: code,
          isPartner: isPartner,
          shareConfig: shareConfig,
          shareConfigList: shareConfigList,
        );
      });
}

class MSXAppShareWidget extends StatefulWidget {
  const MSXAppShareWidget({
    super.key,
    this.otherCode,
    this.isPartner,
    this.shareConfig,
    this.shareConfigList,
  });
  final String? otherCode;
  final bool? isPartner;
  final MSXShareConfigItem? shareConfig;
  final List<MSXShareConfigItem>? shareConfigList;

  @override
  State<MSXAppShareWidget> createState() => MSXAppShareWidgetState();
}

class MSXAppShareWidgetState extends State<MSXAppShareWidget> {
  final ScreenshotController _screenshotController = ScreenshotController();

  MSXProfileInfo? _profileInfo;
  final _invitationRepository = MSXInvitationRepository();

  //接口获取当前用户返佣信息
  void getProfileInfo() {
    //是否已登录
    if (MSXUserInfoManager().isLogin()) {
      _invitationRepository.getProfileInfo().then((value) {
        setState(() {
          _profileInfo = value;
        });
      }).onError((error, stackTrace) {});
    }
  }

  @override
  void initState() {
    super.initState();
    getProfileInfo();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: context.cvColors().layerModel,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Center(
              child: Container(
                width: 33,
                height: 4,
                decoration: BoxDecoration(
                  color: context.cvColors().borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Container(
            padding:
                const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 20),
            child: Text(
              context.l10n().jc_share,
              style: context.cvColors().textFirst.s18W500,
            ),
          ),
          Container(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: _mainBody(),
          ),
          const SizedBox(height: 16),
          _bottomActionWidget(context),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// 下载
  void _onSave() {
    _screenshotController.capture().then((value) {
      if (value != null) {
        MSXHostAppRepository()
            .hostAppInfoApi
            .downloadImg(uint8ListTob64(value))
            .then((value) {
          // 保存成功且弹层仍在展示时才关闭，避免跨异步使用失效 context
          if (value && mounted) Navigator.of(context).pop();
        });
      }
    }).onError((error, stackTrace) {});
  }

  /// 当前分享使用的邀请码：优先使用外部传入的邀请码
  String? get _inviteCode => widget.otherCode ?? _profileInfo?.inviteCode;

  /// 当前生效的海报配置项：优先使用显式传入的 shareConfig，未传时根据当前语言从列表匹配
  MSXShareConfigItem? get _effectivePartnerShareConfig {
    if (widget.shareConfig != null) {
      return widget.shareConfig;
    }
    if (widget.shareConfigList != null && widget.shareConfigList!.isNotEmpty) {
      return MSXShareConfigItem.matchByLang(widget.shareConfigList);
    }
    return null;
  }

  /// 分享宣传语文案：若海报配置中有文案则优先使用，否则使用默认文案
  String get _shareTextTitle {
    final configContent = _effectivePartnerShareConfig?.content;
    if (configContent != null && configContent.trim().isNotEmpty) {
      return configContent;
    }
    return context.l10n().share_join_msx_title;
  }

  /// X / 复制使用的完整分享文案：宣传语 + 邀请码 + 邀请链接，
  /// 文案结构对齐 RN 侧 InviteShareModal 的 getInviteShareText
  String _buildInviteShareText() {
    final url = MSXInvitationUtils.getInvitationUrl(_inviteCode);
    return '$_shareTextTitle'
        '\n${context.l10n().jc_invitation_code}: ${_inviteCode ?? ''}'
        '\n$url';
  }

  /// Telegram：宣传语（多行合并为单行）+ 应用商店下载链接
  void _onTelegram() {
    MSXHostAppRepository().shareToTelegram(
      text: _shareTextTitle.replaceAll('\n', ' '),
      url: MSXHostAppRepository.appStoreUrl(),
    );
  }

  /// X：优先拉起 X App，未安装时回退 Web 分享页，携带完整邀请文案
  void _onX() {
    MSXHostAppRepository().shareToX(text: _buildInviteShareText());
  }

  /// 复制完整邀请文案到剪贴板并提示
  void _onCopy() {
    MSXHostAppRepository().copyShareText(context, _buildInviteShareText());
  }

  Widget _mainBody() {
    return Screenshot(
      controller: _screenshotController,
      child: Container(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border:
                Border.all(color: context.cvColors().borderDefault, width: 1)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                children: [
                  // 底层：radial gradient 背景 + 内容
                  Container(
                      decoration: BoxDecoration(
                        // Figma: radial-gradient(111.58%), #000000 → #202020
                        borderRadius: BorderRadius.circular(16),
                        gradient: const RadialGradient(
                          center: Alignment(0.0, -0.3),
                          radius: 1.1158,
                          colors: [
                            Color(0xFF000000),
                            Color(0xFF202020),
                          ],
                        ),
                      ),
                      child: widget.isPartner == true ? _buildPartnerContent() : _buildDefaultContent() // ── 内容层：顶部 logo + 大标题 + 副标题 + 中间占位
                      ),
                  // 中层：绿色渐变光晕切图，定位在卡片底部
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: IgnorePointer(
                      child: Image.asset(
                        'assets/msxImage/msx_invitation_share_gradient_bg.png',
                        fit: BoxFit.cover,
                        width: double.infinity,
                      ),
                    ),
                  ),
                  // 最上层：底部信息栏，确保不被渐变切图遮挡
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _bottomLayout(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultContent() {
    return Stack(
      children: [
        // ── 背景图：铺满并居下 ──
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 30),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Image.asset(
                context.assetNoDark(
                    MsximageAsset.assetPngMsxInvitationshareMiddleBg),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        // ── 内容层 ──
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 顶部区域：logo 图标 + 大标题 + 副标题 ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 右上角 logo
                  Align(
                    alignment: Alignment.topRight,
                    child: SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxInvitationshareLogo,
                          noDark: true),
                      width: 28,
                      height: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 大标题：加粗白色，支持换行
                  Text(
                    context.l10n().share_join_msx_title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 副标题：灰色小字
                  Text(
                    context.l10n().share_join_msx_subtitle,
                    style: const TextStyle(
                      color: Color(0xFF8A9A8A),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            // ── 中间区域占位：撑出原图片高度，背景图在其下方/铺满 ──
            const SizedBox(height: 350),
          ],
        ),
      ],
    );
  }

  Widget _buildPartnerContent() {
    final config = _effectivePartnerShareConfig;
    final hasPosterUrl = config?.posterUrl?.isNotEmpty ?? false;
    final hasContent = config?.content?.isNotEmpty ?? false;

    return // ── 合伙人内容层：包含顶部 logo、主副标题以及海报插图 ──
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── 顶部区域：logo 图标 + 大标题 + 副标题 ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 右上角 logo
                  Align(
                    alignment: Alignment.topRight,
                    child: SvgPicture.asset(
                      context.asset(
                          MsximageAsset.assetSvgMsxInvitationshareLogo,
                          noDark: true),
                      width: 28,
                      height: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 大标题：加粗白色，支持换行
                  Text(
                    context.l10n().partner_jc_begain_partner_title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // 副标题：灰色小字，若海报配置中有文案则优先展示配置文案
                  Text(
                    hasContent
                        ? config!.content!
                        : context.l10n().partner_jc_begain_partner_desc,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            // ── 中间区域：配置海报图片存在时展示网络图片，否则回退为本地缺省插图 ──
            Center(
              child: hasPosterUrl
                  ? CachedNetworkImage(
                      imageUrl: config!.posterUrl!,
                      width: 310,
                      height: 246,
                      fit: BoxFit.contain,
                      placeholder: (context, url) => Container(
                        width: 310,
                        height: 246,
                        alignment: Alignment.center,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      ),
                      errorWidget: (context, url, error) => Image.asset(
                        context.asset(
                            MsximageAsset.assetPngMsxInvitationPartnerApplyTopLogo),
                        width: 310,
                        height: 246,
                      ),
                    )
                  : Image.asset(
                      context.asset(
                          MsximageAsset.assetPngMsxInvitationPartnerApplyTopLogo),
                      width: 310,
                      height: 246,
                    ),
            ),
            const SizedBox(height: 80),
          ],
        );
  }

  Widget _bottomLayout() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: const BoxDecoration(
        // 底部栏深灰色，与卡片整体深色风格一致，底部圆角
        borderRadius: BorderRadius.only(
            bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16)),
        color: Colors.white,
      ),
      child: Row(
        children: [
          // 左侧：小 logo 图标 + 品牌名 + 副文字
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${context.l10n().jc_invitation_code}: ${widget.otherCode == null ? (_profileInfo?.inviteCode ?? '') : widget.otherCode ?? ""}',
                  style: context.cvColors().black.s14W700,
                ),

                const SizedBox(height: 5),
                // 扫码提示文字（使用已有多语言 key）
                Text(
                  context.l10n().share_invitation_code_img_hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF87909F),
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          // 右侧：白底二维码
          Container(
            margin: const EdgeInsets.only(left: 12),
            width: 60,
            height: 60,
            // color: Colors.black, // ← 可以保留
            child: QrImageView(
              data: MSXInvitationUtils.getInvitationUrl(
                widget.otherCode ?? _profileInfo?.inviteCode,
              ),
              padding: const EdgeInsets.all(4),
              backgroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomActionWidget(BuildContext context) {
    // 底部四个分享动作：Telegram / X / 复制文案 / 保存图片
    return MSXShareBottomActionWidget(
      onTelegram: _onTelegram,
      onX: _onX,
      onCopy: _onCopy,
      onSave: _onSave,
    );
  }
}
