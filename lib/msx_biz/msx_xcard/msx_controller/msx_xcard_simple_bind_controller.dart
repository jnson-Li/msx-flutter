import 'dart:convert';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_identity_verify_sheet.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_result_page.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_common/msx_common_export.dart';

typedef MSXXCardNavigateOpenCardCallback = void Function(
  String cardNumber, {
  String? email,
});

typedef MSXXCardNavigateResultCallback = void Function(
  String cardNumber, {
  required String status,
  String? reason,
});

class MSXXcardSimpleBindController extends GetxController {
  MSXXcardSimpleBindController({
    MSXXCardRepository? repository,
    String? initialOldEmail,
    this.onNavigateToOpenCard,
    this.onNavigateToResult,
  })  : _repository = repository ?? MSXXCardRepository(),
        _initialOldEmail = initialOldEmail;

  final MSXXCardRepository _repository;
  final String? _initialOldEmail;
  final MSXXCardNavigateOpenCardCallback? onNavigateToOpenCard;
  final MSXXCardNavigateResultCallback? onNavigateToResult;

  // input, success
  final RxString viewState = 'input'.obs;

  final TextEditingController cardNumberController = TextEditingController();
  final RxBool bindLoading = false.obs;

  // Format card number with spaces
  void onCardInput(String value) {
    String digitsOnly = value.replaceAll(RegExp(r'\D'), '');
    String formatted = '';
    for (int i = 0; i < digitsOnly.length; i++) {
      if (i > 0 && i % 4 == 0) {
        formatted += ' ';
      }
      formatted += digitsOnly[i];
    }

    // Maintain cursor position loosely
    if (cardNumberController.text != formatted) {
      cardNumberController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  Future<void> onConfirmBind(BuildContext context) async {
    String cardDigits = cardNumberController.text.replaceAll(RegExp(r'\D'), '');
    if (cardDigits.length < 16) {
      XCMToast.warning(context.l10n().xcard_error_card_number_incomplete);
      return;
    }

    bindLoading.value = true;
    if (!Get.testMode) {
      MSXLoading.show();
    }
    try {
      Object? checkError;
      final results = await Future.wait<dynamic>([
        _repository
            .xcardCardV2CreatedCheck({'cardNumber': cardDigits})
            .catchError((Object e) {
          checkError = e;
          return null;
        }),
        _repository
            .xcardCardV2B2cAuth({'cardNumber': cardDigits})
            .catchError((_) => null),
      ]);
      final checkRes = results[0];
      final authRes = results[1];

      final bool needEmail =
          checkRes is Map && checkRes['isInputEmail'] == true;
      final String emailReason =
          checkRes is Map ? (checkRes['reason'] ?? '').toString().trim() : '';
      final String authStatus = authRes is Map
          ? (authRes['status'] ?? '').toString().trim().toLowerCase()
          : '';
      final bool needAuth = authRes is Map && authRes['needAuth'] == true;
      final String authReason =
          authRes is Map ? (authRes['reason'] ?? '').toString().trim() : '';

      if (!context.mounted) return;

      // 分支 1a：对齐 Web `simple-bind-card.jsx`，已驳回（rejected）直接携带 16 位明文卡号进入开卡页重新上传材料
      if (authStatus == 'rejected') {
        _navigateToOpenCardPage(context, cardDigits);
        return;
      }

      if (checkError != null) {
        throw checkError!;
      }

      // 分支 1b：正在审核（reviewing），直接进入审核结果页
      if (authStatus == 'reviewing') {
        _navigateToResultPage(
          context,
          cardDigits,
          status: authStatus,
          reason: authReason,
        );
        return;
      }

      // 分支 2 & 3：未认证且需要 B2C 实名认证，先弹出身份验证引导弹窗
      if ((authStatus == 'none' || authStatus.isEmpty) && needAuth) {
        showXCardIdentityVerifySheet(
          context,
          onConfirm: () {
            if (!context.mounted) return;
            if (needEmail) {
              showEmailChangeBottomSheet(
                context,
                cardDigits,
                reason: emailReason,
                targetMode: 'open-card',
              );
            } else {
              _navigateToOpenCardPage(context, cardDigits);
            }
          },
        );
        return;
      }

      // 分支 4：无需 B2C 实名认证但需更换邮箱
      if (needEmail) {
        showEmailChangeBottomSheet(
          context,
          cardDigits,
          reason: emailReason,
          targetMode: 'bind',
        );
        return;
      }

      // 分支 5：无需实名且无需更换邮箱，直接发起 V2 绑卡
      await _submitBindV2(context, cardDigits);
    } catch (e) {
      if (!context.mounted) return;
      if (e is MSXJCBizError) {
        String displayMsg = _extractErrorMsg(e.message, context);
        XCMToast.error(displayMsg);
      } else {
        XCMToast.error(context.l10n().xcard_msg_submit_failed);
      }
    } finally {
      bindLoading.value = false;
      if (!Get.testMode) {
        MSXLoading.dismiss();
      }
    }
  }

  Future<void> _submitBindV2(BuildContext context, String cardDigits,
      [String? email]) async {
    bindLoading.value = true;
    if (!Get.testMode) {
      MSXLoading.show();
    }
    try {
      Map<String, dynamic> payload = {'cardNumber': cardDigits};
      if (email != null) {
        payload['email'] = email;
      }
      await _repository.xcardCardV2Created(payload);
      viewState.value = 'success';
    } catch (e) {
      if (!context.mounted) return;
      if (e is MSXJCBizError) {
        if (e.code == '1224000') {
          // Need email code
          showEmailChangeBottomSheet(context, cardDigits);
        } else {
          String displayMsg = _extractErrorMsg(e.message, context);
          XCMToast.error(displayMsg);
        }
      } else {
        XCMToast.error(context.l10n().xcard_msg_submit_failed);
      }
    } finally {
      bindLoading.value = false;
      if (!Get.testMode) {
        MSXLoading.dismiss();
      }
    }
  }

  String _extractErrorMsg(String errorMsg, BuildContext context) {
    if (errorMsg.isEmpty) return context.l10n().xcard_msg_submit_failed;
    try {
      if (errorMsg.trim().startsWith('{') && errorMsg.trim().endsWith('}')) {
        final parsed = jsonDecode(errorMsg);
        if (parsed is Map && parsed.containsKey('msg')) {
          return parsed['msg'].toString();
        }
      }
    } catch (_) {}
    return errorMsg;
  }

  /// 跳转至 B2C 开卡实名申请页（优先使用 GoRouter，单测无 GoRouter 时退回 Get.toNamed）
  void _navigateToOpenCardPage(
    BuildContext context,
    String cardNumber, {
    String? email,
  }) {
    if (onNavigateToOpenCard != null) {
      onNavigateToOpenCard!(cardNumber, email: email);
      return;
    }
    final args = <String, dynamic>{
      'cardNumber': cardNumber,
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
    };
    if (context.mounted && GoRouter.maybeOf(context) != null) {
      context.push(MSXXCardOpenCardPage.routePath, extra: args);
      return;
    }
    Get.toNamed(MSXXCardOpenCardPage.routePath, arguments: args);
  }

  /// 跳转至 B2C 开卡实名申请审核结果页（优先使用 GoRouter，单测无 GoRouter 时退回 Get.toNamed）
  void _navigateToResultPage(
    BuildContext context,
    String cardNumber, {
    required String status,
    String? reason,
  }) {
    if (onNavigateToResult != null) {
      onNavigateToResult!(cardNumber, status: status, reason: reason);
      return;
    }
    final args = <String, dynamic>{
      'cardNumber': cardNumber,
      'status': status,
      if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
    };
    if (context.mounted && GoRouter.maybeOf(context) != null) {
      context.push(MSXXCardOpenCardResultPage.routePath, extra: args);
      return;
    }
    Get.toNamed(MSXXCardOpenCardResultPage.routePath, arguments: args);
  }

  /// 解析当前上下文对应的双色主题色板（优先读取应用顶层 MSXAppTheme，无挂载时兼容 Theme.brightness 与 Get.isDarkMode）
  MSXColors _resolveThemeColors(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    final isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    return isDark ? MSXColors.dark() : MSXColors.light();
  }

  /// 弹出更换邮箱底部弹窗：
  /// 整体视觉规范对齐谷歌验证码弹窗（MSXXCardVerifyDialog）与绑定页双色主题（MSXColors）：
  /// 顶部圆角 20 + 顶部左右对称标题栏（左侧 20号粗体标题、右侧关闭按钮 ×） + 说明文案 + 邮箱输入框 + 底部双全圆角胶囊按钮（height: 48, radius: 24）
  Future<void> showEmailChangeBottomSheet(
    BuildContext context,
    String cardNumber, {
    String? reason,
    String targetMode = 'bind',
  }) {
    String newEmail = '';
    final String oldEmail =
        _initialOldEmail ?? (MSXUserInfoManager().getUserInfo()?.email ?? '');
    final String customReason = (reason ?? '').trim();
    final callerColors = _resolveThemeColors(context);
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: true,
      barrierColor: callerColors.bgMask,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        final colors = _resolveThemeColors(ctx);
        final bottomSafe = MediaQuery.of(ctx).padding.bottom;

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            key: const Key('xcard_change_email_sheet_container'),
            decoration: BoxDecoration(
              color: colors.bgFirst,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            padding: EdgeInsets.only(
              top: 24,
              left: 16,
              right: 16,
              bottom: bottomSafe > 0 ? bottomSafe + 16 : 32,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. 顶部标题栏：左右对称布局，左侧粗体标题，右侧关闭按钮 ×
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        ctx.l10n().xcard_simple_bind_change_email_title,
                        style: ctx.font20().copyWith(
                              fontWeight: MSXFontWeightXT.bold,
                              color: colors.textFirst,
                            ),
                      ),
                    ),
                    GestureDetector(
                      key: const Key('xcard_change_email_close_btn'),
                      onTap: () => Navigator.pop(ctx),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.close,
                          size: 22,
                          color: colors.textFirst,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. 副标题与原邮箱占用提示文案（优先展示接口返回的 reason）
                if (customReason.isNotEmpty) ...[
                  Text(
                    customReason,
                    style: ctx.font14().copyWith(
                          fontWeight: MSXFontWeightXT.regular,
                          color: colors.textError,
                        ),
                  ),
                  const SizedBox(height: 4),
                ] else if (oldEmail.isNotEmpty) ...[
                  Text(
                    ctx.l10n().xcard_simple_bind_email_used(oldEmail),
                    style: ctx.font14().copyWith(
                          fontWeight: MSXFontWeightXT.regular,
                          color: colors.textError,
                        ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  ctx.l10n().xcard_simple_bind_email_change_hint,
                  style: ctx.font14().copyWith(
                        color: colors.textSecond,
                        fontWeight: MSXFontWeightXT.regular,
                      ),
                ),
                const SizedBox(height: 24),

                // 3. 新邮箱输入框区域（适配浅色/深色双色主题输入背景与光标文字色）
                Container(
                  key: const Key('xcard_change_email_input_container'),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
                  ),
                  child: TextField(
                    key: const Key('xcard_change_email_input'),
                    keyboardType: TextInputType.emailAddress,
                    cursorColor: colors.textFirst,
                    decoration: InputDecoration(
                      hintText: ctx.l10n().xcard_simple_bind_input_new_email,
                      hintStyle: ctx.fontTextStyle(
                        fontSize: 16,
                        fontWeight: MSXFontWeightXT.regular,
                        color: colors.textSecond,
                      ),
                      border: InputBorder.none,
                    ),
                    style: ctx.fontTextStyle(
                      fontSize: 16,
                      fontWeight: MSXFontWeightXT.medium,
                      color: colors.textFirst,
                    ),
                    onChanged: (val) => newEmail = val.trim(),
                  ),
                ),
                const SizedBox(height: 32),

                // 4. 底部操作按钮行：左侧“取消”次要灰底胶囊按钮，右侧“下一步”反色主胶囊按钮（适配浅/深双色主题）
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        key: const Key('xcard_change_email_cancel_btn'),
                        onTap: () => Navigator.pop(ctx),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.bgInput,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            ctx.l10n().cancel,
                            style: ctx.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.medium,
                                  color: colors.textFirst,
                                ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: GestureDetector(
                        key: const Key('xcard_change_email_confirm_btn'),
                        onTap: () async {
                          if (newEmail.isEmpty || !GetUtils.isEmail(newEmail)) {
                            XCMToast.warning(ctx.l10n().APP_1018);
                            return;
                          }
                          Navigator.pop(ctx);
                          if (targetMode == 'open-card') {
                            _navigateToOpenCardPage(
                              context,
                              cardNumber,
                              email: newEmail,
                            );
                          } else {
                            await _submitBindV2(context, cardNumber, newEmail);
                          }
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.bgInversePrimary,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Text(
                            ctx.l10n().next_step,
                            style: ctx.font16().copyWith(
                                  fontWeight: MSXFontWeightXT.bold,
                                  color: colors.textInverseMain,
                                ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
