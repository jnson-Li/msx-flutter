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
import 'package:msx/msx_untils/msx_share_util.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:msx/msx_widgets/msx_share_text.dart';
import 'package:screenshot/screenshot.dart';

import '../../main.dart';

/// 获取 K 线分享邀请码的默认超时时间
const Duration klineShareInviteCodeTimeout = Duration(seconds: 5);

/// 获取当前登录用户的邀请码，供 K 线分享海报二维码和分享文案共用。
/// 请求失败、超时或返回中没有邀请码时记录日志并返回 null，由调用方拦截分享；
/// [fetchProfile] 仅用于测试注入，默认走邀请返佣 Repository。
Future<String?> loadKlineShareInviteCode({
  Future<MSXProfileInfo?> Function()? fetchProfile,
  Duration timeout = klineShareInviteCodeTimeout,
}) async {
  final fetch = fetchProfile ?? MSXInvitationRepository().getProfileInfo;
  try {
    final profile = await fetch().timeout(timeout);
    final code = profile?.inviteCode;
    if (code == null || code.isEmpty) {
      logger.w('kline share invite code is empty');
      return null;
    }
    return code;
  } catch (e) {
    // 只记录异常类型，避免把接口返回内容写入日志
    logger.e('kline share load invite code failed: ${e.runtimeType}');
    return null;
  }
}

/// K 线页分享入口：未登录跳登录页；已登录时只截取本地 K 线图，随后立即弹出分享框。
/// 邀请码由弹框自行异步获取，不阻塞弹框展示。
Future<void> startKlineShare(
  BuildContext context, {
  required ScreenshotController chartController,
}) async {
  if (!MSXUserInfoManager().isLogin()) {
    pushToLogin();
    return;
  }
  MSXLoading.show();
  Uint8List? chart;
  try {
    chart = await chartController.capture();
  } catch (e) {
    logger.e('kline share capture chart failed: ${e.runtimeType}');
  } finally {
    MSXLoading.dismiss();
  }
  // 截图返回时页面可能已经退出，失效的 context 不能再用来弹出分享框
  if (!context.mounted || chart == null) {
    return;
  }
  showKlineShareWidget(context, chartImage: chart);
}

Future showKlineShareWidget(
  BuildContext context, {
  required Uint8List chartImage,
  Future<String?> Function()? inviteCodeLoader,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return MSXKlineChartShareWidget(
        chartImage: chartImage,
        inviteCodeLoader: inviteCodeLoader,
      );
    },
  );
}

class MSXKlineChartShareWidget extends StatefulWidget {
  const MSXKlineChartShareWidget({
    super.key,
    required this.chartImage,
    this.inviteCodeLoader,
    this.moreImageCapture,
    this.moreImageShare,
  });

  /// 页面截取的 K 线图，海报由弹框内的实时组件合成
  final Uint8List chartImage;

  /// 邀请码加载器，默认请求用户邀请信息；仅用于测试注入
  final Future<String?> Function()? inviteCodeLoader;

  /// 系统分享截图依赖；默认截取当前海报，测试可隔离渲染引擎。
  final Future<Uint8List?> Function()? moreImageCapture;

  /// 系统分享依赖；默认使用原生分享面板，测试可校验提交参数。
  final MSXSystemImageShare? moreImageShare;

  @override
  State<MSXKlineChartShareWidget> createState() =>
      MSXKlineChartShareWidgetState();
}

class MSXKlineChartShareWidgetState extends State<MSXKlineChartShareWidget> {
  final ScreenshotController _posterController = ScreenshotController();

  /// 邀请码；加载中、失败、超时时为 null，此时海报二维码和分享链接都不带 ref
  String? _inviteCode;
  late final Future<void> _inviteCodeFuture;

  @override
  void initState() {
    super.initState();
    _inviteCodeFuture = _loadInviteCode();
  }

  /// 弹框展示后异步获取邀请码，拿到后刷新海报二维码；弹框已关闭则丢弃结果
  Future<void> _loadInviteCode() async {
    final code = await (widget.inviteCodeLoader ?? loadKlineShareInviteCode)();
    if (!mounted) {
      return;
    }
    setState(() => _inviteCode = code);
  }

  /// 分享宣传语文案
  String get _shareTextTitle => context.l10n().share_join_msx_title;

