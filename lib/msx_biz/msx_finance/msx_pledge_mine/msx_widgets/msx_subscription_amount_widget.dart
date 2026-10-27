import 'package:dartx/dartx.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCSubscriptionAmountWidget extends ConsumerStatefulWidget {
  const MSXJCSubscriptionAmountWidget({
    super.key,
    required this.title,
    required this.hintText,
    required this.unitText,
    this.textController,
    this.focusNode,
    this.onTapTitleInfo,
    this.titleValueOnTap,
    this.rightBtnOnTap,
    this.rightTitle,
    this.balanceText,
    this.positionText,
    this.onTapBalanceInfo,
    this.onChanged,
    this.enabled,
    this.digits,
    this.errorTips,
  });

  final String title;
  //
  final String hintText;
  //
  final String unitText;
  //
  final TextEditingController? textController;
  //
  final FocusNode? focusNode;
  // 标题旁边的小图标
  final Function()? onTapTitleInfo;
  // 最右边的按钮
  final Function()? titleValueOnTap;
  // 最右边的按钮
  final Function()? rightBtnOnTap;
  //
  final String? rightTitle;
  // 可用余额: 4.868990 ETH
  final String? balanceText;
  // 已持仓: 139.0820 USDT
  final String? positionText;
  // 点击余额信息
  final GestureTapCallback? onTapBalanceInfo;
  // 输入框的值发生改变了
  final ValueChanged<String>? onChanged;
  //
  final bool? enabled;
  //
  final int? digits;
  // 错误提示
  final String? errorTips;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSubscriptionAmountWidgetState();
  }
}

class MSX_JCSubscriptionAmountWidgetState
    extends ConsumerState<MSXJCSubscriptionAmountWidget> {
  //
  final TextEditingController _textController = TextEditingController();
  //
  final _textFocusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    bool isHaveSpace = (widget.balanceText.isNullOrEmpty && widget.positionText.isNullOrEmpty) ? false : true;
    List<Widget> columnChildren = [
      rowTwoTitleWidget(
        context: context,
        leftTitle: widget.title,
        leftTitleStyle: context.h3().copyWith(
          color: context.cvColors().textSecond,
          fontWeight: FontWeight.w400,
          height: 1,
        ),
        rightTitle: widget.rightTitle ?? "",
        rightTitleStyle: context.h3().copyWith(
          color: context.cvColors().main,
          fontWeight: FontWeight.w400,
          height: 1,
        ),
        onTapValue: widget.titleValueOnTap,
        onTapTitleInfo: widget.onTapTitleInfo,
      ),
      const SizedBox(height: 10,),
      _getInputView(),
    ];
    if (widget.errorTips.isNotNullOrEmpty) {
      columnChildren.add(
        Container(
          margin: const EdgeInsets.only(top: 10),
          alignment: Alignment.centerLeft,
          child: Text(
              widget.errorTips ?? "",
              textAlign: TextAlign.left,
              style: context.h4().copyWith(
                color: context.cvColors().red,
                fontWeight: FontWeight.w400,
                height: 1,
              ),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )
          ),
        ),
      );
    }
    if (isHaveSpace) {
      columnChildren.add(
        const SizedBox(height: 10,),
      );
    }
    if (widget.balanceText.isNotNullOrEmpty) {
      columnChildren.add(
        _titleValueWidget(
            title: "${context.l10n().jc_available_balance}: ",
            value: widget.balanceText,
            onTap: widget.onTapBalanceInfo
        ),
      );
    }
    if (widget.positionText.isNotNullOrEmpty) {
      // 持仓
      columnChildren.add(const SizedBox(height: 4,));
      columnChildren.add(
          _titleValueWidget(
              title: "${context.l10n().positioned}: ",
              value: widget.positionText
          ),
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 24),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _getInputView() {
    List<TextInputFormatter>? inputFormatters = [
      FilteringTextInputFormatter.deny('-'),
    ];
    if (widget.digits != null) {
      const regexPart = r'^-?\d*[\.\,]?\d{0,';
      final regexString = "$regexPart${widget.digits}}";
      inputFormatters
          .add(FilteringTextInputFormatter.allow(RegExp(regexString)));
      if (widget.digits == 0) {
        final decimalSeparator = MSXAppInfoManager().decimalSeparator();
        final regExpStr = r'[\' + decimalSeparator + ']';
        inputFormatters
            .add(FilteringTextInputFormatter.deny(RegExp(regExpStr)));
      }
    }
    return Container(
      height: 40,
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgInputBoxBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
              child: TextField(
            enabled: widget.enabled,
            controller: widget.textController ?? _textController,
            focusNode: _textFocusNode,
            style: context.font13().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w500,
                ),
            scrollPadding: EdgeInsets.zero,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            minLines: 1,
            decoration: InputDecoration(
              // 最低 1 USDT
              hintText: widget.hintText,
              hintStyle: context.font13().copyWith(
                  color: context.cvColors().textDisable
              ),
              isCollapsed: true,
              border: InputBorder.none,
            ),
            onChanged: widget.onChanged,
            inputFormatters: inputFormatters,
          )),
          const SizedBox(
            width: 10,
          ),

          widget.rightBtnOnTap != null
              ? InkWell(
                  onTap: widget.rightBtnOnTap,
                  child: Container(
                    padding: const EdgeInsets.only(left: 12),
                    child: Text(
                        // "最大",
                        context.l10n().maximum,
                        style: context.font14().copyWith(
                          color: context.cvColors().main,
                          fontWeight: FontWeight.w500,
                          height: 1,
                        ),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        )
                    ),
                  ),
                )
              : const SizedBox(),
          Container(
            width: 1,
            height: 15,
            color: context.cvColors().textDisable,
            margin: const EdgeInsets.only(left: 10,right: 10),

          ),
          Text(
              widget.unitText,
              style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500,
                height: 1,
              ),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )
          ),
        ],
      ),
    );
  }

  Widget _titleValueWidget({
    String? title,
    String? value,
    GestureTapCallback? onTap,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(title ?? "",
            style: context.h4().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400,
                  height: 1,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
        Text(
            value ?? "",
            style: context.h4().copyWith(
              color: context.cvColors().textFirst,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        ),
        onTap != null
            ? InkWell(
                onTap: onTap,
                child: Container(
                  margin: const EdgeInsets.only(left: 3),
                  child: getSvgPicture(
                    context: context,
                    imagePath: MsximageAsset.assetSvgMsxFinanceInfo,
                    size: 14,
                  ),
                ),
              )
            : const SizedBox(),
      ],
    );
  }
}
