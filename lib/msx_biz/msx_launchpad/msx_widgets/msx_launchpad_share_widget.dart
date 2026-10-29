import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:msx/msx_widgets/msx_share_text.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';

import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/generated/jc_assets.dart';

Future showLaunchpadShareWidget(
  BuildContext context, {
  int? id,
  String? otherCode,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return MSXLaunchpadShareWidget(
        id: id,
        otherCode: otherCode,
      );
    },
  );
}

class MSXLaunchpadShareWidget extends StatefulWidget {
  const MSXLaunchpadShareWidget({
    super.key,
    this.id,
    this.otherCode,
  });

  final int? id;
  final String? otherCode;

  @override
  State<MSXLaunchpadShareWidget> createState() =>
      MSXLaunchpadShareWidgetState();
}

class MSXLaunchpadShareWidgetState extends State<MSXLaunchpadShareWidget> {
  final ScreenshotController _screenshotController = ScreenshotController();

  MSXProfileInfo? _profileInfo;
  Future<void>? _profileFuture;

  /// 接口获取当前用户返佣/邀请信息；仅登录用户请求，未登录时直接返回空
  Future<MSXProfileInfo?> _loadProfile() async {
    if (!MSXUserInfoManager().isLogin()) {
      return null;
    }
    return MSXInvitationRepository().getProfileInfo();
  }

  /// 加载邀请信息；失败时记录日志并降级为不带邀请码的分享，不影响弹窗使用
  Future<void> _loadProfileInfo() async {
    // 外部已传入邀请码时无需再请求
    if (widget.otherCode != null) {
      return;
    }
    try {
      final value = await _loadProfile();
      if (mounted) {
        setState(() {
          _profileInfo = value;
        });
      }
    } catch (e) {
      logger.e('launchpad share getProfileInfo failed: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfileInfo();
  }

  /// 当前分享使用的邀请码：优先使用外部传入的邀请码，未传时使用返佣信息中的邀请码
  String? get _inviteCode => widget.otherCode ?? _profileInfo?.inviteCode;

  /// 分享宣传语文案
  String get _shareTextTitle =>
      '${context.l10n().launchpad_join_title}\n${context.l10n().launchpad_join_subtitle}';

  /// 生成 X / 复制使用的完整分享文案：宣传语 + 邀请码 + Launchpad 落地页链接。
  /// 邀请信息可能尚未返回，先等待加载结束，避免用户过早点击时丢失邀请码。
  Future<String> _buildInviteShareText() async {
    // 异步等待前先取出文案，避免跨异步间隙使用 context
    final title = _shareTextTitle;
    final codeLabel = context.l10n().jc_invitation_code;
    await _profileFuture;
    return buildShareTextWithInviteCode(
      title: title,
      codeLabel: codeLabel,
      code: _inviteCode,
      url: _launchpadShareUrl(),
    );
  }

  /// Telegram：宣传语（多行合并为单行）+ Launchpad 链接
  void _onTelegram() {
    MSXHostAppRepository().shareToTelegram(
      text: buildTelegramShareText(_shareTextTitle),
      url: _launchpadShareUrl(),
    );
  }

  /// X：唤起 X App，未安装时回退 Web 分享页，携带完整邀请与项目文案
  Future<void> _onX() async {
    final text = await _buildInviteShareText();
    await MSXHostAppRepository().shareToX(text: text);
  }

  /// 复制完整邀请文案到剪贴板并提示成功
  Future<void> _onCopy() async {
    final text = await _buildInviteShareText();
    // 等待邀请信息期间页面可能已关闭，需确认 context 仍有效
    if (!mounted) {
      return;
    }
    await MSXHostAppRepository().copyShareText(context, text);
  }

  /// 下载保存海报图片
  Future<void> _onSave() async {
    try {
      final image = await _screenshotController.capture();
      if (image == null) {
        return;
      }
      final saved = await MSXHostAppRepository()
          .hostAppInfoApi
          .downloadImg(uint8ListTob64(image));
      // 保存成功且页面仍在展示时才退出，避免跨异步使用失效 context
      if (saved && mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      logger.e('launchpad share save poster failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 弹层主体容器：圆角卡片、背景色 layerModel，样式与 MSXAppShareWidget 对齐
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: context.cvColors().layerModel,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部拖拽指示条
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
          // 弹窗标题栏："分享"
          Container(
            padding:
                const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 20),
            child: Text(
              context.l10n().jc_share,
              style: context.cvColors().textFirst.s18W500,
            ),
          ),
          // 中间海报预览区域
          Container(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: _mainBody(context),
          ),
          const SizedBox(height: 16),
          // 底部分享动作栏：统一使用 MSXShareBottomActionWidget
          _bottomActionWidget(context),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// 中间 Launchpad 海报卡片：带 borderDefault 边框与圆角，限制最大高度防止小屏设备溢出
  Widget _mainBody(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.58;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Screenshot(
            controller: _screenshotController,
            child: Container(
              width: 343,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: context.cvColors().borderDefault,
                  width: 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: const BoxDecoration(
                        color: Color(0xFF161617),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 36.0),
                          Image.asset(
                            context.asset(
                              MsximageAsset.assetPngMsxLogoAndAppname,
                              noDark: true,
                            ),
                            width: 146,
                            height: 40,
                          ),
                          const SizedBox(height: 28),
                          Text(
                            context.l10n().launchpad_join_title,
                            style: context
                                .font24()
                                .copyWith(fontWeight: MSXUIConstants.fontWeight700, color: context.cvColors().main),
                          ),
                          const SizedBox(height: 4.0),
                          Text(
                            context.l10n().launchpad_join_subtitle,
                            style: context.font14().copyWith(color: context.cvColors().textWhite),
                          ),
                          const SizedBox(height: 12.0),
                          Align(
                            alignment: Alignment.center,
                            child: Image.asset(
                              MsximageAsset.assetPngMsxLaunchpadShareDetail,
                              width: 240,
                              height: 200,
                            ),
                          ),
                          const SizedBox(height: 16.0),
                        ],
                      ),
                    ),
                    _bottomLayout(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 海报底部栏：展示邀请码与二维码，对齐 MSXAppShareWidget 样式风格
  Widget _bottomLayout() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${context.l10n().jc_invitation_code}: ${_inviteCode ?? ''}',
                  style: context.cvColors().black.s14W700,
                ),
                const SizedBox(height: 5),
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
          Container(
            margin: const EdgeInsets.only(left: 12),
            width: 60,
            height: 60,
            child: QrImageView(
              data: _launchpadShareUrl(),
              padding: const EdgeInsets.all(4),
              backgroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 底部分享操作组件：包含 Telegram、X、复制、下载四个操作项
  Widget _bottomActionWidget(BuildContext context) {
    return MSXShareBottomActionWidget(
      onTelegram: _onTelegram,
      onX: _onX,
      onCopy: _onCopy,
      onSave: _onSave,
    );
  }

  // 分享链接
  String _launchpadShareUrl() {
    final appInfoManager = MSXAppInfoManager();
    var url =
        '${appInfoManager.getScheme()}://${MSXLineSwitchManager().h5Host}/${appInfoManager.getWebLang()}/launchpad';
    if (widget.id != null) {
      url += '/${widget.id}';
    }

    final code = _inviteCode;
    if (code != null && code.isNotEmpty) {
      url += '?ref=$code';
    }
    return url;
  }
}
