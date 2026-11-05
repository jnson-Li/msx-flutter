import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 用户中心，未登录
class MSXUserCenterUnloginWidget extends StatefulWidget {
  const MSXUserCenterUnloginWidget({super.key, this.onLogin, this.onRegister});

  /// 登录
  final VoidCallback? onLogin;

  /// 注册
  final VoidCallback? onRegister;

  @override
  State<MSXUserCenterUnloginWidget> createState() => MSX_MSXUserCenterUnloginWidgetState();
}

class MSX_MSXUserCenterUnloginWidgetState extends State<MSXUserCenterUnloginWidget> {

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16,vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 欢迎文案保持单行，右侧额外留白 24dp；长翻译缩小，短文案保持原字号和高度。
          // Align 放松横向紧约束，避免 FittedBox 为短文案额外撑高标题区域。
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                context.l10n().welcome_exchange,
                maxLines: 1,
                softWrap: false,
                style: context.cvColors().textFirst.s28W700,
              ),
            ),
          ).paddingOnly(left: 4, right: 28),
          const SizedBox(height: 4),
          Text(
            context.l10n().trusted_crypto_partner,
            style: context.cvColors().textSecond.s14W400,
          ).paddingSymmetric(horizontal: 4),
          const SizedBox(height: 28),
          SizedBox(
            height: 40,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: widget.onLogin,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        // border: Border.all(color: context.cvColors().borderStrong),
                        color: context.cvColors().btnSoft,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(20),
                        ),
                      ),
                      child: Text(
                        context.l10n().login,
                        style: context.cvColors().textFirst.s14W400,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: widget.onRegister,
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.cvColors().main,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(20),
                        ),
                      ),
                      child: Text(
                        context.l10n().jc_register,
                        style: context.cvColors().colorBlack.s14W400,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
