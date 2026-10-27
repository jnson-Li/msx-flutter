import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

class MSXWalletsRechargeTitle extends StatefulWidget {
  const MSXWalletsRechargeTitle(
      {super.key,
      required this.title,
      this.titleAction,
      this.titleAccessary,
      required this.value,
      this.valueAction,
      this.alert,
      this.placeHoldText,
      this.placeHoldStyle,
      required this.rightAction,
      this.changeAddressAction});

  final String title;
  final void Function()? titleAction;
  final Widget? titleAccessary;
  final String? value;
  final Widget? valueAction;
  final Widget rightAction;
  final String? alert;
  final String? placeHoldText;
  final TextStyle? placeHoldStyle;

  /// fio切换地址
  final Widget? changeAddressAction;

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsRechargeTitle();
  }
}

class MSX_WalletsRechargeTitle extends State<MSXWalletsRechargeTitle> {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: () {
            if (widget.titleAction != null) {
              widget.titleAction!.call();
            }
          },
          child: Row(
            children: [
              Text(
                widget.title,
                style: context.font14().copyWith(
                    color: context.cvColors().textSecond),
              ),
              widget.titleAccessary != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: widget.titleAccessary!,
                    )
                  : const SizedBox()
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: getValueWidget()),
            widget.changeAddressAction ?? const SizedBox(),
            widget.rightAction
          ],
        ),
        widget.alert != null
            ? Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  widget.alert!,
                  style: context.h5().copyWith(color: context.cvColors().red),
                ),
              )
            : const SizedBox()
      ],
    );
  }

  Widget getValueWidget() {
    if (widget.value == null) {
      return Row(
        children: [
          Expanded(
              child: Text(
            widget.placeHoldText ?? '',
            style: widget.placeHoldStyle ?? context.h4(),
          )),
        ],
      );
    }
    if (widget.valueAction == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
              child: Text(
            widget.value ?? '',
            style: context.h7().copyWith(
                  fontWeight: FontWeight.w400,
                ),
          )),
        ],
      );
    } else {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.value ?? '',
            style: context.h7().copyWith(fontWeight: FontWeight.w400),
          ),
          widget.valueAction == null ? const SizedBox() : widget.valueAction!
        ],
      );
    }
  }
}

class MSXWalletsWithdrawTitle extends StatefulWidget {
  const MSXWalletsWithdrawTitle(
      {super.key,
      required this.title,
      this.customTitleWidget,
      this.titleAction,
      this.titleAccessary,
      required this.value,
      this.valueAction,
      this.valueCallBack,
      this.alert,
      this.placeHoldText,
      this.placeHoldStyle,
      required this.rightAction,
      this.valueColor,
      this.containerBgColor});
  final Widget? customTitleWidget;
  final String title;
  final void Function()? titleAction;
  final Widget? titleAccessary;
  final String? value;
  final Widget? valueAction;
  final void Function()? valueCallBack;
  final Widget rightAction;
  final String? alert;
  final String? placeHoldText;
  final TextStyle? placeHoldStyle;

  //提币白名单需求新增参数
  final Color? valueColor;
  final Color? containerBgColor;

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsWithdrawTitle();
  }
}

class MSX_WalletsWithdrawTitle extends State<MSXWalletsWithdrawTitle> {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _getTitleWidget(),
        const SizedBox(height: 10),
        _getValuePart(),
        const SizedBox(height: 4),
        getAlertPart()
      ],
    );
  }
  Widget _getTitleWidget(){
    if (widget.customTitleWidget != null){
      return widget.customTitleWidget!;
    }
    return InkWell(
      onTap: () {
        if (widget.titleAction != null) {
          widget.titleAction!.call();
        }
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: widget.titleAction != null
                ? BoxDecoration(
                border: RDottedLineBorder(
                  dottedLength: 1,
                  dottedSpace: 2,
                  bottom: BorderSide(
                    color: context.cvColors().textDisable,
                  ),
                ))
                : const BoxDecoration(),
            child: Text(
              widget.title,
              style: context.font14().copyWith(
                  color: context.cvColors().textFirst),
            ),
          ),
          widget.titleAccessary != null
              ? Padding(
            padding: const EdgeInsets.only(left: 6),
            child: widget.titleAccessary!,
          )
              : const SizedBox()
        ],
      ),
    );
  }
  Widget _getValuePart(){
    return InkWell(
      onTap: () {
        if (widget.valueCallBack != null) {
          widget.valueCallBack!.call();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
            color:
            widget.containerBgColor ?? context.cvColors().bgInputBoxBg,
            borderRadius: BorderRadius.circular(8)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [Expanded(child: getValueWidget()), widget.rightAction],
        ),
      ),
    );
  }
  Widget getAlertPart(){
    return widget.alert != null
        ? Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Text(
        widget.alert!,
        style: context.h5().copyWith(color: context.cvColors().red),
      ),
    ) : const SizedBox();
  }

  Widget getValueWidget() {
    if (widget.value == null) {
      return Row(
        children: [
          Expanded(
              child: Text(
            widget.placeHoldText ?? '',
            style: widget.placeHoldStyle ?? context.h3(),
          )),
        ],
      );
    }
    if (widget.valueAction == null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
              child: Text(
            widget.value ?? '',
            style: context.h3().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: widget.valueColor ??
                    context.cvColors().textFirst),
          )),
        ],
      );
    } else {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.value ?? '',
            style: context.h3().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: widget.valueColor ??
                    context.cvColors().textFirst),
          ),
          widget.valueAction == null ? const SizedBox() : widget.valueAction!
        ],
      );
    }
  }
}
