import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_style.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_dialog/msx_xcard_verify_dialog.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 唤起 XCard 卡片冻结确认或解冻提示底部弹窗（对齐 Web `bankcard-detail.jsx` 与 `bankcard-detailtrading.jsx`）
///
/// - 当 [cardStatus] 为 `'freeze'`（已冻结）时：因后端无自助解冻接口，展示“联系客服解冻”说明底部弹窗；
/// - 当 [cardStatus] 为 `'normal'`（正常）时：先展示双按钮冻结风险二次确认面板，用户点击“继续冻结”关闭确认层后，
///   使用外层有效的 [context] 串行唤起谷歌 2FA 验证弹窗并调用 `submitCardFreeze`，成功后刷新卡详情与全局卡列表。
Future<void> showXCardFreezeDialog(
  BuildContext context,
  String cardNo, {
  String cardStatus = 'normal',
  MSXXCardRepository? repository,
  VoidCallback? onSuccess,
  bool refreshGlobalCardList = true,
}) async {
  final normalizedStatus = cardStatus.trim().toLowerCase();

  // 已冻结状态分支：展示联系在线客服申请解冻说明面板，不发起无效请求
  if (normalizedStatus == 'freeze') {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _MSXXCardUnfreezeNoticeDialog(),
    );
    return;
  }

  final trimmedCardNo = cardNo.trim();
  if (trimmedCardNo.isEmpty) {
    XCMToast.error(context.l10n().set_failed);
    return;
  }

  // 预先从宿主 context 读取多语言文案，避免异步等待期间上下文失效
  final verifyTitle = context.l10n().xcard_card_freeze_prompt;
  final verifySubtitle = context.l10n().xcard_freeze_enter_google_code;
  final freezeSuccessMsg = context.l10n().xcard_freeze_success;
  final freezeFailedMsg = context.l10n().set_failed;

  // 第一步：展示冻结风险二次确认底部弹窗，通过返回值串行衔接下一步谷歌验证弹窗，
  // 避免在已 pop 销毁的 sheetContext 上继续打开弹窗或判断 mounted。
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const _MSXXCardFreezeDialog(),
  );

  if (confirmed != true || !context.mounted) return;

  final verifyKey = GlobalKey<MSXXCardVerifyDialogState>();
  final resolvedRepo = repository ??
      (Get.isRegistered<MSXXcardController>()
          ? Get.find<MSXXcardController>().repository
          : MSXXCardRepository());

  // 第二步：在有效的外层宿主 context 上弹出谷歌 2FA 安全验证弹窗并提交冻卡请求
  await showXCardVerifyDialog(
    context,
    dialogKey: verifyKey,
    title: verifyTitle,
    subtitle: verifySubtitle,
    repository: resolvedRepo,
    onConfirm: (code) async {
      final result = await resolvedRepo.submitCardFreeze(
        cardNo: trimmedCardNo,
        twoFACode: code,
      );

      if (result.isSuccess) {
        XCMToast.message(freezeSuccessMsg);
        onSuccess?.call();
        if (refreshGlobalCardList && Get.isRegistered<MSXXcardController>()) {
          Get.find<MSXXcardController>().fetchCardList(showLoading: false);
        }
        verifyKey.currentState?.closeDialog();
      } else {
        verifyKey.currentState?.showErrorMsg(
          result.errorMessage ?? freezeFailedMsg,
        );
      }
    },
  );
}

/// 卡片冻结二次确认底部面板：展示冻结不可逆提示及“再想想 / 继续冻结”双操作按钮
class _MSXXCardFreezeDialog extends StatelessWidget {
  const _MSXXCardFreezeDialog();

  @override
  Widget build(BuildContext context) {
    // 冻卡确认面板布局：顶部标题与关闭按钮 + 冻结风险说明正文 + 底部左右等宽双按钮
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().xcard_card_freeze_prompt,
                style: context.font18().copyWith(
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst,
                    ),
              ),
              InkWell(
                key: const Key('xcard_freeze_close_btn'),
                onTap: () => Navigator.of(context).pop(false),
                child: Icon(
                  Icons.close,
                  size: 24,
                  color: context.cvColors().textThird,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            context.l10n().xcard_freeze_confirm_prompt,
            style: context.font14().copyWith(
                  color: context.cvColors().textSecond,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: msxAuthButton(
                  context,
                  context.l10n().xcard_think_again,
                  secondary: true,
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: msxAuthButton(
                  context,
                  context.l10n().xcard_continue_freeze,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 已冻结卡片的解冻指引底部面板（对齐 Web `xcard_contact_support_unfreeze` 业务规则）
class _MSXXCardUnfreezeNoticeDialog extends StatelessWidget {
  const _MSXXCardUnfreezeNoticeDialog();

  @override
  Widget build(BuildContext context) {
    // 解冻提示面板布局：标题栏 + 联系在线客服申请解冻说明 + 底部单确认按钮
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                MSXGlobalTransferStrings.tr(
                  context,
                  'xcard_unfreeze_prompt_title',
                ),
                style: context.font18().copyWith(
                      fontWeight: MSXFontWeightXT.bold,
                      color: context.cvColors().textFirst,
                    ),
              ),
              InkWell(
                key: const Key('xcard_unfreeze_close_btn'),
                onTap: () => Navigator.of(context).pop(),
                child: Icon(
                  Icons.close,
                  size: 24,
                  color: context.cvColors().textThird,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            MSXGlobalTransferStrings.tr(
              context,
              'xcard_unfreeze_contact_support_desc',
            ),
            style: context.font14().copyWith(
                  color: context.cvColors().textSecond,
                  height: 1.5,
                ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: msxAuthButton(
              context,
              context.l10n().xcard_i_understand,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}
