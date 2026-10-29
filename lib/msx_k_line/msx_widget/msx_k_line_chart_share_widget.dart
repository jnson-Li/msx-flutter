import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_invitation/msx_invitation_repository.dart';
import 'package:msx/msx_invitation/msx_model/msx_invitation_model.dart';
import 'package:msx/msx_invitation/msx_utils/msx_invitation_utils.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:msx/msx_widgets/msx_share_text.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:msx/generated/jc_assets.dart';

import '../../main.dart';

Future showKlineShareWidget(
  BuildContext context, {
  required Uint8List imageValue,
  String? otherCode,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return MSXKlineChartShareWidget(
        imageValue: imageValue,
        otherCode: otherCode,
      );
    },
  );
}

class MSXKlineChartShareWidget extends StatefulWidget {
  const MSXKlineChartShareWidget({
    super.key,
    required this.imageValue,
    this.otherCode,
  });

  final Uint8List imageValue;
  final String? otherCode;

  @override
  State<MSXKlineChartShareWidget> createState() =>
      MSXKlineChartShareWidgetState();
}

class MSXKlineChartShareWidgetState extends State<MSXKlineChartShareWidget> {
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
      logger.e('kline share getProfileInfo failed: $e');
    }
  }

  @override
  void initState() {
    super.initState();
    _profileFuture = _loadProfileInfo();
  }

  /// 当前分享使用的邀请码：优先使用外部传入的邀请码，未传时使用用户信息中的邀请码
  String? get _inviteCode => widget.otherCode ?? _profileInfo?.inviteCode;

  /// 分享宣传语文案
  String get _shareTextTitle => context.l10n().share_join_msx_title;

  /// 生成 X / 复制使用的完整分享文案：宣传语 + 邀请码 + 邀请链接。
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
      url: MSXInvitationUtils.getInvitationUrl(_inviteCode),
    );
  }

  /// Telegram：宣传语（多行合并为单行）+ 应用商店下载链接
  void _onTelegram() {
    MSXHostAppRepository().shareToTelegram(
      text: buildTelegramShareText(_shareTextTitle),
      url: MSXHostAppRepository.appStoreUrl(),
    );
  }

  /// X：优先深链拉起 App，未安装时回退 Web 分享页，携带完整邀请文案
  Future<void> _onX() async {
    final text = await _buildInviteShareText();
    await MSXHostAppRepository().shareToX(text: text);
  }

  /// 复制完整邀请文案到剪贴板并提示
  Future<void> _onCopy() async {
    final text = await _buildInviteShareText();
    // 等待邀请信息期间页面可能已关闭，需确认 context 仍有效
    if (!mounted) {
      return;
    }
    await MSXHostAppRepository().copyShareText(context, text);
  }

  /// 下载保存图片
  Future<void> _onSave() async {
    try {
      final value = await MSXHostAppRepository()
          .hostAppInfoApi
          .downloadImg(uint8ListTob64(widget.imageValue));
      // 保存成功且页面仍在展示时才退出，避免跨异步使用失效 context
      if (value && mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      logger.e('kline share downloadImg failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 弹窗主体容器：圆角卡片，背景色使用 layerModel，样式与 MSXAppShareWidget 对齐
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: context.cvColors().layerModel,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部拖拽指示条：居中灰色圆角细条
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
          // 弹窗标题栏：左对齐展示 "分享"
          Container(
            padding:
                const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 20),
            child: Text(
              context.l10n().jc_share,
              style: context.cvColors().textFirst.s18W500,
            ),
          ),
          // 中间海报预览区域：展示 K 线分享图卡片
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

  /// 中间海报图片卡片：带 borderDefault 边框与圆角，限制最大高度防止小屏设备溢出
  Widget _mainBody(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.55;

    return Center(
      child: Container(
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: context.cvColors().borderDefault,
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(
            widget.imageValue,
            fit: BoxFit.contain,
          ),
        ),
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
}

Widget klineChartShareWidget(
    {required BuildContext context, required Image image, String? inviteCode}) {
  final screenSize = MediaQuery.of(context).size;

  final radio = min((screenSize.height - 180) / screenSize.height, 0.8);

  return Container(
    width: screenSize.width,
    clipBehavior: Clip.antiAlias,
    decoration: const BoxDecoration(
      borderRadius: BorderRadius.all(Radius.circular(5)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: context.cvColors().bgFirst,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: SvgPicture.asset('assets/invitation/jc_new_icon.svg'),
              ),
              const SizedBox(height: 20),
              Container(
                width: screenSize.width * radio,
                height: screenSize.height * radio,
                decoration: BoxDecoration(
                    color: context.cvColors().bgFirst,
                    boxShadow: [
                      BoxShadow(
                        color: context.cvColors().blackShadow,
                        offset: const Offset(0, -5),
                        blurRadius: 20,
                      )
                    ]),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    image,
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          color: context.cvColors().bgThird,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipOval(
                    child: Image.asset(
                      context.assetNoDark(
                        MsximageAsset.assetPngMsxUserAppLogo,
                      ),
                      width: 40,
                      height: 40,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Global.channelConfigModel?.appName ?? "",
                        style: context
                            .h3()
                            .copyWith(fontWeight: MSXFontWeightXT.medium),
                      ),
                      SizedBox(
                        width: screenSize.width - 150,
                        child: Text(
                          context.l10n().jc_share_slogan,
                          style: context.h4(),
                        ),
                      )
                    ],
                  )
                ],
              ),
              QrImageView(
                padding: const EdgeInsets.all(2),
                size: 64,
                data: MSXInvitationUtils.getInvitationUrl(inviteCode ?? ''),
                backgroundColor: context.cvColors().white,
              )
            ],
          ),
        )
      ],
    ),
  );
}
