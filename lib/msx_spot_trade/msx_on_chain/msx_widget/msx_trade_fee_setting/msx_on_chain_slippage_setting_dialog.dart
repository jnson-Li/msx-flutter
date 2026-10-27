import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_spot_trade/msx_on_chain/msx_model/msx_on_chain_trade_setting_model.dart';

typedef ConfirmCallBack = void Function(int? feeLevel, String? slippage);

/// 滑点设置弹框
Future showOnChainSlippageSettingDialog(
  BuildContext context, {
  MSXOnChainTradeSettingModel? tradeSettingModel,
  String? chainCoinSymbol,
  ConfirmCallBack? confirmClick,
}) {
  MSXOnChainTracker.trackPageView(
    'OnChain交易设置底部弹窗',
    isDialog: true,
    extraData: {
      'slippage': tradeSettingModel?.slippageValue,
      'priorityLevel': tradeSettingModel?.priorityLevel,
    },
  );
  return showModalBottomSheet(
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    context: context,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
    ),
    builder: (context) {
      return MSXOnChainSlippageSettingDialog(
        tradeSettingModel: tradeSettingModel,
        chainCoinSymbol: chainCoinSymbol,
        confirmClick: confirmClick,
      );
    },
  );
}

class MSXOnChainSlippageSettingDialog extends StatefulWidget {
  const MSXOnChainSlippageSettingDialog(
      {super.key,
      this.tradeSettingModel,
      this.chainCoinSymbol,
      this.confirmClick});

  /// 交易设置model
  final MSXOnChainTradeSettingModel? tradeSettingModel;

  final String? chainCoinSymbol;

  /// 确认按钮点击
  final ConfirmCallBack? confirmClick;

  @override
  State<StatefulWidget> createState() => MSX_OnChainSlippageSettingDialogState();
}

