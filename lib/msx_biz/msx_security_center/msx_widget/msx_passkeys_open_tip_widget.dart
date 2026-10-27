import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkey_authorization.dart';
import 'dart:io';

import 'package:msx/msx_biz/msx_security_center/msx_passkeys/msx_passkey_operation.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';

import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_const.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_button.dart';

import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_apis/msx_security_center/msx_security_center_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/generated/jc_assets.dart';

Future showPasskeysOpenTipWidget(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    barrierColor: context.cvColors().toastBackground,
    isScrollControlled: true,
    builder: (context) {
      return SizedBox(
        height: MediaQuery.of(context).size.height,
        child: const MSXPasskeysOpenTipWidget(),
      );
    },
  );
}

class MSXPasskeysOpenTipWidget extends StatefulWidget {
  const MSXPasskeysOpenTipWidget({
    super.key,
    this.showCloseButton = true,
    this.onCompleted,
  });

  /// 弹窗模式（默认）展示左上角关闭按钮并占用安全区；
  /// 作为子 widget 内嵌到宿主页面时传 false，隐藏关闭按钮且高度随内容自适应。
  final bool showCloseButton;

  /// 子 widget 模式下注册成功后的回调（如通知宿主刷新列表）；
  /// 弹窗模式不使用该回调，成功后直接关闭弹层。
  final VoidCallback? onCompleted;

  @override
  State<MSXPasskeysOpenTipWidget> createState() => MSX_PasskeysOpenTipWidgetState();
}

class MSX_PasskeysOpenTipWidgetState extends State<MSXPasskeysOpenTipWidget> {
  final _hostRepository = MSXHostAppRepository();
  final _repository = MSXSecurityCenterRepository();

