import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_pay/msx_krw/msx_bank/msx_pay_krw_bank_controller.dart';
import 'package:msx/msx_pay/msx_krw/msx_dialog/msx_pay_krw_add_bank_code_dialog.dart';
import 'package:msx/msx_pay/msx_krw/msx_dialog/msx_pay_krw_tap_bank_info_dialog.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXPayKrwAddBankPage extends StatefulWidget {
  const MSXPayKrwAddBankPage({Key? key}) : super(key: key);

  @override
  State<MSXPayKrwAddBankPage> createState() => MSX_JuPayKrwAddBankPageState();
}

class MSX_JuPayKrwAddBankPageState extends State<MSXPayKrwAddBankPage> {
  final controller = Get.find<MSXPayKrwBankController>();

  // String selectedBank = '韩国001银行';

  initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.setupAddBankCard();
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().msx_pay_krw_addBankCard,
        ),
        body: Obx(() => controller.isLoadingAddBankCard.value
            ? _loadingShimmerWidget(context)
            : _getBody(context)));
  }

  Widget _getBody(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildLabel(context, context.l10n().msx_pay_krw_name),
                const SizedBox(height: 4),
                _buildReadOnlyField(context, controller.userAuth?.realName ?? '--'),
                const SizedBox(height: 20),
                _buildLabel(context, context.l10n().msx_pay_krw_bankName),
                const SizedBox(height: 4),
                _buildBankSelector(context),
                const SizedBox(height: 20),
                _buildLabel(context, context.l10n().msx_pay_krw_bankAccountNumber),
                const SizedBox(height: 4),
                _buildTextField(context,
                    controller: controller.accountNumberController,
                    hint: context.l10n().msx_pay_krw_enterBankAccountNumber,
                    onlyNumberInput: true),
                const SizedBox(height: 20),
                _buildLabel(context, context.l10n().msx_pay_krw_payerCity),
                const SizedBox(height: 4),
                _buildTextField(
                  context,
                  controller: controller.cityController,
                  hint: context.l10n().msx_pay_krw_enterPayerCity,
                  nonChineseInput: true
                ),
                const SizedBox(height: 20),
                _buildLabel(context, context.l10n().msx_pay_krw_payerAddress),
                const SizedBox(height: 4),
                _buildTextField(
                  context,
                  controller: controller.addressController,
                  hint: context.l10n().msx_pay_krw_enterPayerAddress,
                  nonChineseInput: true
                ),
              ],
            ),
          ),
        ),
        InkWell(
            onTap: () async {
              if (!controller.isEnableAddBankCard.value) return;
              // check bank account just number text
              if (!controller.accountNumberController.text.isNum) {
                XCMToast.error(context.l10n().msx_pay_enter_bank_number_tip);
                return;
              }
              final result = await controller.addCard();
              if (result == true) {
                controller.refreshCards(init: false);
                context.pop();
                return;
              } else if (result == false)
                //激活弹框
                showKrwAddBankCardCodeDialog(context, (sheetContext, code) async {
                  final tmp = await controller.verifyCard(code, (error) {
                    if (error.message == 'FAIT_BANK_1014') {
                      Navigator.of(sheetContext).pop();
                    }
                    return false;
                  });
                  if (tmp) {
                    controller.refreshCards(init: true);
                    sheetContext.pop();
                    context.pop();
                  }
                });
            },
            child: Obx(() => Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              decoration: BoxDecoration(
                color: controller.isEnableAddBankCard.value
                    ? context.cvColors().bgInversePrimary
                    : context.cvColors().bgDisable,
                borderRadius: BorderRadius.circular(26),
              ),
              width: double.infinity,
              height: 48,
              alignment: Alignment.center,
              child: Text(
                context.l10n().add,
                style: controller.isEnableAddBankCard.value
                    ? context.cvColors().textInverseMain.s16W500
                    : context.cvColors().textDisable.s16W500,
              ),
            ))),
        // const SizedBox(height: 16),
        Platform.isIOS ? const SizedBox(height: 12) : const SizedBox(height: 0),
      ],
    ).intoPadding(padding: EdgeInsets.only( left: MSXUIConstants.commonPageMarginPro,
        right: MSXUIConstants.commonPageMarginPro,
        top: 12,
        bottom: kJCScreenUtil.sheetBottomPadding));
  }

  Widget _buildLabel(BuildContext context, String text) {
    return Text(
      text,
      style: context.cvColors().textFirst.s14W400,
    );
  }

  Widget _buildReadOnlyField(BuildContext context, String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.cvColors().bgInput,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text, style: context.cvColors().textFirst.s14W500),
    );
  }

  Widget _buildBankSelector(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.cvColors().bgInput,
        borderRadius: BorderRadius.circular(8),
      ),
      child: InkWell(
        onTap: () {
          showKrwTapBankInfoDialog(context, (bankInfo) {
            controller.addBankInfo.value = bankInfo;
            controller.updateAddBankCardEnableState();
            context.pop();
          });
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Obx(() => Text(
                  controller.addBankInfo.value?.bankName ?? context.l10n().msx_pay_krw_pleaseSelect,
                  style: context.cvColors().textFirst.s14W500,
                )),
            SvgPicture.asset(
                context.asset(
                  MsximageAsset.assetSvgMsxJupayCategoryDropdown,
                ),
                width: 14,
                height: 14),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required TextEditingController controller,
    required String hint,
    bool onlyNumberInput = false,
    bool nonChineseInput=false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: context.cvColors().bgInput,
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: controller,
        style: context.cvColors().textFirst.s14W500,
        inputFormatters:_getInputFormatters(onlyNumberInput,nonChineseInput),
        keyboardType: onlyNumberInput ? TextInputType.number : null,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: context.cvColors().textSecond.s14W500,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  List<TextInputFormatter>? _getInputFormatters(bool onlyNumberInput,bool nonChineseInput){
      if(onlyNumberInput){
        return [FilteringTextInputFormatter.allow(RegExp(r'[0-9]'))];
      }else if(nonChineseInput){
        return [FilteringTextInputFormatter.allow(RegExp(r'[^\u4e00-\u9fa5]+'))];

      }else{
        [];
      }
  }

  Widget _loadingShimmerWidget(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel(context, context.l10n().msx_pay_krw_name),
                  const SizedBox(height: 4),
                  _placeholderWidget(context),
                  const SizedBox(height: 20),
                  _buildLabel(context, context.l10n().msx_pay_krw_bankName),
                  const SizedBox(height: 4),
                  _placeholderWidget(context),
                  const SizedBox(height: 20),
                  _buildLabel(context, context.l10n().msx_pay_krw_bankAccountNumber),
                  const SizedBox(height: 4),
                  _placeholderWidget(context),
                  const SizedBox(height: 20),
                  _buildLabel(context, context.l10n().msx_pay_krw_payerCity),
                  const SizedBox(height: 4),
                  _placeholderWidget(context),
                  const SizedBox(height: 20),
                  _buildLabel(context, context.l10n().msx_pay_krw_payerAddress),
                  const SizedBox(height: 4),
                  _placeholderWidget(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _placeholderWidget(BuildContext context) {
  return ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(8),
      ),
    ).intoShimmer(context),
  );
}
