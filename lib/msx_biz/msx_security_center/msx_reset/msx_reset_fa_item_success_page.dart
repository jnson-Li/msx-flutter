import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXResetFaItemSuccessPage extends StatefulWidget {
  const MSXResetFaItemSuccessPage({super.key, required this.faBizType});

  final MSXFaBizType faBizType;

  @override
  State<MSXResetFaItemSuccessPage> createState() =>
      MSX_ResetFaItemSuccessPageState();
}

class MSX_ResetFaItemSuccessPageState extends State<MSXResetFaItemSuccessPage> {
  @override
  Widget build(BuildContext context) {
    // 页面结构：居中的成功提示区（浅绿圆底时钟图标 + 标题 + 审核说明），
    // 底部固定“返回首页”按钮；重置流程提交后进入，仅展示结果无业务操作
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      backgroundColor: context.cvColors().bgFirst,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [

          const SizedBox(height: 80),
          // 提示区：垂直居中展示成功图标、标题与审核等待说明
          Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _successIconWidget(context),
                  const SizedBox(height: 20),
                  // 标题：提交成功
                  Text(
                    context.l10n().tfa_reset_success_title,
                    style:
                        context.font17().copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  // 审核说明：等待工作人员审核，审核完成后邮件或短信通知
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 30),
                    child: Text(
                      context.l10n().tfa_reset_success_tips,
                      textAlign: TextAlign.center,
                      style: context.font14().copyWith(
                          color: context.cvColors().textDisable, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          const Expanded(
            child: SizedBox.shrink()
          ),
          // 底部操作区：返回首页（返回重置流程入口）
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: MSXCommonButton(
              context.l10n().tfa_reset_success_back,
              height: 48,
              borderRadius: 24,
              btnStyle: MSXCommonButtonStyle.black,
              onTap: _onBack,
            ),
          ),
          SizedBox(height: MediaQuery.of(context).padding.bottom),
        ],
      ),
    );
  }

  /// 成功图标：浅绿圆底 + 深绿时钟（审核中状态）
  Widget _successIconWidget(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      child: SvgPicture.asset(
        context.asset(MsximageAsset.assetSvgMsxSpotClockLittleIcon,
            noDark: true),
        width: 72,
        height: 72,
      ),
    );
  }

  /// 返回：回到重置流程入口页（重置安全项选择页）
  void _onBack() {
    context.popUntil(MSXSecurityCenterRouters.resetFaItemMain);
    context.popHybrid();
  }
}
