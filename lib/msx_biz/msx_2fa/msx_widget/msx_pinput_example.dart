import 'package:pinput/pinput.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXPinputExample extends StatefulWidget {
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanage;
  final bool obscureText;
  final Color? borderColor;
  const MSXPinputExample({Key? key, this.onCompleted,this.onChanage,this.borderColor,this.obscureText=false}) : super(key: key);

  @override
  State<MSXPinputExample> createState() => MSXPinputExampleState();
}

class MSXPinputExampleState extends State<MSXPinputExample> {
  final pinController = TextEditingController();
  final focusNode = FocusNode();
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    pinController.dispose();
    focusNode.dispose();
    super.dispose();
  }

  void cleanAllCode() {
    setState(() {
      pinController.clear();
    });
  }

  void pasteFromButton(String pasteContent) {
    setState(() {
      pinController.setText(pasteContent);
    });
  }

  @override
  Widget build(BuildContext context) {
    // bool isDark = MSXAppInfoManager().appInfo?.themeMode == "dark";
    // var focusedBorderColor = const Color.fromRGBO(255, 190, 64, 1);
    // var fillColor = isDark == true
    //     ? const Color.fromRGBO(0, 0, 0, 1)
    //     : const Color.fromRGBO(248, 248, 248, 1);
    // var borderColor = isDark == true
    //     ? const Color.fromRGBO(0, 0, 0, 1)
    //     : const Color.fromRGBO(248, 248, 248, 1);

    final defaultPinTheme = PinTheme(
      // width: (MediaQuery.of(context).size.width - 110) / 6,
      width: 48,
      height: 56,
      textStyle: const TextStyle(
        fontSize: 22,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: context.cvColors().textFirst, width: 2),
      ),
    );

    /// Optionally you can use form to validate the Pinput
    return Form(
      key: formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Directionality(
            // Specify direction if desired
            textDirection: TextDirection.ltr,
            child: Pinput(
                length: 6,
                controller: pinController,
                focusNode: focusNode,
                autofocus: true,
                obscureText:widget.obscureText,
                androidSmsAutofillMethod:
                    AndroidSmsAutofillMethod.smsUserConsentApi,
                listenForMultipleSmsOnAndroid: true,
                separatorBuilder: (index) => SizedBox(
                    width: (MediaQuery.of(context).size.width - 328) / 5),
                hapticFeedbackType: HapticFeedbackType.lightImpact,
                onCompleted: (pin) {
                  widget.onCompleted?.call(pin);
                },
                onChanged: (value) {
                  widget.onChanage?.call(value);
                  },
                cursor: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 2,
                      height: 22,
                      color: context.cvColors().main,
                    ),
                  ],
                ),
                defaultPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    borderRadius: BorderRadius.circular(8),
                    border:
                        Border.all(color: context.cvColors().bgSecond),
                    color: context.cvColors().bgSecond,
                  ),
                ),
                focusedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: context.cvColors().textFirst),
                    color: context.cvColors().bgSecond,
                  ),
                ),
                submittedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: context.cvColors().textFirst),
                    color: context.cvColors().bgSecond,
                  ),
                )),
          ),
        ],
      ),
    );
  }
}
