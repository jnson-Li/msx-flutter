import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXInputDialogWidget extends StatelessWidget {
  const MSXInputDialogWidget({
    super.key,
    required this.securityCenterInputController,
    required this.onChanged,
    required this.bottomWidget,
  });

  final MSXSecurityCenterInputController securityCenterInputController;
  final ValueChanged<String> onChanged;
  final Widget bottomWidget;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
        child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    context.l10n().input_psw,
                    style: context.font18(),
                  ),
                  const SizedBox(
                    height: 24,
                  ),
                  MSXSecurityCenterInputWidget(
                    controller: securityCenterInputController,
                    hintText: context.l10n().please_input_psw,
                    inputType: MSXSecurityCenterInputType.password,
                    isNeedCheckPassword: true,
                    viewFinishWidget: false,
                    onChanged: (value) {
                      onChanged.call(value);
                    },
                  ),
                  const SizedBox(
                    height: 22,
                  ),
                  bottomWidget,
                ],
              ),
            )));
  }
}
