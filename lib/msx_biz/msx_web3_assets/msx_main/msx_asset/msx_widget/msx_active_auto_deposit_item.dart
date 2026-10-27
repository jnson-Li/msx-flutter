import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_common_dialog_widget.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_model/auto_deposit_model.dart';
import 'package:msx/msx_biz/msx_web3_assets/msx_main/msx_asset/msx_widget/msx_common2_dialog_widget.dart';


class MSXActiveAutoDepositItem extends StatefulWidget {
  const MSXActiveAutoDepositItem({super.key,
    required this.model,
    required this.amountCallback,
    required this.timeCallback,
    required this.switchCallback});


  final AutoDepositList model;
  final Future<bool> Function(int, String, int) amountCallback;
  final Future<bool> Function(int, String, int) timeCallback;
  final Future<bool> Function(int,bool) switchCallback;

  @override
  State<MSXActiveAutoDepositItem> createState() => MSX_ActiveAutoDepositItemState();
}

class MSX_ActiveAutoDepositItemState extends State<MSXActiveAutoDepositItem> {
  bool isEditAmount = false;
  bool isEditTime = false;

  FocusNode _amountFocusNode = FocusNode();
  TextEditingController _amountController = TextEditingController();
  String _amountDisplayText = "--"; // 显示用的文本

  FocusNode _timeFocusNode = FocusNode();
  TextEditingController _timeController = TextEditingController();
  String _timeDisplayText = "--"; // 显示用的文本

  bool isItemOpen = true;
  int _itemId = 0;
  int _itemCurrencyId = 0;

  @override
  void initState() {
    super.initState();
    _initializeFromModel(widget.model);
    _amountFocusNode.addListener(_onAmountFocusChange);
    _timeFocusNode.addListener(_onTimeFocusChange);
  }