class MSX_OnChainSlippageSettingDialogState
    extends State<MSXOnChainSlippageSettingDialog> {
  int selectedIndex = 0;

  final FocusNode focusNode = FocusNode();
  final TextEditingController textC = TextEditingController();

  @override
  void initState() {
    selectedIndex = (widget.tradeSettingModel?.priorityLevel ?? 0) - 1;
    textC.text = widget.tradeSettingModel?.slippageChange ?? '';

    // 焦点变化时保持光标在末尾
    focusNode.addListener(() {
      if (focusNode.hasFocus) {
        _moveCursorToEnd();
      } else {
        final value = int.tryParse(textC.text);
        if (value != null) {
          textC.text = "${(value < 1 ? 1 : (value > 50 ? 50 : value))}";
        } else {
          textC.text = "1";
        }
      }
    });

    // 初始时将光标移动到末尾
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _moveCursorToEnd();
    });

    super.initState();
  }

  @override
  void dispose() {
    focusNode.unfocus();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    return GestureDetector(
      onTap: () => focusNode.unfocus(),
      child: SizedBox(
        height: screenHeight * 0.8,
        width: double.infinity,
        child: SafeArea(
          child: Container(
            padding: EdgeInsets.only(bottom: kJCScreenUtil.sheetBottomPadding),
            child: Column(
              children: [
                Center(
                  child: Padding(
                    padding: const EdgeInsetsGeometry.symmetric(horizontal: 16),
                    child: MSXCommonDialogHeaderWidget(
                      title: context.l10n().profit_stop_loss_notification_trade_setting,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            context.l10n().on_chain_trade_slippage_setting,
                            style: context.cvColors().textFirst.s16W500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            context.l10n().on_chain_trade_slippage_setting_dsc,
                            style: context.cvColors().textSecond.s12W400,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _createSlippageSettingWidget(),
                        const SizedBox(height: 16),
                        const MSXCommonDividerLine(),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            context.l10n().on_chain_trade_gas,
                            style: context.cvColors().textFirst.s16W500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            context.l10n().on_chain_trade_rule_des,
                            style: context.cvColors().textSecond.s12W400,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _createGasSettingWidget(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
                _createConfirmWidget(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 滑点设置
  Widget _createSlippageSettingWidget() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().on_chain_trade_slippage,
            style: context.cvColors().textFirst.s14W500,
          ),
          const SizedBox(height: 8),
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: context.cvColors().bgInput,
              borderRadius: const BorderRadius.all(
                Radius.circular(6),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  context.l10n().on_chain_trade_slippage_value,
                  style: context.cvColors().textFirst.s12W400,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: textC,
                    focusNode: focusNode,
                    style: context.cvColors().textFirst.s12W500,
                    textAlign: TextAlign.end,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      MSXNumberTextInputFormatter(maxValue: '50', decimalDigits: 0),
                    ],
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      counterText: "",
                    ),
                  ),
                ),
                Text("%", style: context.cvColors().textFirst.s12W500,)
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Spacer(),
              Text(
                context.l10n().on_chain_trade_slippage_value_tip,
                textAlign: TextAlign.end,
                style: context.cvColors().textWarning.s12W500,
              )
            ],
          ),
        ],
      ),
    );
  }

  void _moveCursorToEnd() {
    textC.selection = TextSelection.fromPosition(
      TextPosition(offset: textC.text.length),
    );
  }


  /// Gas费设置
  Widget _createGasSettingWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 85,
        child: ListView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            scrollDirection: Axis.horizontal,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount:
            widget.tradeSettingModel?.gasFeesList?.length,
            itemBuilder: _itemBuilder),
      ),
    );
  }

  /// 确认按钮
  Widget _createConfirmWidget() {
    return Padding(
      padding:
      const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
      child: InkWell(
        onTap: () {
          MSXOnChainGasFeesModel? gasFeesModel = widget.tradeSettingModel?.gasFeesList?[selectedIndex];
          double? inputValue = double.tryParse(textC.text);
          widget.confirmClick?.call(
            gasFeesModel?.level,
            inputValue == null ? null : "${inputValue / 100}",
          );
          context.pop();
        },
        child: Container(
          height: MSXUIConstants.px_48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: context.cvColors().bgInversePrimary),
          width: double.infinity,
          child: Text(context.l10n().jc_sure,
              style: context.font16().copyWith(
                  color: context.cvColors().textInverseMain,
                  fontWeight: FontWeight.w500)),
        ),
      ),
    );
  }

  String getPriorityLevelStr(int? priorityLevel) {
    switch (priorityLevel) {
      case 1:
        return context.l10n().on_chain_trade_speed_normal;
      case 2:
        return context.l10n().on_chain_trade_speed_fast;
      case 3:
        return context.l10n().on_chain_trade_speed_very_fast;
      default:
        return context.l10n().on_chain_trade_speed_normal;
    }
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    MSXOnChainGasFeesModel? gasItem =
        widget.tradeSettingModel?.gasFeesList?[index];
    Color itemColor = context.cvColors().orange;
    switch (index) {
      case 0:
        itemColor = context.cvColors().orange;
        break;
      case 1:
        itemColor = context.cvColors().green;
        break;
      case 2:
        itemColor = context.cvColors().red;
        break;
      default:
    }
    return InkWell(
      onTap: () {
        if (selectedIndex != index) {
          setState(() {
            selectedIndex = index;
          });
        }
      },
      child: Container(
        width: (kJCScreenUtil.screenWidth - 56) / 3,
        margin: EdgeInsets.only(
            right: index ==
                    ((widget.tradeSettingModel?.gasFeesList?.length ?? 0) - 1)
                ? 0
                : 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border.all(
            color: index == selectedIndex
                ? context.cvColors().textFirst
                : context.cvColors().buttonBorder,
            width: 1.5,
          ),
          borderRadius: const BorderRadius.all(
            Radius.circular(8),
          ),
        ),
        child: Column(
          children: [
            Text(
              getPriorityLevelStr(gasItem?.level),
              style: context.font14().medium(),
            ),
            const SizedBox(
              height: 4,
            ),
            Text(
              '${gasItem?.gasFee} ${widget.chainCoinSymbol}',
              maxLines: 1,
              style: context
                  .font11()
                  .medium()
                  .copyWith(color: context.cvColors().textThird),
            ),
            const SizedBox(
              height: 4,
            ),
            AutoSizeText(
              '≈ \$${gasItem?.value}', //
              maxLines: 1,
              minFontSize: 8,
              style: itemColor.s10W400,
            ),
          ],
        ),
      ),
    );
  }
}
