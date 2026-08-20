import 'dart:async';

import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_third_pay/msx_controller/msx_notity_event_controller.dart';
import 'package:msx/msx_pay/msx_third_pay/msx_model/msx_third_pay_model.dart';

typedef ThirdPayInputCallBack = Function();
typedef ThirdPayInputCanTradeCallBack = Function(bool can);

class MSXThirdPayInputBg extends StatefulWidget {
  final MSXThirdPayTradeType type;

  final MSXPayFiatModel? model;
  final MSXPayCryptosModel? coin;

  final TextEditingController controller;
  final FocusNode focusNode;
  final int? maxPrecision;
  MSXPayLimitModel? limit;

  final ThirdPayInputCallBack? callBack;
  final ThirdPayInputCanTradeCallBack? tradeCallBack;

  final String? balance;
  final MSXNotityEventController? notityEventController;

  MSXThirdPayInputBg(
      {super.key,
      this.model,
      this.coin,
      required this.controller,
      required this.focusNode,
      this.maxPrecision,
      this.limit,
      this.callBack,
      this.tradeCallBack,
      this.balance,
      required this.type,
      this.notityEventController});

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayInputBg();
  }
}

class MSX_ThirdPayInputBg extends State<MSXThirdPayInputBg> {
  bool shoError = false;
  Color? textColor;
  Timer? _debounceTimer;
  late Duration _debounceDuration;

  @override
  void initState() {
    super.initState();
    _debounceDuration = const Duration(seconds: 1);
    widget.focusNode.addListener((){
      setState(() {

      });
    });
    if (widget.notityEventController != null) {
      widget.notityEventController?.addListener(() {
        widget.limit = widget.notityEventController?.limit;
        judgePayLimit(widget.controller.text);
      });
    }
  }