  @override
  void didUpdateWidget(MSXActiveAutoDepositItem oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.model != widget.model) {
      _initializeFromModel(widget.model);
    }
  }


  void _initializeFromModel(AutoDepositList model) {
    _itemId = model.id ?? 0;
    _itemCurrencyId = model.currencyId ?? 0;
    _amountDisplayText = model.minTransferAmount.toString();
    _timeDisplayText = model.fundIdleTime.toString();
    isItemOpen = model.state == 1;

    if (isEditAmount) {
      _amountController.text = _amountDisplayText;
    }
    if (isEditTime) {
      _timeController.text = _timeDisplayText;
    }
  }

  @override
  void dispose() {
    _amountFocusNode.removeListener(_onAmountFocusChange);
    _timeFocusNode.removeListener(_onTimeFocusChange);
    _amountFocusNode.dispose();
    _amountController.dispose();
    _timeFocusNode.dispose();
    _timeController.dispose();
    super.dispose();
  }

  // 处理焦点变化
  void _onAmountFocusChange() {
    if (!_amountFocusNode.hasFocus && isEditAmount) {
      // 失去焦点时取消编辑，恢复原值
      setState(() {
        isEditAmount = false;
        _amountController.text = _amountDisplayText;
      });
    }
  }

  void _onTimeFocusChange() {
    if (!_timeFocusNode.hasFocus && isEditTime) {
      // 失去焦点时取消编辑，恢复原值
      setState(() {
        isEditTime = false;
        _timeController.text = _timeDisplayText;
      });
    }
  }

  void _completeAmountEdit() {
    String newValue = _amountController.text;
    if (newValue.isNotEmpty) {
      // 先不更新显示文本，等待回调成功后再更新
      _saveAmountValue(newValue);
    } else {
      _amountFocusNode.unfocus();
    }

  }

  void _completeTimeEdit() {
    String newValue = _timeController.text;
    if (newValue.isNotEmpty) {
      _saveTimeValue(newValue);
    } else {
      _timeFocusNode.unfocus();
    }
  }

  void _saveAmountValue(String value) async{

    // 如果开关关闭，不允许保存
    if (!isItemOpen) {
      setState(() {
        isEditAmount = false;
        _amountController.text = _amountDisplayText;
      });
      _amountFocusNode.unfocus();
      return;
    }

    final inputAmount = double.tryParse(value);
    final minAmount = widget.model.minAutoDepositAmount ;//自动存入最小金额

    if(minAmount == null){
      XCMToast.error("${context.l10n().network_error_and_retry}");
      return;
    }

    if (inputAmount != null && inputAmount < minAmount) {

      XCMToast.error("${context.l10n().safety_wallet_amount_min_limit} $minAmount");
      setState(() {
        isEditAmount = false;
        _amountController.text = _amountDisplayText;
      });
      _amountFocusNode.unfocus();
      return;
    }


    bool success = await widget.amountCallback.call(
        _itemId,
        inputAmount.toString(),
        int.tryParse(_timeDisplayText) ?? widget.model.fundIdleTime ?? 24
    );

    if (success && mounted) {
      // 只有成功后才更新显示文本
      setState(() {
        _amountDisplayText = inputAmount.toString();
        isEditAmount = false;
      });
    } else {
      // 失败时恢复原值
      setState(() {
        isEditAmount = false;
        _amountController.text = _amountDisplayText;
      });
    }
    _amountFocusNode.unfocus();

  }

  void _saveTimeValue(String value) async{

    // 如果开关关闭，不允许保存
    if (!isItemOpen) {
      setState(() {
        isEditTime = false;
        _timeController.text = _timeDisplayText;
      });
      _timeFocusNode.unfocus();
      return;
    }

    final inputTime = int.tryParse(value);
    //
    // final minTime = widget.model.fundIdleTime;
    //
    // if (inputTime != null && minTime != null && inputTime < minTime) {
    //
    //   XCMToast.error("${context.l10n().safety_wallet_time_min_limit} $minTime${widget.model.fundIdleUnit}");
    //   setState(() {
    //     isEditTime = false;
    //     _timeController.text = _timeDisplayText;
    //   });
    //   _timeFocusNode.unfocus();
    //   return;
    // }


    if (inputTime == null) {
      setState(() {
        isEditTime = false;
        _timeController.text = _timeDisplayText;
      });
      _timeFocusNode.unfocus();
      return;
    }


    if (inputTime < 1 || inputTime > 24) {

      XCMToast.error("${context.l10n().safety_wallet_time_min_limit}");
      setState(() {
        isEditTime = false;
        _timeController.text = _timeDisplayText;
      });
      _timeFocusNode.unfocus();
      return;
    }

    bool success = await widget.timeCallback.call(
        _itemId,
        _amountDisplayText,
        inputTime ?? widget.model.fundIdleTime ?? 24
    );

    if (success && mounted) {
      // 只有成功后才更新显示文本
      setState(() {
        _timeDisplayText = inputTime.toString();
        isEditTime = false;
      });
    } else {
      // 失败时恢复原值
      setState(() {
        isEditTime = false;
        _timeController.text = _timeDisplayText;
      });
    }
    _timeFocusNode.unfocus();

  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Divider(
          height: 1,
          color: context.cvColors().borderSubtle,
        ),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  MSXRoundedNetworkImage(
                    context: context,
                    imageUrl: widget.model.icon,
                    width: 28,
                    height: 28,
                  ),
                  const SizedBox(
                    width: 8,
                  ),
                  Text(
                    widget.model.currency??"--",
                    style: context
                        .font16()
                        .copyWith(fontWeight: MSXUIConstants.fontWeight500),
                  ),
                  const Spacer(),
                  MSXJCSwitch(
                    onToggle: (isOpen) async {
                      bool success = await widget.switchCallback.call(_itemCurrencyId,isOpen);

                      if (success && mounted) {
                        // 只有成功后才更新开关状态
                        setState(() {
                          isItemOpen = isOpen;
                        });
                      }

                    },
                    value: isItemOpen,
                  )
                ],
              ),
              const SizedBox(
                height: 16,
              ),
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      _showAmountDialog();
                    },
                    child: Stack(
                      children: [
                        Text(
                          context.l10n().safety_wallet_min_transfer_amount,
                          style: context
                              .font14()
                              .copyWith(color: context.cvColors().textThird),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: -1,
                          child: CustomPaint(
                            painter: MSXDashedUnderlinePainter(
                              color: context.cvColors().textThird,
                              strokeWidth: 2,
                              dashWidth: 3,
                              dashSpace: 2,
                            ),
                            size: const Size(double.infinity, 1),
                          ),
                        )
                      ],
                    ),
                  ),
                  const Spacer(),
                  // 金额编辑区域
                  InkWell(
                    onTap: isItemOpen ? _toggleEditAmount : null,
                    child: AbsorbPointer(
                      absorbing: !isEditAmount || !isItemOpen, // 添加开关状态判断
                      child: isEditAmount && isItemOpen
                          ? Container(
                              color: context.cvColors().bgFirst,
                              child: editWidget(isTime: false),
                            )
                          : cantEditWidget(isTime: false),
                    ),
                  ),
                  const SizedBox(width: 4),
                  // 编辑图标
                  Visibility(
                    visible: !isEditAmount && isItemOpen,
                    child: InkWell(
                      onTap: isItemOpen ? _toggleEditAmount : null,
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxWalletsSafetywalletEditIcon,
                            noDark: true),
                        width: 14,
                        height: 14,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textThird,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  InkWell(
                    onTap: () {
                      _showTimeDialog();
                    },
                    child: Stack(
                      children: [
                        Text(
                          context.l10n().safety_wallet_idle_transfer_time,
                          style: context
                              .font14()
                              .copyWith(color: context.cvColors().textThird),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: -1,
                          child: CustomPaint(
                            painter: MSXDashedUnderlinePainter(
                              color: context.cvColors().textThird,
                              strokeWidth: 2,
                              dashWidth: 3,
                              dashSpace: 2,
                            ),
                            size: const Size(double.infinity, 1),
                          ),
                        )
                      ],
                    ),
                  ),
                  const Spacer(),
                  // 时间编辑区域
                  InkWell(
                    onTap: isItemOpen ? _toggleEditTime : null,
                    child: isEditTime && isItemOpen
                        ? Container(
                            color: context.cvColors().bgFirst,
                            child: editWidget(isTime: true),
                          )
                        : cantEditWidget(isTime: true),
                  ),
                  const SizedBox(width: 2),
                  // 编辑图标
                  Visibility(
                    visible: !isEditTime && isItemOpen,
                    child: InkWell(
                      onTap:  isItemOpen ? _toggleEditTime : null,
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxWalletsSafetywalletEditIcon,
                            noDark: true),
                        width: 14,
                        height: 14,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textThird,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        )
      ],
    );
  }

  Widget editWidget({required bool isTime}) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(MSXUIConstants.px_4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 28,
            alignment: Alignment.center,
            child: Text(
              '≥',
              style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
            ),
          ),
          const SizedBox(width: 4),
          isTime == false
              ? Container(
            height: 28,
            width: 80,
            alignment: Alignment.center,
            child: Align(
              alignment: Alignment.center,
              child: MSXCommonKeyBoardActionWidget(
                _amountFocusNode,
                TextField(
                  textInputAction: TextInputAction.done,
                  controller: _amountController,
                  focusNode: _amountFocusNode,
                  autofocus: isEditAmount,
                  keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
                  style: context.font14().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w700,
                  ),
                  inputFormatters: [
                    // 金额输入限制：整数最大6位，小数最大5位
                    MSX_AmountInputFormatter(
                        maxIntegerDigits: 6, maxDecimalDigits: 5),
                  ],
                  decoration: InputDecoration(
                    hintText: '0.00',
                    hintStyle: context.font12().copyWith(
                        color: context.cvColors().textDisable,
                        fontSize: 14
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(vertical: 5),
                    isDense: true,
                    isCollapsed: true,
                  ),
                  onSubmitted: (value) {
                    _completeAmountEdit();
                  },
                ),
                finishClickCallback: () {
                  _completeAmountEdit();
                },
              ),
            ),
          )
              : SizedBox(
                  width: 80,
                  height: 28,
                  child:Align(
                    alignment: Alignment.center,
                    child: MSXCommonKeyBoardActionWidget(
                      _timeFocusNode,
                      TextField(
                        textInputAction: TextInputAction.done,
                        controller: _timeController,
                        focusNode: _timeFocusNode,
                        autofocus: isEditTime,
                        keyboardType: TextInputType.number,
                        // 只允许整数输入
                        inputFormatters: [
                          MSX_TimeInputFormatter(),
                        ],
                        style: context.font14().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          hintText: '24',
                          hintStyle: context.font12().copyWith(
                              color: context.cvColors().textDisable,
                              fontSize: 14
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(vertical: 5),
                          isDense: true,
                          isCollapsed: true,
                        ),
                        onSubmitted: (value) {
                          _completeTimeEdit();
                        },
                      ),
                      finishClickCallback: () {
                        _completeTimeEdit();
                      },
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget cantEditWidget({required bool isTime}) {
    return Container(
      padding: const EdgeInsets.only(left: 8, top: 2, bottom: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '≥',
            style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
          ),
          const SizedBox(width: 4),
          if (!isTime)
            Text(
              _amountDisplayText,
              style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
            ),
          if (isTime)
            Text(
              "${_timeDisplayText}${widget.model.fundIdleUnit}",
              style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
            ),
        ],
      ),
    );
  }

  void _toggleEditAmount() {

    if (!isItemOpen) return;

    setState(() {
      isEditAmount = !isEditAmount;
      if (isEditAmount) {

        _amountController.text = _amountDisplayText;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _amountFocusNode.requestFocus();
          // 选中所有文本
          _amountController.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _amountController.text.length,
          );
        });
      } else {
        _amountFocusNode.unfocus();
      }
    });
  }

  void _toggleEditTime() {

    if (!isItemOpen) return;

    setState(() {
      isEditTime = !isEditTime;
      if (isEditTime) {

        _timeController.text = _timeDisplayText;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _timeFocusNode.requestFocus();

          _timeController.selection = TextSelection(
            baseOffset: 0,
            extentOffset: _timeController.text.length,
          );
        });
      } else {
        _timeFocusNode.unfocus();
      }
    });
  }

  void _showAmountDialog() {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXCommon2DialogWidget(
            widgets: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  width: double.infinity,
                  child: Text(
                    context.l10n().safety_wallet_min_transfer_amount_title,
                    style: context.font18().copyWith(fontWeight: MSXFontWeightXT.w600),
                  ),
                ),
                const SizedBox(
                  height: 24,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    context.l10n().safety_wallet_min_transfer_amount_content,
                    style: context.font14(),
                  ),
                ),
                const SizedBox(
                  height: 24,
                ),
              ],
            )
        ));
  }

  void _showTimeDialog() {
    MSXCommonDialogWidget.show(
        context: context,
        child: MSXCommon2DialogWidget(widgets:
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              width: double.infinity,
              child: Text(
                context.l10n().safety_wallet_idle_duration_title,
                style: context.font18().copyWith(fontWeight: MSXFontWeightXT.w600),
              ),
            ),
            const SizedBox(
              height: 24,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                context.l10n().safety_wallet_idle_duration_content,
                style: context.font14(),
              ),
            ),
            const SizedBox(
              height: 24,
            ),
          ],
        )));
  }
}

