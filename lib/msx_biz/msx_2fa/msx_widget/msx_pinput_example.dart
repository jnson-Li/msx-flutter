import 'package:pinput/pinput.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXPinputExample extends StatefulWidget {
  final ValueChanged<String>? onCompleted;
  final ValueChanged<String>? onChanage;
  final bool obscureText;
  final Color? borderColor;
  final Color? backgroundColor;
  final Color? errorColor;
  final bool highlightFilled;
  const MSXPinputExample({Key? key, this.onCompleted,this.onChanage,this.borderColor,this.backgroundColor,this.errorColor,this.obscureText=false,this.highlightFilled=true}) : super(key: key);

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


    // 按实际容器宽度分配六个输入框的单项宽度与间隔，自适应两端完全对齐。
    return LayoutBuilder(builder: (context, constraints) {
      final availableWidth = constraints.maxWidth.isFinite
          ? constraints.maxWidth
          : 358.0;
      final itemWidth = (availableWidth / 6).clamp(0.0, 48.0);
      final separatorWidth = availableWidth > itemWidth * 6
          ? (availableWidth - itemWidth * 6) / 5
          : 0.0;

      final defaultPinTheme = PinTheme(
        width: itemWidth,
        height: 56,
        textStyle: const TextStyle(
          fontSize: 22,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: widget.errorColor ?? context.cvColors().bgSecond),
          color: widget.backgroundColor ?? context.cvColors().bgSecond,
        ),
      );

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
                  obscureText: widget.obscureText,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  androidSmsAutofillMethod:
                      AndroidSmsAutofillMethod.smsUserConsentApi,
                  listenForMultipleSmsOnAndroid: true,
                  separatorBuilder: (index) =>
                      SizedBox(width: separatorWidth),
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
                  defaultPinTheme: defaultPinTheme,
                  focusedPinTheme: defaultPinTheme.copyWith(
                    decoration: defaultPinTheme.decoration!.copyWith(
                      border: Border.all(
                          color: widget.errorColor ?? context.cvColors().textFirst),
                    ),
                  ),
                  submittedPinTheme: defaultPinTheme.copyWith(
                    decoration: defaultPinTheme.decoration!.copyWith(
                      border: Border.all(
                          color: (widget.errorColor ??
                              (widget.highlightFilled
                                  ? context.cvColors().textFirst
                                  : widget.backgroundColor ?? context.cvColors().bgSecond))),
                    ),
                  )),
            ),
          ],
        ),
      );
    });
  }
}
