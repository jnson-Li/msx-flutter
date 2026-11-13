import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_textfield_widget.dart';

import '../msx_controller/msx_xcard_apply_card_controller.dart';

class MSXXCardApplyCardPage extends StatelessWidget {
  final Map<String, dynamic>? arguments;
  const MSXXCardApplyCardPage({Key? key, this.arguments}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(MSXXCardApplyCardController());
    if (arguments != null) {
      controller.setArguments(arguments!);
    }
    final colors = context.cvColors();
    final l10n = context.l10n();

    return Scaffold(
      backgroundColor: colors.bgFirst,
      appBar: AppBar(
        title: Text(
          l10n.xcard_apply_title,
          style: context.fontTextStyle(
            fontSize: 18,
            color: colors.textFirst,
            fontWeight: MSXFontWeightXT.medium,
          ),
        ),
        backgroundColor: colors.bgFirst,
        elevation: 0,
        iconTheme: IconThemeData(color: colors.textFirst),
      ),
      body: SafeArea(
        child: Obx(() {
          return Column(
            children: [
              _buildStepIndicator(context, controller),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildStepContent(context, controller),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildStepIndicator(
      BuildContext context, MSXXCardApplyCardController controller) {
    final l10n = context.l10n();
    final isPhysical = controller.selectedBin['type'] == 'Physical';
    final isBind = controller.activationType.value == 'bind';

    int totalSteps = 0;
    if (isBind) {
      totalSteps = 3;
    } else if (isPhysical && !isBind) {
      totalSteps = 4;
    } else {
      totalSteps = 3;
    }

    String title = '';
    if (isPhysical && isBind) {
      if (controller.currentStep.value == 0) {
        title = l10n.xcard_step_select_cardholder;
      } else if (controller.currentStep.value == 1) {
        title = l10n.xcard_step_bind_card;
      } else if (controller.currentStep.value == 2) {
        title = l10n.xcard_step_bind_success;
      }
    } else if (isPhysical && !isBind) {
      if (controller.currentStep.value == 0) {
        title = l10n.xcard_step_select_cardholder;
      } else if (controller.currentStep.value == 1) {
        title = l10n.xcard_step_shipping_address;
      } else if (controller.currentStep.value == 2) {
        title = l10n.xcard_step_purchase_order;
      } else if (controller.currentStep.value == 3) {
        title = l10n.xcard_step_purchase_success;
      }
    } else {
      if (controller.currentStep.value == 0) {
        title = l10n.xcard_step_select_cardholder;
      } else if (controller.currentStep.value == 1) {
        title = l10n.xcard_step_purchase_order;
      } else if (controller.currentStep.value == 2) {
        title = l10n.xcard_step_purchase_success;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Text(
            '${l10n.xcard_step} ${controller.currentStep.value + 1} / $totalSteps',
            style: context.fontTextStyle(
              fontSize: 14,
              color: context.cvColors().textSecond,
              fontWeight: MSXFontWeightXT.regular,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: context.fontTextStyle(
              fontSize: 16,
              color: context.cvColors().primary,
              fontWeight: MSXFontWeightXT.medium,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepContent(
      BuildContext context, MSXXCardApplyCardController controller) {
    final isPhysical = controller.selectedBin['type'] == 'Physical';
    final isBind = controller.activationType.value == 'bind';
    final step = controller.currentStep.value;

    if (isBind) {
      switch (step) {
        case 0:
          return _buildStepOne(context, controller);
        case 1:
          return _buildBindCard(context, controller);
        case 2:
          return _buildSuccess(
              context, controller, context.l10n().xcard_step_bind_success);
        default:
          return const SizedBox.shrink();
      }
    } else if (!isBind && isPhysical) {
      switch (step) {
        case 0:
          return _buildStepOne(context, controller);
        case 1:
          return _buildStepTwo(context, controller);
        case 2:
          return _buildStepThree(context, controller);
        case 3:
          return _buildSuccess(
              context, controller, context.l10n().xcard_step_purchase_success);
        default:
          return const SizedBox.shrink();
      }
    } else {
      switch (step) {
        case 0:
          return _buildStepOne(context, controller);
        case 1:
          return _buildStepThree(context, controller);
        case 2:
          return _buildSuccess(
              context, controller, context.l10n().xcard_step_purchase_success);
        default:
          return const SizedBox.shrink();
      }
    }
  }

  Widget _buildStepOne(
      BuildContext context, MSXXCardApplyCardController controller) {
    if (controller.showNewCardholderForm.value) {
      return _buildNewCardholderForm(context, controller);
    }
    return _buildCardholderList(context, controller);
  }

  Widget _buildCardholderList(
      BuildContext context, MSXXCardApplyCardController controller) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.xcard_step_select_cardholder,
              style: context.fontTextStyle(
                  fontSize: 14,
                  color: colors.textSecond,
                  fontWeight: MSXFontWeightXT.regular),
            ),
            IconButton(
              icon: Icon(Icons.refresh, color: colors.textSecond),
              onPressed: () => controller.handleRefreshHolders(),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...controller.cardHolders.map((holder) {
          final isSelected = controller.selectedCardholder.value?['holderId'] ==
              holder['holderId'];
          return GestureDetector(
            onTap: () {
              if (holder['IsMatch'] == 2) return;
              controller.selectedCardholder.value = holder;
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(
                  color:
                      isSelected ? colors.primary : colors.bgStrokePrimaryLine,
                  width: isSelected ? 2 : 1,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Radio<String>(
                    value: holder['holderId'].toString(),
                    // ignore: deprecated_member_use
                    groupValue: controller.selectedCardholder.value?['holderId']
                        ?.toString(),
                    // ignore: deprecated_member_use
                    onChanged: (v) {
                      if (holder['IsMatch'] == 2) return;
                      controller.selectedCardholder.value = holder;
                    },
                    activeColor: colors.primary,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${holder['firstName']} ${holder['lastName']}',
                          style: context.fontTextStyle(
                              fontSize: 14,
                              color: colors.textFirst,
                              fontWeight: MSXFontWeightXT.medium),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${holder['email']} • ${holder['areaCode']}',
                          style: context.fontTextStyle(
                              fontSize: 12,
                              color: colors.textSecond,
                              fontWeight: MSXFontWeightXT.regular),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${holder['Mobile']}',
                          style: context.fontTextStyle(
                              fontSize: 12,
                              color: colors.textSecond,
                              fontWeight: MSXFontWeightXT.regular),
                        ),
                      ],
                    ),
                  ),
                  if (holder['status'] == 'reject')
                    TextButton(
                      onPressed: () {
                        controller.selectedCardholder.value = holder;
                        controller.editHolder.value = true;
                        controller.showNewCardholderForm.value = true;
                      },
                      child: Text(
                        l10n.xcard_btn_edit,
                        style: context.fontTextStyle(
                            fontSize: 14,
                            color: colors.primary,
                            fontWeight: MSXFontWeightXT.medium),
                      ),
                    ),
                ],
              ),
            ),
          );
        }).toList(),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () {
            controller.showNewCardholderForm.value = true;
            controller.editHolder.value = false;
          },
          icon: Icon(Icons.add, color: colors.primary),
          label: Text(
            l10n.xcard_btn_new_cardholder,
            style: context.fontTextStyle(
                fontSize: 14,
                color: colors.primary,
                fontWeight: MSXFontWeightXT.medium),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: colors.primary),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: controller.selectedCardholder.value == null
              ? null
              : () => controller.handleNext(),
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.primary,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: Text(
            l10n.xcard_btn_next,
            style: context.fontTextStyle(
                fontSize: 16,
                color: colors.bgFirst,
                fontWeight: MSXFontWeightXT.medium),
          ),
        ),
      ],
    );
  }

  // 新增/编辑持卡人表单区域：按当前多语言展示姓名、性别、出生日期、联系方式、账单地址及正反面证件照上传项
  Widget _buildNewCardholderForm(
      BuildContext context, MSXXCardApplyCardController controller) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    final notAvailableMsg =
        MSXGlobalTransferStrings.tr(context, 'xcard_feature_not_available');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildTextField(context,
            label: l10n.xcard_label_first_name,
            controller: controller.tcFirstName,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_first_name'),
            errorText: controller.newCardholderErrors['firstName']),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_last_name,
            controller: controller.tcLastName,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_last_name'),
            errorText: controller.newCardholderErrors['lastName']),
        const SizedBox(height: 16),
        _buildDropdown(context,
            label: l10n.xcard_label_gender,
            value: controller.newCardholder['gender'] == 0
                ? null
                : controller.newCardholder['gender'],
            items: [
              DropdownMenuItem(value: 1, child: Text(l10n.xcard_kyc_male)),
              DropdownMenuItem(value: 2, child: Text(l10n.xcard_kyc_female))
            ],
            onChanged: (v) => controller.newCardholder['gender'] = v,
            errorText: controller.newCardholderErrors['gender']),
        const SizedBox(height: 16),
        _buildDatePicker(context, controller),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: MSXGlobalTransferStrings.tr(
              context,
              'xcard_country_code_label',
            ),
            controller: TextEditingController(
                text: controller.newCardholder['countryCode']?.toString()),
            hint: '+81',
            errorText: controller.newCardholderErrors['countryCode'],
            onChanged: (v) => controller.newCardholder['countryCode'] = v),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_phone,
            controller: controller.tcPhone,
            hint: l10n.xcard_placeholder_phone,
            errorText: controller.newCardholderErrors['phoneNumber']),
        const SizedBox(height: 16),
        if (controller.emailRequired) ...[
          _buildTextField(context,
              label: l10n.xcard_label_email,
              controller: controller.tcEmail,
              hint: l10n.xcard_placeholder_email,
              errorText: controller.newCardholderErrors['email']),
          const SizedBox(height: 16),
        ],
        _buildTextField(context,
            label: l10n.xcard_label_country,
            controller: TextEditingController(
                text: controller.newCardholder['country']?.toString()),
            hint: MSXGlobalTransferStrings.tr(context, 'please_select_country'),
            errorText: controller.newCardholderErrors['country'],
            onChanged: (v) => controller.newCardholder['country'] = v),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_city,
            controller: TextEditingController(
                text: controller.newCardholder['city']?.toString()),
            hint: MSXGlobalTransferStrings.tr(context, 'enter_city'),
            errorText: controller.newCardholderErrors['city'],
            onChanged: (v) => controller.newCardholder['city'] = v),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_address,
            controller: controller.tcAddress,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_street_address'),
            errorText: controller.newCardholderErrors['address']),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_postal_code,
            controller: controller.tcPostalCode,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_postal_code'),
            errorText: controller.newCardholderErrors['postalCode']),
        const SizedBox(height: 16),
        _buildPhotoUpload(context,
            title: l10n.xcard_kyc_id_front_photo,
            imagePath: controller.holderPhotoPaths['obverse'], onTap: () {
          XCMToast.message(notAvailableMsg);
        }),
        _buildPhotoUpload(context,
            title: l10n.xcard_kyc_id_back_photo,
            imagePath: controller.holderPhotoPaths['reverse'], onTap: () {
          XCMToast.message(notAvailableMsg);
        }),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => controller.handlePrev(),
                child: Text(l10n.xcard_btn_cancel,
                    style: context.fontTextStyle(
                        fontSize: 14,
                        color: colors.textFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () => controller.handleNext(),
                style:
                    ElevatedButton.styleFrom(backgroundColor: colors.primary),
                child: Text(
                  controller.editHolder.value
                      ? (l10n.xcard_btn_update)
                      : (l10n.xcard_btn_create_continue),
                  style: context.fontTextStyle(
                      fontSize: 14,
                      color: colors.bgFirst,
                      fontWeight: MSXFontWeightXT.medium),
                ),
              ),
            ),
          ],
        )
      ],
    );
  }

  // 实体卡收货地址表单区域：按当前多语言展示收件人姓名、电话、邮箱、国家/地区/城市、邮编及详细地址
  Widget _buildStepTwo(
      BuildContext context, MSXXCardApplyCardController controller) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.xcard_step_shipping_address,
          style: context.fontTextStyle(
              fontSize: 16,
              color: colors.textFirst,
              fontWeight: MSXFontWeightXT.medium),
        ),
        const SizedBox(height: 20),
        _buildTextField(context,
            label: l10n.xcard_label_first_name,
            controller: controller.tcShippingFirstName,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_first_name'),
            errorText: controller.shippingAddressErrors['firstName']),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_last_name,
            controller: controller.tcShippingLastName,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_last_name'),
            errorText: controller.shippingAddressErrors['lastName']),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_phone,
            controller: controller.tcShippingPhone,
            hint: l10n.xcard_placeholder_phone,
            errorText: controller.shippingAddressErrors['phoneNumber']),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_email,
            controller: controller.tcShippingEmail,
            hint: l10n.xcard_placeholder_email,
            errorText: controller.shippingAddressErrors['email']),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_country,
            controller: TextEditingController(
                text: controller.shippingAddress['country']?.toString()),
            hint: MSXGlobalTransferStrings.tr(context, 'please_select_country'),
            errorText: controller.shippingAddressErrors['country'],
            onChanged: (v) => controller.shippingAddress['country'] = v),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_region,
            controller: TextEditingController(
                text: controller.shippingAddress['region']?.toString()),
            hint: MSXGlobalTransferStrings.tr(context, 'enter_state_province'),
            errorText: controller.shippingAddressErrors['region'],
            onChanged: (v) => controller.shippingAddress['region'] = v),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_city,
            controller: TextEditingController(
                text: controller.shippingAddress['city']?.toString()),
            hint: MSXGlobalTransferStrings.tr(context, 'enter_city'),
            errorText: controller.shippingAddressErrors['city'],
            onChanged: (v) => controller.shippingAddress['city'] = v),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_postal_code,
            controller: controller.tcShippingPostalCode,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_postal_code'),
            errorText: controller.shippingAddressErrors['postalCode']),
        const SizedBox(height: 16),
        _buildTextField(context,
            label: l10n.xcard_label_address,
            controller: controller.tcShippingAddress,
            hint: MSXGlobalTransferStrings.tr(context, 'enter_street_address'),
            errorText: controller.shippingAddressErrors['address']),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => controller.handlePrev(),
                child: Text(l10n.xcard_btn_prev,
                    style: context.fontTextStyle(
                        fontSize: 14,
                        color: colors.textFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () => controller.handleNext(),
                style:
                    ElevatedButton.styleFrom(backgroundColor: colors.primary),
                child: Text(l10n.xcard_btn_next,
                    style: context.fontTextStyle(
                        fontSize: 14,
                        color: colors.bgFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              ),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildStepThree(
      BuildContext context, MSXXCardApplyCardController controller) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.xcard_step_purchase_order,
          style: context.fontTextStyle(
              fontSize: 16,
              color: colors.textFirst,
              fontWeight: MSXFontWeightXT.medium),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              border: Border.all(color: colors.bgStrokePrimaryLine),
              borderRadius: BorderRadius.circular(8)),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.xcard_card_fee,
                      style: context.fontTextStyle(
                          fontSize: 14,
                          color: colors.textSecond,
                          fontWeight: MSXFontWeightXT.regular)),
                  Text('\$10.00',
                      style: context.fontTextStyle(
                          fontSize: 14,
                          color: colors.textFirst,
                          fontWeight: MSXFontWeightXT.medium)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => controller.handlePrev(),
                child: Text(l10n.xcard_btn_prev,
                    style: context.fontTextStyle(
                        fontSize: 14,
                        color: colors.textFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () => controller.handleSubmit(),
                style:
                    ElevatedButton.styleFrom(backgroundColor: colors.primary),
                child: Text(l10n.xcard_btn_submit_order,
                    style: context.fontTextStyle(
                        fontSize: 14,
                        color: colors.bgFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              ),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildBindCard(
      BuildContext context, MSXXCardApplyCardController controller) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller.tcBindCardNumber,
          decoration: InputDecoration(
            labelText: l10n.xcard_card_number,
            errorText: controller.bindCardNumberError.value.isEmpty
                ? null
                : controller.bindCardNumberError.value,
          ),
        ),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => controller.handlePrev(),
                child: Text(l10n.xcard_btn_prev,
                    style: context.fontTextStyle(
                        fontSize: 14,
                        color: colors.textFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () => controller.handleSubmit(),
                style:
                    ElevatedButton.styleFrom(backgroundColor: colors.primary),
                child: Text(l10n.xcard_btn_confirm_bind,
                    style: context.fontTextStyle(
                        fontSize: 14,
                        color: colors.bgFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              ),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildSuccess(BuildContext context,
      MSXXCardApplyCardController controller, String msg) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 40),
        Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            color: Colors.green, // or colors.primary
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check, color: Colors.white, size: 40),
        ),
        const SizedBox(height: 24),
        Text(
          msg,
          style: context.fontTextStyle(
              fontSize: 18,
              color: colors.textFirst,
              fontWeight: MSXFontWeightXT.medium),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.xcard_card_created_success,
          style: context.fontTextStyle(
              fontSize: 14,
              color: colors.textSecond,
              fontWeight: MSXFontWeightXT.regular),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 40),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Get.back(),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: Text(l10n.xcard_btn_view_cards,
                style: context.fontTextStyle(
                    fontSize: 16,
                    color: colors.bgFirst,
                    fontWeight: MSXFontWeightXT.medium)),
          ),
        )
      ],
    );
  }

  Widget _buildTextField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required String hint,
    required String? errorText,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 8),
        MSXTextFieldWidget(
          hintText: hint,
          controller: controller,
          onChanged: onChanged,
        ),
        if (errorText != null && errorText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              errorText,
              style: context.fontTextStyle(
                fontSize: 12,
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().textError,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDropdown(
    BuildContext context, {
    required String label,
    required dynamic value,
    required List<DropdownMenuItem> items,
    required Function(dynamic) onChanged,
    required String? errorText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: context.cvColors().borderSubtle),
            borderRadius: BorderRadius.circular(4),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton(
              isExpanded: true,
              value: value,
              items: items,
              onChanged: onChanged,
              dropdownColor: context.cvColors().bgFirst,
              style: context.fontTextStyle(
                fontSize: 14,
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().textFirst,
              ),
            ),
          ),
        ),
        if (errorText != null && errorText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              errorText,
              style: context.fontTextStyle(
                fontSize: 12,
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().textError,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildDatePicker(
      BuildContext context, MSXXCardApplyCardController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().xcard_kyc_placeholder_birthdate,
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: () async {
            DateTime? picked = await showDatePicker(
              context: context,
              initialDate: DateTime(1990),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              controller.newCardholder['birthDate'] =
                  '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
              controller.newCardholderErrors['birthDate'] = '';
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: context.cvColors().borderSubtle),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              controller.newCardholder['birthDate']?.toString().isNotEmpty ==
                      true
                  ? controller.newCardholder['birthDate'].toString()
                  : "YYYY-MM-DD",
              style: context.fontTextStyle(
                fontSize: 14,
                fontWeight: MSXFontWeightXT.regular,
                color: controller.newCardholder['birthDate']
                            ?.toString()
                            .isNotEmpty ==
                        true
                    ? context.cvColors().textFirst
                    : context.cvColors().textSecond,
              ),
            ),
          ),
        ),
        if (controller.newCardholderErrors['birthDate'] != null &&
            controller.newCardholderErrors['birthDate']!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              controller.newCardholderErrors['birthDate']!,
              style: context.fontTextStyle(
                fontSize: 12,
                fontWeight: MSXFontWeightXT.regular,
                color: context.cvColors().textError,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPhotoUpload(BuildContext context,
      {required String title, String? imagePath, required Function() onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: context.fontTextStyle(
              fontSize: 14,
              fontWeight: MSXFontWeightXT.medium,
              color: context.cvColors().textFirst,
            ),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onTap,
            child: Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: context.cvColors().borderSubtle),
                borderRadius: BorderRadius.circular(8),
              ),
              child: imagePath != null && imagePath.isNotEmpty
                  ? Image.network(imagePath, fit: BoxFit.cover)
                  : Center(
                      child: Icon(Icons.add_a_photo,
                          color: context.cvColors().textSecond),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