// 金额输入格式器：整数最大6位，小数最大5位
class MSX_AmountInputFormatter extends TextInputFormatter {
  final int maxIntegerDigits;
  final int maxDecimalDigits;

  MSX_AmountInputFormatter({
    required this.maxIntegerDigits,
    required this.maxDecimalDigits,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final regex = RegExp(r'^\d*\.?\d*$');
    if (!regex.hasMatch(newValue.text)) {
      return oldValue;
    }

    String processedText = newValue.text;

    if (processedText.startsWith('.')) {
      processedText = '0$processedText';
    }

    final parts = processedText.split('.');

    bool isInputtingDecimal =
        newValue.text.endsWith('.') && oldValue.text != newValue.text;

    if (!isInputtingDecimal && parts[0].isNotEmpty) {

      final integerValue = int.tryParse(parts[0]);
      if (integerValue != null) {
        parts[0] = integerValue.toString();
      }
    }

    if (parts.length > 1 && parts[1].isNotEmpty && !isInputtingDecimal) {

      String decimalPart = parts[1];
      while (decimalPart.isNotEmpty && decimalPart.endsWith('0')) {
        decimalPart = decimalPart.substring(0, decimalPart.length - 1);
      }
      parts[1] = decimalPart;
    }

    processedText = parts[0];
    if (parts.length > 1) {

      if (isInputtingDecimal || parts[1].isNotEmpty) {
        processedText += '.${parts[1]}';
      }
    }

    if (parts[0].length > maxIntegerDigits) {
      return oldValue;
    }

    if (parts.length > 1 && parts[1].length > maxDecimalDigits) {
      return oldValue;
    }

    if (processedText != newValue.text) {
      return TextEditingValue(
        text: processedText,
        selection: TextSelection.collapsed(offset: processedText.length),
      );
    }

    return newValue;
  }
}

// 整数随便输入
class MSX_TimeInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    // 只允许数字（整数）
    if (!RegExp(r'^\d*$').hasMatch(newValue.text)) {
      return oldValue;
    }

    return newValue;
  }
}

// // 时间输入格式器：只能输入1-24的整数
// class MSX_TimeInputFormatter extends TextInputFormatter {
//   final int min;
//   final int max;
//
//   MSX_TimeInputFormatter({
//     required this.min,
//     required this.max,
//   });
//
//   @override
//   TextEditingValue formatEditUpdate(
//     TextEditingValue oldValue,
//     TextEditingValue newValue,
//   ) {
//     if (newValue.text.isEmpty) {
//       return newValue;
//     }
//
//     // 只允许数字
//     if (!RegExp(r'^\d*$').hasMatch(newValue.text)) {
//       return oldValue;
//     }
//
//     // 检查数值范围
//     if (newValue.text.isNotEmpty) {
//       final value = int.tryParse(newValue.text);
//       if (value != null) {
//         if (value < min || value > max) {
//           return oldValue;
//         }
//       }
//     }
//     return newValue;
//   }
// }
