import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

/// 已绑定谷歌验证器的状态页，只提供解绑操作。
class MSXGoogleAuthenticatorBoundPage extends StatelessWidget {
  const MSXGoogleAuthenticatorBoundPage({
    super.key,
    required this.onUnbind, 
    required this.onChange,
  });
  final VoidCallback onChange;
  final VoidCallback onUnbind;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(title: ' '),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildStatusContent(context)),
            _buildUnbindButton(context),
          ],
        ),
      ),
    );
  }

  /// 状态内容保持在页面上半部，底部操作固定在安全区域内。
  Widget _buildStatusContent(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 108),
        SvgPicture.asset(
          context.assetNoDark(MsximageAsset.assetSvgMsxSecurityFaGoogleLogo),
          width: 132,
          height: 132,
        ),
        const SizedBox(height: 42),
        Text(
          context.l10n().google_authenticator_app_title,
          style: context.cvColors().textFirst.s28W600,
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxIconsToastSuccess),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Text(
              context.l10n().had_bind_ga,
              style: context.cvColors().textThird.s14W400,
            ),
          ],
        ),
      ],
    );
  }

  /// 解绑按钮使用次要背景和错误色文字，避免与绑定操作混淆。
  Widget _buildUnbindButton(BuildContext context) {
    return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          children: [
            // MSXCommonButton(context.l10n().USER_BEHAVIOR_029,
            //     height: 48,
            //     borderRadius: 24,
            //     btnStyle: MSXCommonButtonStyle.black,
            //     // enableTextColor: context.cvColors().textError,
            //     onTap: onChange),
            // const SizedBox(height: 22),
            MSXCommonButton(
              context.l10n().unbind_ga,
              height: 48,
              borderRadius: 24,
              btnStyle: MSXCommonButtonStyle.gray,
              enableTextColor: context.cvColors().textError,
              onTap: onUnbind,
            ),
          ],
        ));
  }
}