  final _passkeyOperation = MSXPasskeyOperation();
  final _authorization = MSXPasskeyAuthorization();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    if (_passkeyOperation.busy) MSXLoading.dismiss();
    _passkeyOperation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 说明区内容：插图、标题和特性卡片，弹窗与子 widget 两种模式共用
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 30),
        Image.asset(
          context
              .assetNoDark(MsximageAsset.assetPngMsxSecurityPasskeysDescIco),
          width: 175,
          height: 175,
        ),

       const SizedBox(height: 30),

        Text(
          context.l10n().passkey_fido_title,
          style: context.font24().bold(),
        ),
        const SizedBox(height: 30),
        // 通行密钥特性说明卡片：圆角描边容器内展示三条带圆点的要点说明
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.cvColors().divideSecondLine),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _tipItemWidget(
                context,
                title: context.l10n().passkey_create_title_1,
                desc: context.l10n().passkey_create_desc_1,
              ),
              const SizedBox(height: 20),
              _tipItemWidget(
                context,
                title: context.l10n().passkey_create_title_2,
                desc: context.l10n().passkey_create_desc_2,
              ),
              const SizedBox(height: 20),
              _tipItemWidget(
                context,
                title: context.l10n().passkey_create_title_3,
                desc: context.l10n().passkey_create_desc_3,
              ),
            ],
          ),
        ),
      ],
    );
    final actionButton = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      // 底部主操作按钮：设计系统通用主按钮，占满整行并使用胶囊圆角
      child: MSXGeneralButton(
        label: context.l10n().passkey_add_button,
        style: MSXGeneralButtonStyle.primary,
        size: MSXGeneralButtonSize.s48,
        expanded: true,
        onTap: _authorizeAndRegister,
      ),
    );

    // 子 widget 模式：不展示关闭按钮和安全区留白，注册成功通过 onCompleted 通知宿主。
    if (!widget.showCloseButton) {
      return LayoutBuilder(builder: (context, constraints) {
        // 宿主高度有界时：内容不足一屏用弹性空白把按钮压到底部，超出一屏整体可滚动
        if (constraints.maxHeight.isFinite) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints:
                  BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    content,
                    const Spacer(),
                    actionButton,
                  ],
                ),
              ),
            ),
          );
        }
        // 宿主高度无界（如 ListView 项）时退化为内容自适应布局
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            content,
            actionButton,
          ],
        );
      });
    }

    // 弹窗模式：关闭按钮 + 可滚动说明区 + 底部操作按钮
    return Container(
      color: context.cvColors().bgFirst,
      padding: EdgeInsets.only(
          top: kJCScreenUtil.statusBarHeight,
          bottom: kJCScreenUtil.bottomBarHeight),
      child: Column(
        children: [
          Container(
            height: Platform.isAndroid ? 50 : 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                InkWell(
                  onTap: () {
                    context.popHybrid();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsClose),
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: content,
            ),
          ),
          actionButton,
        ],
      ),
    );
  }

  // 单条要点说明：圆点标记 + 加粗标题，灰色描述缩进与标题文字对齐
  Widget _tipItemWidget(BuildContext context,
      {required String title, required String desc}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(top: 7),
          decoration: BoxDecoration(
            color: context.cvColors().textFirst,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.h2().semiBold(),
              ),
              const SizedBox(height: 6),
              Text(
                desc,
                style: context
                    .h3()
                    .copyWith(color: context.cvColors().textDisable),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 安全接口失败只显示业务提示，不导航或继续注册；页面离开后丢弃返回结果。
  Future<void> _authorizeAndRegister() => _authorization.run(
    isActive: () => mounted,
    fetch: () => getFaCheckItem(
      faBizType: MSXFaBizType.createPasskeys.value, faCheckId: null, userName: null),
    needsVerification: (value) => value.faLastEnable != true && value.faItems?.isEmpty != true,
    verify: (value) async {
      final result = await MSXSecurityAuthenticationRouters().flutterPushToAuth(
        context, faBizType: MSXFaBizType.createPasskeys,
        model: value, puzzleValidateString: '');
      return result?.isNotNullOrBlank == true;
    },
    register: _beginRegisterPasskeys,
    onError: (error) {
      logger.w('[Auth passkey] security.failed: ${error.runtimeType}');
      if (!MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().auth_request_failed);
      }
    },
  );

  // 注册参数、系统认证和绑定提交统一等待并捕获异常；取消保持静默，失败允许重试。
  // 页面销毁后不再提示或导航，成功仅在服务端确认绑定后展示。
  Future<void> _beginRegisterPasskeys() async {
    if (!mounted || _passkeyOperation.busy) return;
    try {
      final result = await _passkeyOperation.run<int>(
        registration: true,
        onLoading: (show) {
          if (show) {
            MSXLoading.show();
          } else {
            MSXLoading.dismiss();
          }
        },
        begin: () async {
          final value = await _repository.passkeysRegistrationBegin();
          return MSXPasskeyChallenge(value?.requestId, value?.authOptions);
        },
        native: _hostRepository.hostAppInfoApi.passkeysRegister,
        finish: (requestId, credential) async {
          final value = await _repository.passkeysRegistrationFinish(
            data: MSXPasskeysRegistrationFinishDTO(
                requestId: requestId, credential: credential));
          return value?.id;
        },
      );
      if (!mounted || result == null) return;
      XCMToast.success(context.l10n().create_passkeys_success);
      // 弹窗模式注册成功后关闭弹层；子 widget 模式保持页面，通知宿主刷新列表。
      if (widget.showCloseButton) {
        context.popHybrid();
      } else {
        widget.onCompleted?.call();
      }
    } catch (error) {
      // 系统异常可能附带原生调用栈或认证参数，只保留异常类型。
      logger.w('[Auth passkey] enable.failed: ${error.runtimeType}');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().passkey_useing_error);
      }
    }
  }

}

Future showPasskeysWithdrawOpenTipWidget(BuildContext context) {
  return showBasicDialog(
    title: context.l10n().enable_passkey,
    context: context,
    customContent: const MSXPasskeysWithdrawOpenTipWidget(),
  );
}

class MSXPasskeysWithdrawOpenTipWidget extends StatefulWidget {
  const MSXPasskeysWithdrawOpenTipWidget({super.key});

  @override
  State<MSXPasskeysWithdrawOpenTipWidget> createState() =>
      MSX_PasskeysWithdrawOpenTipWidgetState();
}

