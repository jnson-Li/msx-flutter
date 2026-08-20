import 'package:pinput/pinput.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXPinputPwdWidget extends StatefulWidget {
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanage;
  final bool obscureText;
  final Color? borderColor;
  final TextEditingController? pinController;
  const MSXPinputPwdWidget(this.pinController,{Key? key, this.onCompleted,this.onChanage,this.borderColor,this.obscureText=false}) : super(key: key);

  @override
  State<MSXPinputPwdWidget> createState() => MSX_PinputPwdWidgetState();
}

class MSX_PinputPwdWidgetState extends State<MSXPinputPwdWidget> {
  final focusNode = FocusNode();
  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
  }

  void cleanAllCode() {
    setState(() {
      widget.pinController?.clear();
    });
  }

  void pasteFromButton(String pasteContent) {
    setState(() {
      widget.pinController?.setText(pasteContent);
    });
  }

  @override
  Widget build(BuildContext context) {

    final defaultPinTheme = PinTheme(
      // width: (MediaQuery.of(context).size.width - 110) / 6,
      width: 48,
      height: 48,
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
                controller: widget.pinController,
                focusNode: focusNode,
                useNativeKeyboard: false,
                showCursor: true,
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
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: context.cvColors().bgSecond),
                    color: context.cvColors().bgSecond,
                  ),
                ),
                focusedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: widget.borderColor??context.cvColors().textFirst),
                    color: context.cvColors().bgSecond,
                  ),
                ),
                submittedPinTheme: defaultPinTheme.copyWith(
                  decoration: defaultPinTheme.decoration!.copyWith(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color:widget.borderColor?? context.cvColors().textFirst),
                    color: context.cvColors().bgSecond,
                  ),
                )),
          ),
        ],
      ),
    );
  }
}
