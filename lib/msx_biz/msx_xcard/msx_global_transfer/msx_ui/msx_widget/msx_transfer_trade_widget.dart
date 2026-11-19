import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_widget/msx_global_token_select_sheet.dart';

/// 全球速汇金额输入格式限制器：仅允许非负十进制数字、单小数点及最多两位小数（自动补齐前置小数点 0.）
class MSXTransferAmountInputFormatter extends TextInputFormatter {
  static final RegExp _validAmountPattern = RegExp(r'^\d{0,12}(\.\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) {
      return newValue;
    }
    if (text.startsWith('.')) {
      final normalized = '0$text';
      if (_validAmountPattern.hasMatch(normalized)) {
        final nextOffset =
            (newValue.selection.baseOffset + 1).clamp(0, normalized.length);
        return TextEditingValue(
          text: normalized,
          selection: TextSelection.collapsed(offset: nextOffset),
        );
      }
      return oldValue;
    }
    if (_validAmountPattern.hasMatch(text)) {
      return newValue;
    }
    return oldValue;
  }
}

/// 全球速汇 - 步骤一：转账交易录入组件
///
/// 严格对齐设计稿与 Web 端 `msx_xcard_frontend` 交互规范：
/// 1. 发送输入区域：展示 "您将发送"、两位小数输入框及固定 "USD" 标识（不展示误导性下拉箭头）；
/// 2. 百分比快捷选择：25%、50%、75%、全部，全圆角卡片平铺；
/// 3. 接收输入区域：展示 "您将收到"、两位小数输入框、目标法币下拉入口及实时换算副标题；
/// 4. 银行转账卡片：展示真实汇率、手续费、实际扣减、到账时间与限额（无币种时展示 `--`，不展示假默认值）。
class MSXTransferTradeWidget extends StatelessWidget {
  final TextEditingController sendController;
  final TextEditingController receiveController;

  const MSXTransferTradeWidget({
    Key? key,
    required this.sendController,
    required this.receiveController,
  }) : super(key: key);

