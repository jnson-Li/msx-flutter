import 'package:auto_size_text_field/auto_size_text_field.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_home_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_swap_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_common_token_and_chain_icon_widget.dart';
import 'package:get/get.dart';

class MSXSwapTokenView extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;

  final String title;
  final SwapTokenModel token;
  final int chainId;
  final int decimal;
  final bool enabled;
  final void Function()? onTap;
  final void Function()? clickInput;

  const MSXSwapTokenView({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.title,
    required this.token,
    required this.chainId,
    required this.decimal,
    this.enabled = true,
    this.onTap,
    this.clickInput,
  });

  @override
  State<MSXSwapTokenView> createState() => MSX_SwapTokenViewState();
}

class MSX_SwapTokenViewState extends State<MSXSwapTokenView> {
  @override
  Widget build(BuildContext context) {
    final chainInfo = MSXWeb3SwapService.ins.getChainInfo(widget.chainId);
    final controller = Get.find<MSXWeb3SwapHomeController>();
    return Container(
      padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 24),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: context.cvColors().borderSubtle,
          )),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.title,
                style: context.cvColors().textSecond.s12W400,
              ),
              SizedBox(
                height: 16,
              ),
              InkWell(
                onTap: widget.onTap,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MSXWeb3CommonTokenAndChainIconWidget(
                      tokenLogUrl: widget.token.logoUrl,
                      chainLogVisible:true,
                      chainLogUrl: chainInfo?.icon,
                    ),
                    SizedBox(
                      width: 8,
                    ),
                    Text(
                      widget.token.symbol ?? '',
                      style: context.cvColors().textFirst.s20W600,
                    ),
                    SizedBox(
                      width: 4,
                    ),
                    SvgPicture.asset(
                      width: 10,
                      height: 6,
                      context.asset(
                        MsximageAsset.assetSvgMsxWeb3SwapBottomArrow,
                        noDark: true,
                      ),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst, BlendMode.srcIn),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(
            width: 10,
          ),
          Obx(
            () => Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    widget.enabled
                        ? MSXSwapTextField(
                            enabled: widget.enabled,
                            controller: widget.controller,
                            focusNode: widget.focusNode,
                            decimal: widget
                                .decimal, //widget.token.decimals?.toInt() ?? 18,
                          )
                        : InkWell(
                            onTap: widget.clickInput,
                            child: MSXSwapTextField(
                              enabled: widget.enabled,
                              controller: widget.controller,
                              focusNode: widget.focusNode,
                              decimal: widget
                                  .decimal, //widget.token.decimals?.toInt() ?? 18,
                            ),
                          ),
                    if (controller.isClickMaxAndCalEstimateGas.value)
                      Align(
                        alignment: Alignment(0.9, 0),
                        child: SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.0,
                            color: context.cvColors().main,
                          ),
                        ),
                      )
                  ],
                ),
                if (getTotalPrice() != null)
                  Text(
                    getTotalPrice() ?? '0',
                    style: context.cvColors().textThird.s12W400,
                  )
              ],
            )),
          ),
        ],
      ),
    );
  }

  String? getTotalPrice() {
    final controller = Get.find<MSXWeb3SwapHomeController>();
    if (Decimal.parse(controller.toToken.value.price ?? '0.00') ==
            Decimal.zero ||
        Decimal.parse(widget.token.price ?? '0.00') == Decimal.zero) {
      return null;
    }
    if (widget.controller.text.isEmpty) {
      return '\$0.00';
    }
    var amount = widget.controller.text;
    if (amount.isEmpty) {
      amount = '0.00';
    }
    final priceDecimal = Decimal.parse(widget.token.price ?? '0.00');
    final amountDecimal = Decimal.parse(amount);
    return "\$${(priceDecimal * amountDecimal).toStringAsFixed(2)}";
  }
}

class MSXSwapTextField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final int decimal;
  final bool enabled;

  const MSXSwapTextField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.decimal,
    this.enabled = true,
  });

  @override
  State<MSXSwapTextField> createState() => MSX_SwapTextFieldState();
}

