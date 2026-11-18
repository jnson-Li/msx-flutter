import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_identity_verification/msx_router/msx_identity_verification_routers.dart';

Future<void> showKycBenefitsSheet(BuildContext context,
    {VoidCallback? onVerify}) async {
  final verify = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    builder: (_) => const MSXKycBenefitsSheet(),
  );
  if (verify != true || !context.mounted) return;
  if (onVerify != null) {
    onVerify();
  } else {
    MSXIdentityVerificationRouters.goIdentityVerificationMainPage(context);
  }
}

/// Figma 认证引导：拖拽条、居中文案、取消/认证双按钮与底部说明。
/// 取消仅关闭弹框；确认先退弹框，再从原业务页面打开现有认证主页。
class MSXKycBenefitsSheet extends StatelessWidget {
  const MSXKycBenefitsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
              height: 12,
              child: Center(
                  child: Container(
                width: 31,
                height: 3,
                decoration: BoxDecoration(
                    color: colors.borderSubtle,
                    borderRadius: BorderRadius.circular(99)),
              ))),
          Padding(
              padding: const EdgeInsets.fromLTRB(16, 36, 16, 28),
              child: Column(children: [
                Text(l10n.kyc_benefits_title,
                    textAlign: TextAlign.center,
                    style: colors.textFirst.s20W600.copyWith(height: 1.3)),
                const SizedBox(height: 10),
                Text(l10n.kyc_benefits_description,
                    textAlign: TextAlign.center,
                    style: colors.textFirst.s14W400.copyWith(height: 1.3)),
              ])),
          Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: [
                  Expanded(
                      child: MSXGeneralButton(
                          label: l10n.cancel,
                          style: MSXGeneralButtonStyle.secondary,
                          size: MSXGeneralButtonSize.s40,
                          maxRadius: true,
                          expanded: true,
                          onTap: () => Navigator.of(context).pop(false))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: MSXGeneralButton(
                          label: l10n.identity_verification_go_authentication,
                          size: MSXGeneralButtonSize.s40,
                          maxRadius: true,
                          expanded: true,
                          onTap: () => Navigator.of(context).pop(true))),
                ]),
                const SizedBox(height: 16),
                Text(l10n.kyc_benefits_footer,
                    textAlign: TextAlign.center,
                    style: colors.textSecond.s12W400.copyWith(height: 1.3)),
              ])),
        ]),
      ),
    );
  }
}
