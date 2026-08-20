import 'package:auto_size_text/auto_size_text.dart';
import 'package:auto_size_text_field/auto_size_text_field.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_common/msx_color_ext.dart';
import 'package:msx/msx_pay/msx_savo/msx_controller/msx_cexpay_savo_deposit_controller.dart';
import 'package:msx/msx_pay/msx_savo/msx_model/msx_cexpay_savo_model.dart';

class MSXPayDepositInputBg extends StatefulWidget {
  const MSXPayDepositInputBg({
    super.key,
    required this.model,
    this.showHideIcon,
    this.onChange,
    this.controller,
    this.isIconUrl,
    this.focusNode,
    this.onTextChange,
    this.selectAll,
    this.hintContent,
    this.autofocus,
  });

  final MSXSavoModel? model;
  final bool? showHideIcon;
  final void Function()? onChange;
  final void Function(String)? onTextChange;
  final void Function(String)? selectAll;
  final bool? isIconUrl;
  final FocusNode? focusNode;
  final TextEditingController? controller;
  final String? hintContent;
  final bool? autofocus;

  @override
  State<StatefulWidget> createState() {
    return MSX_ThirdPayInputBg();
  }
}

class MSX_ThirdPayInputBg extends State<MSXPayDepositInputBg> {
  Color? textColor;

