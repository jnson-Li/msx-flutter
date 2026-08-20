import 'package:flutter/services.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_web3_swap_home_controller.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_swap_token_view.dart';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXSwapSlippageWidget extends StatefulWidget {
  final int selectedIndex;
  final String slip;
  const MSXSwapSlippageWidget(
      {super.key, required this.selectedIndex, required this.slip});

  @override
  State<MSXSwapSlippageWidget> createState() => MSX_SwapSlippageWidgetState();
}

class MSX_SwapSlippageWidgetState extends State<MSXSwapSlippageWidget> {
  final Rx<int> selectedIndex = 0.obs;
  final TextEditingController cusomSlipController = TextEditingController();
  final ValueNotifier<bool> customSlipValid = ValueNotifier<bool>(true);
  final Rx<String> customSlipStr = ''.obs;
  @override
  initState() {
    super.initState();
    selectedIndex.value = widget.selectedIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.slip.isNotEmpty && selectedIndex.value == 1) {
        cusomSlipController.text = widget.slip;
      }
    });

    cusomSlipController.addListener(() {
      customSlipStr.value = cusomSlipController.text;
      customSlipValid.value = ((double.tryParse((customSlipStr.value.isEmpty
                          ? '0'
                          : customSlipStr.value)) ??
                      0) <=
                  50 &&
              (double.tryParse((customSlipStr.value.isEmpty
                          ? '0'
                          : customSlipStr.value)) ??
                      0) >=
                  0.3)
          ? true
          : false;
    });
  }

  @override
  dispose() {
    super.dispose();
    cusomSlipController.removeListener(() {});
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<MSXWeb3SwapHomeController>();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        if (selectedIndex.value == 1 &&
            customSlipValid.value &&
            cusomSlipController.text.isNotEmpty) {
          final map = {"slip": cusomSlipController.text, "selectedIndex": 1};
          Navigator.pop(context, map);
        } else {
          final map = {"slip": '0.3', "selectedIndex": 0};
          Navigator.pop(context, map);
        }
      },
      child: SafeArea(
          minimum: EdgeInsets.only(
              bottom: 20 + MediaQuery.of(context).viewInsets.bottom),
          maintainBottomViewPadding: true,
          child: SingleChildScrollView(
              child: Stack(
            children: [
              Obx(
                () => Container(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Center(
                        child: SizedBox(
                          height: 16.0,
                          child: SvgPicture.asset(
                            context.asset(
                                MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                          ),
                        ),
                      ),
                      const SizedBox(
                        height: 11,
                      ),
                      Text(
                        context.l10n().swap_slippage,
                        textAlign: TextAlign.center,
                        style: context.font18().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                            ),
                      ),
                      const SizedBox(
                        height: 16,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: buildItem(
                            context: context,
                            title: context.l10n().swap_slippage_auto,
                            content: context.l10n().swap_recommand_slip,
                            info: '0.3%',
                            onTap: () {
                              selectedIndex.value = 0;
                              // Navigator.pop(context, 0);
                            },
                            selected: selectedIndex.value == 0),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: buildItem(
                            context: context,
                            title: context.l10n().swap_custom_slip,
                            content: context.l10n().swap_custom_slip_desc,
                            showTextField: selectedIndex.value == 1,
                            onTap: () {
                              selectedIndex.value = 1;
                              // Navigator.pop(context, 1);
                            },
                            selected: selectedIndex.value == 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: SizedBox(
                          height: 42,
                          child: Row(
                            children: [
                              Text(
                                context.l10n().swap_min_obtain_quantity,
                                style: context.cvColors().textThird.s14W500,
                              ),
                              Spacer(),
                              Text(
                                controller.minObtainedAmount(
                                    selectedIndex.value == 1
                                        ? (customSlipValid.value
                                            ? (customSlipStr.value.isEmpty
                                                ? '0.3'
                                                : customSlipStr.value)
                                            : '0.3')
                                        : '0.3'),
                                style: context.cvColors().textFirst.s14W500,
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ),
              // InkWell(
              //   onTap: () {
              //     Navigator.pop(context);
              //   },
              //   child: SvgPicture.asset(
              //     MsximageAsset.assetSvgMsxWeb3IcWeb3TradeClose,
              //     width: 14,
              //     height: 14,
              //   ),
              // )
              //     .extStyle(padding: const EdgeInsets.all(10))
              //     .positioned(right: 20, top: 17)
            ],
          ))),
    );
  }

  Widget buildItem({
    required BuildContext context,
    required String title,
    required String content,
    required VoidCallback onTap,
    required bool selected,
    bool showTextField = false,
    String info = '',
  }) {
    return InkWell(
        onTap: onTap,
        child: Stack(
          children: [
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: BorderRadius.circular(4),
                  border: selected
                      ? Border.all(color: context.cvColors().main, width: 2)
                      : Border.all(
                          color: context.cvColors().borderSubtle, width: 1)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: context.font16().copyWith(
                                    fontWeight: MSXFontWeightXT.medium,
                                  ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              content,
                              style: context.font12().copyWith(
                                    color: context.cvColors().textThird,
                                    fontWeight: MSXFontWeightXT.regular,
                                  ),
                            ),
                          ],
                        )),
                        if (info.isNotEmpty)
                          Text(
                            info,
                            style: context.cvColors().textFirst.s16W500,
                          )
                      ],
                    ),
                    if (showTextField) ...[
                      SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: context.cvColors().bgInput,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: TextField(
                          keyboardType:
                              TextInputType.numberWithOptions(decimal: true),
                          controller: cusomSlipController,
                          inputFormatters: [
                            MSXKeyboardInputFormatter(decimal: 1),
                          ],
                          onChanged: (value) {
                            // cusomSlipController.text = value;
                            customSlipStr.value = value;
                          },
                          decoration: InputDecoration(
                              contentPadding:
                                  EdgeInsets.symmetric(horizontal: 16),
                              border: InputBorder.none,
                              hintText: '0.3-50',
                              hintStyle: context.font14().medium().copyWith(
                                    color: context.cvColors().textDisable,
                                    fontWeight: MSXFontWeightXT.regular,
                                  ),
                              suffix: Text('%',
                                  style: context.font14().medium().copyWith(
                                        color: context.cvColors().textDisable,
                                        fontWeight: MSXFontWeightXT.regular,
                                      ))),
                        ),
                      ),
                      ValueListenableBuilder(
                        valueListenable: customSlipValid,
                        builder: (context, value, child) {
                          return Visibility(
                            visible: !customSlipValid.value,
                            child: Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                context
                                    .l10n()
                                    .swap_slip_range
                                    .format(['0.3', '50']),
                                style: context.cvColors().textError.s12W400,
                              ),
                            ),
                          );
                        },
                      )
                    ]
                  ]),
            ),
            Visibility(
                visible: selected,
                child: Positioned(
                  right: 0,
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxWeb3ItemSelectImg,
                    width: 30,
                    height: 30,
                  ),
                )),
          ],
        ));
  }
}
