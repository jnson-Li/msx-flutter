import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_measure_size.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';

import '../../../msx_common/msx_textfield_widget.dart';

/// 显示更多金额弹框
void showP2pAmountWidget(
    {required BuildContext context,
    String? currentFait,
    required ValueChanged<String?> amountValueChanged,
    required ValueChanged<double> onRealHeightChange,
    required MSXP2pSide p2pSide}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      enableDrag: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(MSXUIConstants.px_20),
        ),
      ),
      builder: (context) {
        return MSXAmountScreen(
          currentFait: currentFait,
          // controller: controller,
          amountValueChanged: amountValueChanged,
          p2pSide: p2pSide,
          onRealHeightChange: onRealHeightChange,
        );
      });
}

class MSXAmountScreen extends StatefulWidget {
  const MSXAmountScreen(
      {super.key,
      this.currentFait,
      // required this.controller,
      required this.amountValueChanged,
      required this.onRealHeightChange,
      required this.p2pSide});

  // final TextEditingController controller;
  final String? currentFait;

  final ValueChanged<String?> amountValueChanged;

  final ValueChanged<double> onRealHeightChange;

  final MSXP2pSide p2pSide;

  @override
  State<MSXAmountScreen> createState() => MSX_AmountScreenState();
}

class MSX_AmountScreenState extends State<MSXAmountScreen> {
  String? _initAmountValue;

  late TextEditingController _controller;
  late FocusNode _focusNode;
  Color? _borderColor;

  @override
  void initState() {
    super.initState();
    _initAmountValue = MSXP2pTemporaryVariables().amountScreenValue;
    _controller = TextEditingController();
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() {
        if (_focusNode.hasFocus) {
          _borderColor = context.cvColors().textFirst;
        } else {
          _borderColor = null;
        }
      });
    });
    // _controller.addListener(() {
    //   // _manualNotifier.updateState(_manualState.copyWith(gridCount: _qtyController.text.decimal));
    //   // widget.amountValueChanged.call(_controller.text);
    // });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _getAmountScreen();
  }

  Widget _getAmountScreen() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
                MSXUIConstants.px_20,
                0,
                MSXUIConstants.px_20,
                MediaQuery.of(context).viewInsets.bottom + 30),
            child: MSXMeasureSize(
              onChange: (size) {
                if (size != null) {
                  widget.onRealHeightChange.call(size.height);
                }
              },
              child: Column(
                children: [
                  MSXCommonDialogHeaderWidget(
                    title: widget.p2pSide == MSXP2pSide.buy
                        ? context.l10n().would_like_buy
                        : context.l10n().would_like_sell,
                  ),
                  const SizedBox(
                    height: MSXUIConstants.px_20,
                  ),
                  MSXTextFieldWidget(
                    height: MSXUIConstants.px_48,
                    backgroundColor: context.cvColors().bgSecond,
                    border:
                        Border.all(color: _borderColor ?? Colors.transparent),
                    controller: _controller,
                    focusNode: _focusNode,
                    showKeyboardActions: false,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    // onChanged: (value) {},
                    keyboardType: TextInputType.number,
                    text: _initAmountValue ?? '',
                    hintText: widget.p2pSide == MSXP2pSide.buy
                        ? context.l10n().input_buy_money
                        : context.l10n().input_sell_money,
                    suffixIcon: Text(
                      widget.currentFait ?? '',
                      style: context.font16().copyWith(
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst),
                    ),
                  ),
                  const SizedBox(
                    height: 40,
                  ),
                  Row(
                    children: [
                      Expanded(
                          child: InkWell(
                        onTap: () {
                          _controller.clear();
                          widget.amountValueChanged.call(_controller.text);
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          height: MSXUIConstants.px_48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgSecond,
                              borderRadius:
                                  BorderRadius.circular(MSXUIConstants.px_24)),
                          child: Text(
                            context.l10n().reset,
                            style: context.font16().copyWith(
                                fontWeight: FontWeight.w500,
                                color: context.cvColors().textFirst),
                          ),
                        ),
                      )),
                      const SizedBox(
                        width: 13,
                      ),
                      Expanded(
                          child: InkWell(
                        onTap: () {
                          widget.amountValueChanged.call(_controller.text);
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          height: MSXUIConstants.px_48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: context.cvColors().main,
                              borderRadius:
                                  BorderRadius.circular(MSXUIConstants.px_24)),
                          child: Text(
                            context.l10n().jc_sure,
                            style: context.font16().copyWith(
                                color: context.cvColors().textFirstWhiteBlack,
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                      ))
                    ],
                  ),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }
}