  void _onTextChange(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, () {
      judgePayLimit(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    // judgePayLimit(widget.controller.text);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
            widget.type == MSXThirdPayTradeType.buy
                ? context.l10n().third_pay_purchase
                : context.l10n().i_want_sell,
            style: context.cvColors().textFirst.s14W400),
        const SizedBox(
          height: 4,
        ),
        Container(
          padding: const EdgeInsets.only(left: MSXUIConstants.px_12, right: MSXUIConstants.px_12),
          height: 46,
          decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              border: Border.all(
                width: 1,
                color: widget.focusNode.hasFocus?context.cvColors().textFirst:shoError
                    ? context.cvColors().negative
                    : context.cvColors().bgSecond,
              ),
              borderRadius: const BorderRadius.all(Radius.circular(8))),
          child: Row(
            children: [
              Expanded(
                  child: TextField(
                style: context.cvColors().textFirst.s14W500,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: context.l10n().third_pay_input_amount,
                    hintStyle: TextStyle(
                        color: context.cvColors().textIconCommonQuaternary,
                        fontSize: 14)),
                controller: widget.controller,
                focusNode: widget.focusNode,


                inputFormatters: [
                  MSXNumberTextInputFormatter(
                      decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                      decimalDigits: widget.maxPrecision,
                      groupSeparator: MSXAppInfoManager().groupSeparator()),
                ],
                onSubmitted: (value) {
                  widget.focusNode.unfocus();
                },
                onChanged: (value) {
                  _onTextChange(value);
                },
              )),
              InkWell(
                onTap: () {
                  if (widget.callBack != null) {
                    widget.callBack!();
                  }
                },
                child: Row(
                  children: [
                    getAllButton(),
                    // Container(
                    //   width: MSXUIConstants.px_0_5,
                    //   height: 22.0,
                    //   color: context.cvColors().divideFirstLine,
                    // ),
                    const SizedBox(
                      width: 10,
                    ),
                    getLogContent(),
                    const SizedBox(
                      width: 6,
                    ),
                    Text(
                      getName(),
                      style: context.cvColors().textFirst.s14W500,
                    ),
                    const SizedBox(
                      width: 6,
                    ),
                    SvgPicture.asset(
                        context.assetNoDark(
                            MsximageAsset.assetSvgMsxThirdIconBuyCoinDropDown),
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst, BlendMode.srcIn)),
                  ],
                ),
              ),
            ],
          ),
        ),
        showErrorContent(),
      ],
    );
  }

  void judgePayLimit(String value) {
    double dValue = value.reverseFormat() ?? 0;
    //购买判断限制
    if (value.isNotEmpty) {
      if (widget.limit != null) {
        double? minAmount = widget.limit!.minAmount?.toDouble();
        double? maxAmount = widget.limit!.maxAmount?.toDouble();

        if (minAmount != null && maxAmount != null) {
          if (dValue < minAmount || dValue > maxAmount) {
            setState(() {
              shoError = true;
              textColor = context.cvColors().negative;
              if (widget.tradeCallBack != null) {
                widget.tradeCallBack!(!shoError);
              }
            });
          } else {
            setState(() {
              shoError = false;
              textColor = context.cvColors().textFirst;
              if (widget.tradeCallBack != null) {
                widget.tradeCallBack!(!shoError);
              }
            });
          }
        } else if (minAmount != null && maxAmount == null) {
          if (dValue < minAmount) {
            setState(() {
              shoError = true;
              textColor = context.cvColors().negative;
              if (widget.tradeCallBack != null) {
                widget.tradeCallBack!(!shoError);
              }
            });
          } else {
            setState(() {
              shoError = false;
              textColor = context.cvColors().textFirst;
              if (widget.tradeCallBack != null) {
                widget.tradeCallBack!(!shoError);
              }
            });
          }
        } else if (minAmount == null && maxAmount != null) {
          if (dValue > maxAmount) {
            setState(() {
              shoError = true;
              textColor = context.cvColors().negative;
              if (widget.tradeCallBack != null) {
                widget.tradeCallBack!(!shoError);
              }
            });
          } else {
            setState(() {
              shoError = false;
              textColor = context.cvColors().textFirst;
              if (widget.tradeCallBack != null) {
                widget.tradeCallBack!(!shoError);
              }
            });
          }
        }
      }
    }
  }

  ///
  Widget getAllButton() {
    if (widget.type == MSXThirdPayTradeType.buy) {
      return const SizedBox(
        width: 0,
        height: 0,
      );
    } else {
      return InkWell(
        onTap: () {
          widget.controller.text = (widget.balance ?? '')
                  .toDecimalString(scale: widget.maxPrecision ?? 8) ??
              '';
          judgePayLimit(widget.controller.text);
        },
        child: Container(
          // color: context.cvColors().red,
          padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
          child: Text(
            context.l10n().maximum,
            style: context.h2().copyWith(
                color: context.cvColors().main,
                fontWeight: MSXFontWeightXT.regular),
          ),
        ),
      );
    }
  }

  ///法币和数字货币icon widget
  Widget getLogContent() {
    if (widget.type == MSXThirdPayTradeType.buy) {
      return Container(
        width: 18,
        height: 18,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: getFiatColor(),
            borderRadius: const BorderRadius.all(Radius.circular(10))),
        child: Text(
          textAlign: TextAlign.center,
          widget.model?.symbol ?? "",
          style: context.cvColors().white.s14W500,
          textHeightBehavior: const TextHeightBehavior(
            applyHeightToFirstAscent: false,
            applyHeightToLastDescent: false,
          ),
        ),
      );
    } else {
      String imgUrl = widget.coin?.imgUrl ?? '';
      return SizedBox(
        width: 20,
        height: 20,
        child: MSXJCNetWorkImage(
          imgUrl,
          placeholderWidget: Container(
            width: 20,
            height: 20,
            color: context.cvColors().inputBackground,
          ),
          isCircle: true,
        ),
      );
    }
  }

  String getName() {
    if (widget.type == MSXThirdPayTradeType.buy) {
      return widget.model?.fiat ?? "";
    } else {
      return widget.coin?.crypto ?? "";
    }
  }

  Widget showErrorContent() {
    if (widget.type == MSXThirdPayTradeType.buy) {
      if (widget.limit != null && widget.model != null) {
        String fiatSymbol = widget.model!.fiat ?? '';
        String errorText = getErrorText(fiatSymbol);

        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            errorText,
            style: context.h6().copyWith(
                color: shoError
                    ? context.cvColors().red
                    : context.cvColors().textSecond,
                fontWeight: MSXFontWeightXT.regular),
          ),
        );
      } else {
        return const SizedBox(
          height: 0,
          width: 0,
        );
      }
    } else {
      if (shoError) {
        if (widget.limit != null && widget.coin != null) {
          String cryptoSymbol = widget.coin?.crypto ?? '';
          String errorText = getErrorText(cryptoSymbol);
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              errorText,
              style: context.h6().copyWith(
                  color: context.cvColors().red,
                  fontWeight: MSXFontWeightXT.regular),
            ),
          );
        } else {
          return const SizedBox(
            width: 0,
            height: 0,
          );
        }
      } else {
        return const SizedBox(
          width: 0,
          height: 0,
        );
      }
    }
  }

  /**
   * 生成错误提示
   */
  String getErrorText(String symbol) {
    String errorText = "";
    if (widget.limit!.minAmount != null && widget.limit!.maxAmount != null) {
      String minAmout = widget.limit!.minAmount?.toDecimalString() ?? '';
      String maxAmout = widget.limit!.maxAmount?.toDecimalString() ?? '';

      errorText =
          '${context.l10n().third_pay_min_amount}: $minAmout$symbol ${context.l10n().third_pay_max_amount}: $maxAmout$symbol';
    } else if (widget.limit!.minAmount == null &&
        widget.limit!.maxAmount != null) {
      String maxAmout =
          widget.limit!.maxAmount?.toString().toDecimalString() ?? '';
      errorText =
          '${context.l10n().third_pay_min_amount}: ${context.l10n().third_pay_limit} ${context.l10n().third_pay_limit}: $maxAmout$symbol';
    } else if (widget.limit!.minAmount != null &&
        widget.limit!.maxAmount == null) {
      String minAmout = widget.limit!.minAmount?.toDecimalString() ?? '';

      errorText =
          '${context.l10n().third_pay_min_amount}: $minAmout$symbol ${context.l10n().third_pay_max_amount}: ${context.l10n().third_pay_limit}';
    }
    return errorText;
  }

  Color getFiatColor() {
    String colorCode = widget.model?.colorCode ?? "";

    if (colorCode.isEmpty) {
      return context.cvColors().inputBackground;
    }

    return MSXColorExt.fromHex(colorCode);
  }
}