  /// 同步外部计算结果至输入框控制器并保留有效光标位置，避免每次联动重算导致光标跳回首位
  static void syncControllerText(TextEditingController ctrl, String target) {
    if (ctrl.text == target) return;
    final prevOffset = ctrl.selection.baseOffset;
    final clampedOffset = prevOffset < 0
        ? target.length
        : (prevOffset > target.length ? target.length : prevOffset);
    ctrl.value = TextEditingValue(
      text: target,
      selection: TextSelection.collapsed(offset: clampedOffset),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXGlobalTransferController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 汇出金额输入区域：展示标题、两位小数受限输入框与固定 USD 币种标识
        Text(
          MSXGlobalTransferStrings.tr(context, 'you_will_send'),
          style: context.font14().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: context.cvColors().textFirst,
              ),
        ),
        const SizedBox(height: 8),

        Obx(() {
          final sendVal = controller.sendNumber.value;
          if (sendVal.isEmpty && sendController.text.isNotEmpty) {
            syncControllerText(sendController, '');
          }
          final isOver = controller.isOverBalance;
          final borderColor =
              isOver ? context.cvColors().textError : Colors.transparent;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: borderColor,
                width: isOver ? 1.5 : 0,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('transfer_send_input'),
                    controller: sendController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [MSXTransferAmountInputFormatter()],
                    textInputAction: TextInputAction.done,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    onEditingComplete: () =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    style: context.font14().copyWith(
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst,
                        ),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: context.font14().copyWith(
                            fontWeight: FontWeight.w500,
                            color: context.cvColors().textDisable,
                          ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (val) {
                      controller.onSendAmountChanged(val);
                      syncControllerText(
                        receiveController,
                        controller.receiveNumber.value,
                      );
                    },
                  ),
                ),
                // 发送侧固定结算币种为 USD（不可切换，不展示下拉箭头以免误导用户）
                Text(
                  'USD',
                  style: context.font14().copyWith(
                        fontWeight: FontWeight.normal,
                        color: context.cvColors().textFirst,
                      ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 10),

        // 快捷百分比按钮行 (25%, 50%, 75%, 全部)
        Row(
          children: [
            _buildPercentChip(context, controller, 0.25, '25%'),
            const SizedBox(width: 8),
            _buildPercentChip(context, controller, 0.50, '50%'),
            const SizedBox(width: 8),
            _buildPercentChip(context, controller, 0.75, '75%'),
            const SizedBox(width: 8),
            _buildPercentChip(
              context,
              controller,
              1.0,
              MSXGlobalTransferStrings.tr(context, 'all'),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // 金额估值与资金账户可用余额展示行：余额加载失败且未触发超额警告时展示 -- 并支持点击重试，不将查询失败伪装为 $0.00
        Obx(() {
          final isOver = controller.isOverBalance;
          final hasLoadErr = controller.balanceLoadError.value;
          final sendVal = controller.sendNumber.value;
          final balanceLabel = isOver
              ? MSXGlobalTransferStrings.tr(
                  context, 'insufficient_xcard_balance')
              : hasLoadErr
                  ? '${MSXGlobalTransferStrings.tr(context, 'xcard_account_balance')} --'
                  : '${MSXGlobalTransferStrings.tr(context, 'xcard_account_balance')} \$${controller.accountBalance.value}';

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '\$${sendVal.isEmpty ? '0' : sendVal}',
                style: context
                    .font12()
                    .copyWith(color: context.cvColors().textSecond),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: hasLoadErr ? controller.fetchAccountBalance : null,
                child: Text(
                  balanceLabel,
                  style: context.font12().copyWith(
                        color: isOver
                            ? context.cvColors().textError
                            : context.cvColors().textSecond,
                        fontWeight: isOver
                            ? MSXFontWeightXT.medium
                            : MSXFontWeightXT.regular,
                      ),
                ),
              ),
            ],
          );
        }),
        const SizedBox(height: 16),

        // 接收金额输入区域：展示标题、两位小数受限输入框及目标法币选择器
        Text(
          MSXGlobalTransferStrings.tr(context, 'you_will_receive'),
          style: context.font14().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: context.cvColors().textFirst,
              ),
        ),
        const SizedBox(height: 8),

        Obx(() {
          final recVal = controller.receiveNumber.value;
          if (recVal.isEmpty && receiveController.text.isNotEmpty) {
            syncControllerText(receiveController, '');
          }
          final currency = controller.selectedCurrency.value;
          final payoutCurrency =
              currency?['payoutCurrency']?.toString().trim() ?? '';

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('transfer_receive_input'),
                    controller: receiveController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [MSXTransferAmountInputFormatter()],
                    textInputAction: TextInputAction.done,
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    onEditingComplete: () =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    style: context.font14().copyWith(
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst,
                        ),
                    decoration: InputDecoration(
                      hintText: '0',
                      hintStyle: context.font14().copyWith(
                            fontWeight: FontWeight.w500,
                            color: context.cvColors().textDisable,
                          ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (val) {
                      controller.onReceiveAmountChanged(val);
                      syncControllerText(
                        sendController,
                        controller.sendNumber.value,
                      );
                    },
                  ),
                ),
                // 目标法币选择器入口：切换币种后即时将重算后的发送/接收金额同步回输入框控制器
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('transfer_currency_selector'),
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => showGlobalTokenSelectBottomSheet(
                      context,
                      onCurrencySelected: () {
                        syncControllerText(
                          sendController,
                          controller.sendNumber.value,
                        );
                        syncControllerText(
                          receiveController,
                          controller.receiveNumber.value,
                        );
                      },
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 2,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            payoutCurrency.isNotEmpty
                                ? payoutCurrency
                                : MSXGlobalTransferStrings.tr(
                                    context, 'select_token'),
                            style: context.font14().copyWith(
                                  fontWeight: FontWeight.normal,
                                  color: context.cvColors().textFirst,
                                ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.arrow_drop_down,
                            size: 20,
                            color: context.cvColors().textFirst,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),

        // 接收金额预估副标题（未获取到有效币种时展示 ≈ --，避免硬编码 AUD 误导用户）
        Obx(() {
          final currency = controller.selectedCurrency.value;
          final payoutCurrency =
              currency?['payoutCurrency']?.toString().trim() ?? '';
          final recVal = controller.receiveNumber.value;
          final subtitle = payoutCurrency.isNotEmpty
              ? '≈ $payoutCurrency ${recVal.isEmpty ? '0.00' : recVal}'
              : '≈ --';

          return Text(
            subtitle,
            style: context
                .font12()
                .copyWith(color: context.cvColors().textDisable),
          );
        }),
        const SizedBox(height: 16),

        // 银行转账费率与费用明细卡片（仅展示真实接口报价与计算金额，缺失时回退为 -- 或 0.00）
        Obx(() {
          final currency = controller.selectedCurrency.value;
          final rawRate = currency?['exchangeRate']?.toString().trim() ?? '';
          final payoutCurrency =
              currency?['payoutCurrency']?.toString().trim() ?? '';
          final minQuota = currency?['minQuota']?.toString().trim() ?? '';
          final maxQuota = currency?['maxQuota']?.toString().trim() ?? '';
          final showDetail = controller.showFeeDetail.value;

          final rateDisplay = (rawRate.isNotEmpty && payoutCurrency.isNotEmpty)
              ? '1 USD = ${MSXGlobalTransferController.truncateDecimals(rawRate, 3)} $payoutCurrency'
              : '--';
          final feeVal = controller.feeAmount.value.trim();
          final totalDeductVal = controller.totalDeductionAmount.value.trim();
          final limitDisplay = (minQuota.isNotEmpty &&
                  maxQuota.isNotEmpty &&
                  payoutCurrency.isNotEmpty)
              ? '$minQuota - $maxQuota $payoutCurrency'
              : '--';

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 银行转账模块标题（展示大小 16、500 粗细）
                Text(
                  MSXGlobalTransferStrings.tr(context, 'bank_transfer'),
                  style: context.font16().copyWith(
                        fontWeight: FontWeight.w500,
                        color: context.cvColors().textFirst,
                      ),
                ),
                const SizedBox(height: 10),

                // 实时汇率行与折叠指示器
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        rateDisplay,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.font18().copyWith(
                              fontWeight: MSXFontWeightXT.w500,
                              color: context.cvColors().textFirst,
                            ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => controller.showFeeDetail.toggle(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 2,
                          vertical: 2,
                        ),
                        child: Row(
                          children: [
                            Text(
                              MSXGlobalTransferStrings.tr(
                                  context, 'exchange_rate'),
                              style: context.font12().copyWith(
                                  color: context.cvColors().textFirst),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              showDetail
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 18,
                              color: context.cvColors().textFirst,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                // 展开的费用与规则详情
                if (showDetail) ...[
                  const SizedBox(height: 16),
                  _buildFeeRow(
                    context,
                    label: MSXGlobalTransferStrings.tr(context, 'fee'),
                    value: '${feeVal.isEmpty ? '0.00' : feeVal} USD',
                  ),
                  const SizedBox(height: 12),
                  _buildFeeRow(
                    context,
                    label: MSXGlobalTransferStrings.tr(
                        context, 'actual_deduction'),
                    value:
                        '${totalDeductVal.isEmpty ? '0.00' : totalDeductVal} USD',
                  ),
                  const SizedBox(height: 12),
                  _buildFeeRow(
                    context,
                    label: MSXGlobalTransferStrings.tr(context, 'arrival_time'),
                    value: MSXGlobalTransferStrings.tr(
                        context, 'real_time_t_plus_1'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            MSXGlobalTransferStrings.tr(context, 'limit'),
                            style: context
                                .font14()
                                .copyWith(color: context.cvColors().textSecond),
                          ),
                          const SizedBox(width: 4),
                          SvgPicture.asset(
                            ImagesXcardAsset.assetSvgBinTipIcon,
                            width: 14,
                            height: 14,
                          ),
                        ],
                      ),
                      Text(
                        limitDisplay,
                        style: context.font14().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().textFirst,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // 报价免责说明文案：100% 对齐设计稿要求 “汇率、费用及到账时间以实际报价为准。”
                  Text(
                    MSXGlobalTransferStrings.tr(
                        context, 'quotation_disclaimer'),
                    style: context.font14().copyWith(
                          color: context.cvColors().textSecond,
                          fontWeight: MSXFontWeightXT.regular,
                        ),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }

  /// 构建百分比快捷胶囊按钮
  Widget _buildPercentChip(
    BuildContext context,
    MSXGlobalTransferController controller,
    double percent,
    String label,
  ) {
    return Expanded(
      child: Material(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () {
            controller.onPercentSelected(percent);
            syncControllerText(sendController, controller.sendNumber.value);
            syncControllerText(
                receiveController, controller.receiveNumber.value);
          },
          child: Container(
            height: 32,
            alignment: Alignment.center,
            child: Text(
              label,
              style: context.font14().copyWith(
                    fontWeight: MSXFontWeightXT.medium,
                    color: context.cvColors().textFirst,
                  ),
            ),
          ),
        ),
      ),
    );
  }

  /// 构建明细数据展示行
  Widget _buildFeeRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style:
              context.font14().copyWith(color: context.cvColors().textSecond),
        ),
        Text(
          value,
          style: context.font14().copyWith(
                fontWeight: MSXFontWeightXT.medium,
                color: context.cvColors().textFirst,
              ),
        ),
      ],
    );
  }
}