class MSX_PasskeysWithdrawOpenTipWidgetState
    extends State<MSXPasskeysWithdrawOpenTipWidget> {
  final _hostRepository = MSXHostAppRepository();
  final _repository = MSXSecurityCenterRepository();

  final _passkeyOperation = MSXPasskeyOperation();
  final _authorization = MSXPasskeyAuthorization();

  bool noTipsAgain = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    if (_passkeyOperation.busy) MSXLoading.dismiss();
    _passkeyOperation.dispose();
    super.dispose();
  }

  changeTipStatue(bool status)  {

    MSXMMKVUtil.setBool(withdrawNotTips, status);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 30),
        Image.asset(
          context.assetNoDark(MsximageAsset.assetPngMsxSecurityPasskeysDescIco),
          width: 169,
          height: 127,
        ),
        const SizedBox(height: 35),
        Text(
          context.l10n().enable_passkey_desc,
          style: context.h3(),
        ),
        const SizedBox(
          height: 20,
        ),
        MSXCheckboxView(
          value: noTipsAgain,
          title: context.l10n().jc_cancel_tips,
          onChanged: (value) {
            setState(() {
              noTipsAgain = value ?? false;
            });
            changeTipStatue(noTipsAgain);
          },
        ),
        const SizedBox(
          height: 6,
        ),
        Row(
          children: [
            Expanded(
              child: MSXRoundedButton(
                context.l10n().not_enable_passkey,
                onPressed: () {
                  context.popHybrid();
                },
                height: 40,
                backgroundColor: context.cvColors().blackWhiteA8,
                textColor: context.cvColors().textIconStaticButtonText,
              ),
            ),
            const SizedBox(
              width: 14,
            ),
            Expanded(
              child: MSXRoundedButton(
                context.l10n().enbale_passkey_immediately,
                onPressed: () {
                  EasyThrottle.throttle(
                      "_begainAction", const Duration(seconds: 1), () {
                    begainAction();
                  });
                },
                height: 40,
                backgroundColor: context.cvColors().main,
                textColor: context.cvColors().textIconStaticButtonText,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> begainAction() => _authorizeAndRegister();

  // 安全接口失败只显示业务提示，不导航或继续注册；页面离开后丢弃返回结果。
  Future<void> _authorizeAndRegister() => _authorization.run(
    isActive: () => mounted,
    fetch: () => getFaCheckItem(
      faBizType: MSXFaBizType.createPasskeys.value, faCheckId: null, userName: null),
    needsVerification: (value) => true,
    verify: (value) async {
      final result = await MSXSecurityAuthenticationRouters().flutterPushToAuth(
        context, faBizType: MSXFaBizType.createPasskeys,
        model: value, puzzleValidateString: '');
      return result?.isNotNullOrBlank == true;
    },
    register: _beginRegisterPasskeys,
    onError: (error) {
      logger.w('[Auth passkey] security.failed: ${error.runtimeType}');
      if (!MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().auth_request_failed);
      }
    },
  );

  // 注册参数、系统认证和绑定提交统一等待并捕获异常；取消保持静默，失败允许重试。
  // 页面销毁后不再提示或导航，成功仅在服务端确认绑定后展示。
  Future<void> _beginRegisterPasskeys() async {
    if (!mounted || _passkeyOperation.busy) return;
    try {
      final result = await _passkeyOperation.run<int>(
        registration: true,
        onLoading: (show) {
          if (show) {
            MSXLoading.show();
          } else {
            MSXLoading.dismiss();
          }
        },
        begin: () async {
          final value = await _repository.passkeysRegistrationBegin();
          return MSXPasskeyChallenge(value?.requestId, value?.authOptions);
        },
        native: _hostRepository.hostAppInfoApi.passkeysRegister,
        finish: (requestId, credential) async {
          final value = await _repository.passkeysRegistrationFinish(
            data: MSXPasskeysRegistrationFinishDTO(
                requestId: requestId, credential: credential));
          return value?.id;
        },
      );
      if (!mounted || result == null) return;
      XCMToast.success(context.l10n().create_passkeys_success);
      context.popHybrid();
    } catch (error) {
      // 系统异常可能附带原生调用栈或认证参数，只保留异常类型。
      logger.w('[Auth passkey] enable.failed: ${error.runtimeType}');
      if (mounted && !MSXErrorFeedback.wasHandled(error)) {
        XCMToast.message(context.l10n().passkey_useing_error);
      }
    }
  }

}
