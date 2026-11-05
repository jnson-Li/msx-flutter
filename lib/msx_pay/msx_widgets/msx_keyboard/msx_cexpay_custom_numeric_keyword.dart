import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_common/msx_cexpay_commons.dart';

class MSXPayCustomNumericKeyword extends StatelessWidget {
  final Function(String)? onKeyPressed;
  final Function(String)? onChanged;
  final Color? backgroundColor;
  final Color? buttonColor;
  final Color? textColor;
  final String? keyboardType;
  final TextEditingController? controller;

  const MSXPayCustomNumericKeyword(
    this.controller, {
    super.key,
   this.onKeyPressed,
    this.onChanged,
    this.backgroundColor,
    this.buttonColor,
    this.textColor,
    this.keyboardType = JYPAY_KEYBOARD_NUMBER,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow(['1', '2', '3']),
        _buildRow(['4', '5', '6']),
        _buildRow(['7', '8', '9']),
        _buildRow([
          keyboardType == JYPAY_KEYBOARD_NUMBER ? '.' : '',
          '0',
          MSX_PAY_KEYWORD_DEL
        ]),
      ],
    );
  }

  Widget _buildRow(List<String> keys) {
    return Row(
      children: keys.map((key) {
        return Expanded(
          child: _buildKey(key),
        );
      }).toList(),
    );
  }

  Widget _buildKey(String key) {
    if (key == MSX_PAY_KEYWORD_DEL) {
      return MSX_KeyButton(
        label: MSX_PAY_KEYWORD_DEL,
        icon: MsximageAsset.assetSvgMsxJupaySoftwareDel,
        onPressed: () => _handlerDelText(key),
        buttonColor: buttonColor,
        textColor: textColor,
      );
    } else {
      return MSX_KeyButton(
        label: key,
        onPressed: () => _handlerInputText(key),
        buttonColor: buttonColor,
        textColor: textColor,
      );
    }
  }

  /**
   * 处理删除文本
   */
  void _handlerDelText(String key) {
    if (Platform.isIOS) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    String code = controller?.text??'';
    try {
      if (code.isNotNullOrEmpty) {
        code = code.substring(0, code.length - 1);
      }
      ///没有内容忽略
      else {}
    } catch (e) {}
    controller?.text = code;
    if(onKeyPressed!=null)
      onKeyPressed!(key);
    if(onChanged!=null)
    onChanged!(code);
  }

  void _handlerInputText(String key) {
    if (Platform.isIOS) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    String code = controller?.text??'';
    ///目前只有数字类型和密码类型
    if (keyboardType == JYPAY_KEYBOARD_NUMBER) {
      ///数字类型不包含.才能拼接
      if (key == '.') {
        if (!code.contains('.')) {
          code = '${code}${key}';
        }
      }
      /// 输入非.
      else {
        code='${code}${key}';
      }
    }else{
      ///密码类型长度不能大于6位
      if(code.length>=6){
        return;
      }else{
        code='${code}${key}';
      }
    }
    controller?.text = code;
    if(onKeyPressed!=null)
      onKeyPressed!(key);
    if(onChanged!=null)
      onChanged!(code);

  }
}


class MSX_KeyButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final String? icon;
  final Color? buttonColor;
  final Color? textColor;

  const MSX_KeyButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.buttonColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MSXUIConstants.px_52,
      child: Material(
        color:context.cvColors().bgFirst,
        child: InkWell(
          onTap: onPressed,
          splashColor: context.cvColors().layerCard,
          // 可选：去掉水波纹
          highlightColor: context.cvColors().layerCard,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
            ),
            height: MSXUIConstants.px_52,
            alignment: Alignment.center,
            child: icon.isNotNullOrEmpty
                ? SvgPicture.asset(
                    context.assetNoDark(
                      icon ?? '',
                    ),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcATop))
                : Text(
                    label,
                    style: context.cvColors().textFirst.s24W600,
                  ),
          ),
        ),
      ),
    );
  }
}