  FocusNode get focusNode => widget.focusNode ?? _focusNode;
  @override
  void initState() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.autofocus == true) {
        focusNode.requestFocus();
      }
    });
    super.initState();
  }

  void _onTextChange(String value) {
    widget.onTextChange?.call(value);
  }

  final FocusNode _focusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              widget.model?.title ?? '',
              style: context.cvColors().textSecond.s14W400,
            ),
            SizedBox(
              width: MSXUIConstants.px_4,
            ),
            Visibility(
                visible: widget.showHideIcon ?? false,
                child: InkWell(
                  onTap: () {
                    showCommonTipsBottomSheetDialog(context,
                        title: context.l10n().hint,
                        content: widget.hintContent ??
                            context.l10n().jupay_savo_deposit_hint);
                  },
                  child: SizedBox(
                    width: MSXUIConstants.px_16,
                    height: MSXUIConstants.px_16,
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsCommonTips),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn),
                    ),
                  ),
                ))
          ],
        ),
        const SizedBox(
          height: MSXUIConstants.px_8,
        ),
        InkWell(
          onTap: () {
            widget.onChange?.call();
          },
          child: Container(
            height: MSXUIConstants.px_52,
            child: Row(
              children: [
                Expanded(
                    child: Center(
                  child: AutoSizeTextField(
                    textAlignVertical: TextAlignVertical.center,
                    controller: widget.controller,
                    focusNode: focusNode,
                    readOnly: true,
                    showCursor: true,
                    maxLines: 1,
                    onTap: () {
                      focusNode.requestFocus();
                    },
                    cursorHeight: MSXUIConstants.px_40,
                    cursorColor: context.cvColors().main,
                    style: context
                        .cvColors()
                        .textFirst
                        .s14W500
                        .copyWith(fontSize: 44, height: 1.2),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        hintMaxLines: 1,
                        hint: AutoSizeText(
                          widget.model?.inputHint ?? "",
                          style: context
                              .cvColors()
                              .textDisable
                              .s14W500
                              .copyWith(fontSize: 44, height: 1.2),
                        )),
                    inputFormatters: [
                      MSXNumberTextInputFormatter(
                          decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                          decimalDigits: widget.model?.precision ?? 4),
                    ],
                    onSubmitted: (value) {
                      widget.focusNode?.unfocus();
                    },
                    onChanged: (value) {
                      if (widget.model?.isShowAvailable ?? false) {
                        if ((value.toDoubleOrNull() ?? 0.0) >=
                            ((widget.model?.avaiableAmount ?? '0.0')
                                    .toDoubleOrNull() ??
                                0.0)) {
                          value = widget.model?.avaiableAmount ?? '0.0';
                          widget.controller?.text = value;
                        }
                      }
                      _onTextChange(value);
                    },
                  ),
                )),
                SizedBox(
                  width: MSXUIConstants.px_8,
                ),
                Container(
                  height: MSXUIConstants.px_40,
                  decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(999)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: MSXUIConstants.px_4,
                      ),
                      _buildIcon(),
                      SizedBox(
                        width: MSXUIConstants.px_12,
                      ),
                      Text(
                        widget.model?.currency ?? '',
                        style: context.cvColors().textFirst.s16W500,
                      ),
                      SizedBox(
                        width: MSXUIConstants.px_6,
                      ),
                      SizedBox(
                        height: MSXUIConstants.px_16,
                        width: MSXUIConstants.px_16,
                        child: Center(
                            child: SvgPicture.asset(
                          context.assetNoDark(
                              MsximageAsset.assetSvgMsxJupayCategoryDropdown),
                          colorFilter: ColorFilter.mode(
                              context.cvColors().textFirst, BlendMode.srcIn),
                        )),
                      ),
                      SizedBox(
                        width: MSXUIConstants.px_12,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.model?.showFiatError ?? false)
          Padding(
            padding: const EdgeInsets.only(top: MSXUIConstants.px_8),
            child: AutoSizeText(
              maxLines: 1,
              minFontSize: 8,
              getErrorText(widget.model?.currency ?? ''),
              style: context.cvColors().textError.s12W500,
            ),
          ),
        if (widget.model?.isShowAvailable ?? false) _buildAvailableBalance(),
      ],
    );
  }

  /**
   * 生成错误提示
   */
  String getErrorText(String symbol) {
    String errorText = "";
    if (widget.model?.lowLimit != null && widget.model?.upLimit != null) {
      String minAmout = widget.model?.lowLimit.toString() ?? '';
      String maxAmout = widget.model?.upLimit.toString() ?? '';
      errorText =
          '${context.l10n().jupay_savo_limit_pay}${minAmout} - ${maxAmout} ${this.widget.model?.currency}';
    }
    return errorText;
  }

  Widget _buildIcon() {
    if (widget.isIconUrl ?? false) {
      String imageUrl = widget.model?.icon ?? "";

      return SizedBox(
        width: MSXUIConstants.px_32,
        height: MSXUIConstants.px_32,
        child: MSXJCNetWorkImage(
          imageUrl,
          placeholderWidget: Container(
            width: MSXUIConstants.px_32,
            height: MSXUIConstants.px_32,
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: const BorderRadius.all(Radius.circular(MSXUIConstants.px_32))),
          ),
        ),
      );
    } else {
      return getIcons();
    }
  }

  Color getWigetColor() {
    String colorCode = widget.model?.colorCode ?? "";
    if (colorCode.isEmpty) {
      return context.cvColors().inputBackground;
    }
    return MSXColorExt.fromHex(colorCode);
  }

  Widget getIcons() {
    return Container(
      width: MSXUIConstants.px_32,
      height: MSXUIConstants.px_32,
      decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(MSXUIConstants.px_32)),
          color: getWigetColor()),
      child: Center(
        child: Padding(
          padding: EdgeInsetsDirectional.symmetric(horizontal: 4),
          child: AutoSizeText(
            widget.model?.icon ?? '',
            style: context.h4().copyWith(
                color: context.cvColors().textWhite, fontSize: 24, height: 1.2),
            maxFontSize: 24,
            maxLines: 1,
          ),
        ),
      ),
    );
  }

  Widget _buildAvailableBalance() {
    return Container(
      padding: const EdgeInsets.only(top: MSXUIConstants.px_8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            context.l10n().safety_wallet_deposit_available,
            style: context.cvColors().textThird.s12W400,
          ),
          SizedBox(
            width: MSXUIConstants.px_8,
          ),
          Text(
            '${widget.model?.avaiableAmount} ${widget.model?.currency}',
            style: context.cvColors().textFirst.s12W500,
          ),
          InkWell(
            onTap: () {
              if (widget.selectAll != null) {
                widget.selectAll!(widget.model?.avaiableAmount ?? '0');
              }
            },
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: MSXUIConstants.px_12),
              child: Text(
                context.l10n().all,
                style: context.cvColors().textWarning.s12W500,
              ),
            ),
          )
        ],
      ),
    );
  }
}
