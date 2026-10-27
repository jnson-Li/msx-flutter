import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_pay/msx_tool/msx_amount_string_extension.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_pay/msx_home/msx_pay_home_controller.dart';
import 'package:msx/msx_pay/msx_pay/msx_widget/msx_cexpay_unit_amount_widget.dart';
import 'package:msx/msx_pay/msx_widgets/msx_commonSafeAreaPadding/msx_cexpay_common_safe_area_padding.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';
import 'package:msx/msx_pay/msx_aeon/msx_pay_aeon_controller.dart';

class MSXJpAeonEnterAmountPage extends StatefulWidget {
  /** 'scan' , 'tranfer' */
  @override
  State<MSXJpAeonEnterAmountPage> createState() => MSX_JpAeonEnterAmountPageState();
}

class MSX_JpAeonEnterAmountPageState extends State<MSXJpAeonEnterAmountPage> {
  final payHomeController = Get.find<MSXPayHomeController>();
  final controller = Get.find<MSXJpAeonController>();
  final networkRepository = MSXPayRepository();
  int _decimalPlace = 0;
  final _amountController = TextEditingController();
  String _inputText = '';

  void initState() {
    super.initState();
    _decimalPlace = 0;
  }

  void _calculateAmountEntered(String val) {
    controller.enterAmountEnableNextStep.value =
        _isValidAmount(val, controller.qrModel.value?.precisions ?? 0);
    // setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().jupay_enter_amount,
        ),
        body: Obx(() => controller.qrModel.value == null ? const MSX_AmountPageShimmer() : _getBody()));
  }

  Widget _getBody() {
    double screenWidth = MediaQuery.of(context).size.width;

    return MSXPayCommonSafeAreaPadding(
      isSupportIOSBottomPadding: true,
      notLeftAndRightPadding: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
              child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                MSXPayUnitAmountWidget(
                  hintText: '0',
                  controller: _amountController,
                  decimalPlace: controller.qrModel.value?.precisions ?? _decimalPlace,
                  width: screenWidth - 32,
                  showCursor: true,
                  onChanged: (val) {
                    _calculateAmountEntered(val);
                  },
                  unitText: controller.qrModel.value?.currency ?? '',
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.center,
                  child: Text(
                      '${context.l10n().jupay_savo_limit_pay}${controller.qrModel.value?.minimumAmount?.asThousandsSeparator() ?? '0'} ~ ${controller.qrModel.value?.maximumAmount?.asThousandsSeparator() ?? '0'}${controller.qrModel.value?.currency.isNotNullOrEmpty == true ? ' ${controller.qrModel.value?.currency}' : ''}', // 可以动态换算
                      style: context.cvColors().textThird.s14W400),
                ),
              ]),
            ),
          )),
          const SizedBox(
            height: 12,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Obx(() => MSXCommonButton(context.l10n().copytrade_next_step,
                    enableTextColor: context.cvColors().white,
                    height: 52,
                    enableBackgroundColor: context.cvColors().main,
                    enable: controller.enterAmountEnableNextStep.value, onTap: () async {
                  if (controller.enterAmountEnableNextStep.value) {
                    final raw = _amountController.text.replaceAll(',', '');
                    controller.createdOrder(context, raw, controller.qrModel.value?.codeId ?? '');
                  }
                })),
          ),
          const SizedBox(
            height: 12,
          ),
          MSXPayCustomNumericKeyword(
            _amountController,
          ),
        ],
      ),
    );
  }

  bool _isValidAmount(String val, int decimalPlace) {
    try {
      if (val.trim().isEmpty) return false;

      // 去除千分位的逗号
      final raw = val.replaceAll(',', '');

      // 是否是有效数字（正数或小数）
      final number = double.tryParse(raw);
      if (number == null || number <= 0) return false;

      //
      final parts = raw.split('.');
      if (parts.length > 1 && parts[1].length > decimalPlace) return false;

      if (controller.qrModel.value?.minimumAmount != null) {
        final double min = double.tryParse(controller.qrModel.value!.minimumAmount!) ?? 0;
        if (number < min) return false;
      }

      if (controller.qrModel.value?.maximumAmount != null) {
        final double max = double.tryParse(controller.qrModel.value!.maximumAmount!) ?? 0;
        if (number > max) return false;
      }

      return true;
    } catch (e) {
      return false;
    }
  }
}

class MSX_AmountPageShimmer extends StatelessWidget {
  const MSX_AmountPageShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 金额输入占位区
            SizedBox(
              height: 192,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // 输入框占位
                  Container(
                    height: 52,
                    width: screenWidth - 32,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ).intoShimmer(context),

                  const SizedBox(height: 6),

                  // 汇率换算占位
                  Container(
                    height: 14,
                    width: 100,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ).intoShimmer(context),

                  const SizedBox(height: 10),

                  // 余额不足占位
                  Container(
                    height: 14,
                    width: 160,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ).intoShimmer(context),
                ],
              ),
            ),

            const Spacer(),

            // 下一步按钮占位
            // Container(
            //   height: 48,
            //   margin: const EdgeInsets.symmetric(horizontal: 16),
            //   decoration: BoxDecoration(
            //     color: context.cvColors().bgSecond,
            //     borderRadius: BorderRadius.circular(24),
            //   ),
            // ).intoShimmer(context),

            const SizedBox(height: 24),
          ],
        ));
  }
}