  /// 生成 Telegram / X / 复制使用的完整分享文案：宣传语 + 邀请码（有才展示）+ 邀请注册链接。
  /// 先等待邀请码请求结束（最长 5 秒），避免用户过早点击导致丢失邀请码。
  Future<String> _buildInviteShareText() async {
    // 异步等待前先取出文案，避免跨异步间隙使用 context
    final title = _shareTextTitle;
    final codeLabel = context.l10n().jc_invitation_code;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    await _inviteCodeFuture;
    return buildShareTextWithInviteCode(
      title: title,
      codeLabel: codeLabel,
      code: _inviteCode,
      url: MSXInvitationUtils.getInvitationUrl(_inviteCode),
      isZh: isZh,
    );
  }

  /// Telegram：分享完整宣传语 + 邀请码 + 邀请注册链接
  Future<void> _onTelegram() async {
    final title = _shareTextTitle;
    final codeLabel = context.l10n().jc_invitation_code;
    final isZh = Localizations.localeOf(context).languageCode == 'zh';
    await _inviteCodeFuture;
    final text = buildTelegramShareTextWithInviteCode(
      title: title,
      codeLabel: codeLabel,
      code: _inviteCode,
      isZh: isZh,
    );
    await MSXHostAppRepository().shareToTelegram(
      text: text,
      url: MSXInvitationUtils.getInvitationUrl(_inviteCode),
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
    // 等待邀请码期间弹框可能已关闭，需确认 context 仍有效
    if (!mounted) {
      return;
    }
    await MSXHostAppRepository().copyShareText(context, text);
  }

  /// 下载保存海报：先等邀请码请求结束并等一帧渲染完成，再对海报组件截图，
  /// 保证保存的二维码与当前展示一致
  Future<void> _onSave() async {
    try {
      await _inviteCodeFuture;
      await WidgetsBinding.instance.endOfFrame;
      final poster = await _posterController.capture();
      if (poster == null) {
        return;
      }
      final value = await MSXHostAppRepository()
          .hostAppInfoApi
          .downloadImg(uint8ListTob64(poster));
      // 保存成功且弹框仍在展示时才关闭，避免跨异步使用失效 context
      if (value && mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      logger.e('kline share save poster failed: ${e.runtimeType}');
    }
  }

  /// 更多：携带当前海报及完整文案链接，关闭弹窗后调起系统分享
  Future<void> _onMore() async {
    try {
      final navigator = Navigator.of(context);
      final text = await _buildInviteShareText();
      if (!mounted) return;
      await WidgetsBinding.instance.endOfFrame;
      final poster = await (widget.moreImageCapture?.call() ?? _posterController.capture());
      if (poster == null || !mounted) {
        return;
      }
      navigator.pop();
      final rootContext = Global.navigatorKey.currentContext;
      if (rootContext != null && rootContext.mounted) {
        // ignore: use_build_context_synchronously
        await (widget.moreImageShare ?? MSXShareHelper.shareImageBytes)(
          context: rootContext,
          bytes: poster,
          text: text,
        );
      }
    } catch (e) {
      logger.e('kline share more failed: ${e.runtimeType}');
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

  /// 中间海报卡片：实时海报组件缩放适配弹框宽度，限制最大高度防止小屏设备溢出；
  /// Screenshot 位于 FittedBox 内部，因此保存图片时截取的是未缩放的完整海报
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
          child: FittedBox(
            fit: BoxFit.contain,
            child: Screenshot(
              controller: _posterController,
              child: klineChartShareWidget(
                context: context,
                image: Image.memory(widget.chartImage),
                inviteCode: _inviteCode,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// 底部分享操作组件：包含 Telegram、X、复制、下载、更多操作项
  Widget _bottomActionWidget(BuildContext context) {
    return MSXShareBottomActionWidget(
      actions: [
        MSXShareActionItem.telegram(onTap: _onTelegram),
        MSXShareActionItem.x(onTap: _onX),
        MSXShareActionItem.copy(onTap: _onCopy),
        MSXShareActionItem.save(onTap: _onSave),
        MSXShareActionItem.more(onTap: _onMore),
      ],
    );
  }
}

Widget klineChartShareWidget(
    {required BuildContext context,
    required Image image,
    String? inviteCode}) {
  final screenSize = MediaQuery.of(context).size;
  // 邀请码为空时不带 ref 参数，避免生成 ref= 的空邀请链接
  final qrUrl = MSXInvitationUtils.getInvitationUrl(
    (inviteCode?.isEmpty ?? true) ? null : inviteCode,
  );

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
        // 海报内容与底部邀请码区之间的通栏分割线
        Container(
          key: const Key('msx_kline_share_bottom_divider'),
          height: 1,
          color: context.cvColors().borderSubtle,
        ),
        MSXSharePosterBottomWidget(
          inviteCode: inviteCode,
          qrData: qrUrl,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        ),
      ],
    ),
  );
}