class MSX_SwapTextFieldState extends State<MSXSwapTextField> {
  final ValueNotifier<Decimal> _showUsd = ValueNotifier(Decimal.zero);
  bool _isFormatting = false;
  String _lastValidText = '';

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(textChanged);
    _lastValidText = widget.controller.text;
  }

  @override
  void didUpdateWidget(covariant MSXSwapTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      oldWidget.controller.removeListener(textChanged);
      widget.controller.addListener(textChanged);
      _lastValidText = widget.controller.text;
    }

    // 当decimal变化时，重新格式化当前输入
    if (widget.decimal != oldWidget.decimal) {
      final currentText = widget.controller.text;
      if (currentText.isNotEmpty) {
        _formatTextOnDecimalChange(currentText);
      }
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(textChanged);
    super.dispose();
  }

  void textChanged() {
    if (_isFormatting) return;

    final text = widget.controller.text;
    _showUsd.value = Decimal.tryParse(text) ?? Decimal.zero;

    // 格式化输入文本
    _formatText(text);
  }

  void _formatText(String text) {
    if (_isFormatting || text.isEmpty) return;

    _isFormatting = true;

    // 检查decimal限制
    final dotIndex = text.indexOf('.');
    if (dotIndex != -1) {
      final decimalPart = text.substring(dotIndex + 1);
      if (decimalPart.length > widget.decimal) {
        // 超过decimal限制，恢复到最后一个有效值
        widget.controller.text = _lastValidText;
        widget.controller.selection =
            TextSelection.collapsed(offset: _lastValidText.length);
        _isFormatting = false;
        return;
      }
    }

    // 应用其他格式化规则
    String value = text;
    if (value.contains(',')) {
      value = value.replaceFirst(',', '.');
    }

    // 处理以点开头的情况
    if (value.startsWith('.')) {
      value = '0$value';
    }

    // 处理前导零
    final RegExp regValid = RegExp(r'^0\d+\.?\d*$');
    if (regValid.hasMatch(value)) {
      value = value.replaceFirst('0', '');
    }

    // 验证最终格式
    final RegExp finalReg = RegExp(r'^\d*\.?\d*$');
    if (!finalReg.hasMatch(value)) {
      // 格式不正确，恢复到最后一个有效值
      widget.controller.text = _lastValidText;
      widget.controller.selection =
          TextSelection.collapsed(offset: _lastValidText.length);
      _isFormatting = false;
      return;
    }

    // 格式化成功，更新文本和保存有效值
    if (value != text) {
      widget.controller.text = value;
      widget.controller.selection =
          TextSelection.collapsed(offset: value.length);
    }

    _lastValidText = value;
    _isFormatting = false;
  }

  void _formatTextOnDecimalChange(String text) {
    if (text.isEmpty) return;

    _isFormatting = true;

    // 检查decimal限制，如果超过则截断
    final dotIndex = text.indexOf('.');
    String newText = text;
    if (dotIndex != -1) {
      final decimalPart = text.substring(dotIndex + 1);
      if (decimalPart.length > widget.decimal) {
        // 截断小数部分
        newText = text.substring(0, dotIndex + 1 + widget.decimal);
      }
    }

    if (newText != text) {
      widget.controller.text = newText;
      widget.controller.selection =
          TextSelection.collapsed(offset: newText.length);
    }

    _lastValidText = newText;
    _isFormatting = false;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AutoSizeTextField(
          autofocus: false,
          enabled: widget.enabled,
          controller: widget.controller,
          focusNode: widget.focusNode,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [MSXKeyboardInputFormatter(decimal: widget.decimal)],
          textAlign: TextAlign.end,
          style: context
              .font26()
              .semiBold()
              .copyWith(color: context.cvColors().textFirst),
          cursorColor: context.cvColors().main,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.zero,
            hintStyle: context
                .font26()
                .semiBold()
                .copyWith(color: context.cvColors().textFirst),
            hintText: "0.00",
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ],
    );
  }
}

class MSXKeyboardInputFormatter extends TextInputFormatter {
  final int? decimal;

  MSXKeyboardInputFormatter({this.decimal});

  late final RegExp reg = decimal == null
      ? RegExp(r'^\d*\.?\d*$')
      : RegExp(r'^\d*\.?\d{0,' '$decimal' r'}$');
  final RegExp _regValid = RegExp(r'^0\d+.?\d*$');

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    String value = newValue.text;
    if (value.contains(',')) {
      value = value.replaceFirst(',', '.');
    }
    int selectionIndex = newValue.selection.end;
    if (value == '.') {
      value = '0.';
      selectionIndex++;
    } else if (_regValid.hasMatch(value)) {
      value = value.replaceFirst('0', '');
      selectionIndex--;
    } else if (!reg.hasMatch(value)) {
      value = oldValue.text;
      selectionIndex = oldValue.selection.end;
    }
    if (value.startsWith('.')) {
      value = '0$value';
      selectionIndex++;
    }
    return TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: selectionIndex),
    );
  }
}
