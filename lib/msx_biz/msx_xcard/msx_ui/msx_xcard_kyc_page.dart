import 'dart:io';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_kyc_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_common/msx_textfield_widget.dart';

class MSXXCardKycPage extends StatefulWidget {
  const MSXXCardKycPage({Key? key}) : super(key: key);

  @override
  State<MSXXCardKycPage> createState() => _MSXXCardKycPageState();
}

class _MSXXCardKycPageState extends State<MSXXCardKycPage> {
  final MSXXCardKycController controller = Get.put(MSXXCardKycController());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().xcard_kyc_confirm_identity),
      backgroundColor: context.cvColors().bgFirst,
      body: Obx(() {
        if (controller.currentStep.value == 3) {
          return _buildSuccessStep(context);
        }
        return Column(
          children: [
            _buildStepper(context),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: _buildStepContent(context),
              ),
            ),
            _buildBottomButtons(context),
          ],
        );
      }),
    );
  }

  Widget _buildStepper(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStepDot(0),
          _buildStepLine(),
          _buildStepDot(1),
          _buildStepLine(),
          _buildStepDot(2),
        ],
      ),
    );
  }

  Widget _buildStepDot(int step) {
    bool isActive = controller.currentStep.value >= step;
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive
            ? context.cvColors().primary
            : context.cvColors().bgStrokePrimaryLine,
      ),
      child: Center(
        child: Text(
          '${step + 1}',
          style: context.fontTextStyle(
            fontSize: 14,
            fontWeight: MSXFontWeightXT.medium,
            color: isActive ? Colors.white : context.cvColors().textSecond,
          ),
        ),
      ),
    );
  }

  Widget _buildStepLine() {
    return Container(
      width: 40,
      height: 2,
      color: context.cvColors().bgStrokePrimaryLine,
    );
  }

  Widget _buildStepContent(BuildContext context) {
    switch (controller.currentStep.value) {
      case 0:
        return _buildStepOne(context);
      case 1:
        return _buildStepTwo(context);
      case 2:
        return _buildStepThree(context);
      default:
        return const SizedBox();
    }
  }

  Widget _buildStepOne(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().xcard_kyc_basic_info,
          style: context.fontTextStyle(
            fontSize: 16,
            fontWeight: MSXFontWeightXT.medium2,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context,
          label: context.l10n().xcard_label_first_name,
          controller: controller.firstNameController,
          hint: context.l10n().xcard_kyc_placeholder_name,
          errorText: controller.firstNameError.value,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context,
          label: context.l10n().xcard_label_last_name,
          controller: controller.lastNameController,
          hint: context.l10n().xcard_kyc_placeholder_name,
          errorText: controller.lastNameError.value,
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          context,
          label: context.l10n().xcard_kyc_gender,
          value: controller.gender.value == 0 ? null : controller.gender.value,
          items: [
            DropdownMenuItem(
                value: 1, child: Text(context.l10n().xcard_kyc_male)),
            DropdownMenuItem(
                value: 2, child: Text(context.l10n().xcard_kyc_female)),
          ],
          onChanged: (val) {
            controller.gender.value = val as int;
            controller.genderError.value = '';
          },
          errorText: controller.genderError.value,
        ),
        const SizedBox(height: 16),
        _buildDatePicker(context),
      ],
    );
  }

  Widget _buildStepTwo(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().xcard_kyc_document_type,
          style: context.fontTextStyle(
            fontSize: 16,
            fontWeight: MSXFontWeightXT.medium2,
            color: context.cvColors().textFirst,
          ),
        ),
        const SizedBox(height: 16),
        _buildDropdown(
          context,
          label: context.l10n().xcard_kyc_select_document_type,
          value: controller.documentType.value == 0
              ? null
              : controller.documentType.value,
          items: [
            DropdownMenuItem(
                value: 1, child: Text(context.l10n().xcard_kyc_id_card)),
            DropdownMenuItem(
                value: 2, child: Text(context.l10n().xcard_kyc_passport)),
          ],
          onChanged: (val) {
            controller.documentType.value = val as int;
            controller.documentTypeError.value = '';
          },
          errorText: controller.documentTypeError.value,
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context,
          label: context.l10n().xcard_kyc_select_country,
          controller: TextEditingController(text: controller.countryCode.value),
          hint: MSXGlobalTransferStrings.tr(context, 'please_select_country'),
          errorText: controller.countryError.value,
          onChanged: (val) {
            controller.countryCode.value = val;
            controller.countryError.value = '';
          },
        ),
        const SizedBox(height: 16),
        _buildTextField(
          context,
          label: context.l10n().xcard_kyc_document_number,
          controller: controller.documentNumberController,
          hint: context.l10n().xcard_kyc_placeholder_document,
          errorText: controller.documentNumberError.value,
        ),
      ],
    );
  }

  Widget _buildStepThree(BuildContext context) {
    bool isPassport = controller.documentType.value == 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildPhotoUpload(
          context,
          title: isPassport
              ? context.l10n().xcard_kyc_passport_photo
              : context.l10n().xcard_kyc_id_front_photo,
          type: 1,
          photoFile: controller.frontPhoto.value,
        ),
        if (!isPassport)
          _buildPhotoUpload(
            context,
            title: context.l10n().xcard_kyc_id_back_photo,
            type: 2,
            photoFile: controller.backPhoto.value,
          ),
        _buildPhotoUpload(
          context,
          title: context.l10n().xcard_kyc_person_photo,
          type: 3,
          photoFile: controller.personPhoto.value,
        ),
      ],
    );
  }

  Widget _buildSuccessStep(BuildContext context) {
    bool approved = controller.kycStatus.value == 2;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            approved ? Icons.check_circle : Icons.hourglass_empty,
            color: context.cvColors().primary,
            size: 64,
          ),
          const SizedBox(height: 24),
          Text(
            approved
                ? context.l10n().xcard_kyc_status_approved
                : context.l10n().xcard_kyc_status_uploaded,
            style: context.fontTextStyle(
              fontSize: 18,
              fontWeight: MSXFontWeightXT.medium,
              color: context.cvColors().textFirst,
            ),
          ),
          if (!approved)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Text(
                context.l10n().xcard_kyc_status_reviewing,
                style: context.fontTextStyle(
                  fontSize: 14,
                  fontWeight: MSXFontWeightXT.regular,
                  color: context.cvColors().textSecond,
                ),
              ),
            ),
          const SizedBox(height: 48),
          SizedBox(
              width: 200,
              child: ElevatedButton(
                  onPressed: () => Get.back() as void Function()?,
                  child: Text(context.l10n().xcard_kyc_btn_got_it))),
        ],
      ),
    );
  }

  Widget _buildPhotoUpload(BuildContext context,
      {required String title, required int type, required File? photoFile}) {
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
            onTap: () {
              // Show bottom sheet to pick source
              Get.bottomSheet(
                Container(
                  color: context.cvColors().bgFirst,
                  child: Wrap(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.camera),
                        title: Text(
                          MSXGlobalTransferStrings.tr(context, 'take_photo'),
                        ),
                        onTap: () {
                          Get.back();
                          controller.pickAndUploadPhoto(
                              type, ImageSource.camera);
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.photo_album),
                        title: Text(
                          MSXGlobalTransferStrings.tr(
                            context,
                            'choose_from_gallery',
                          ),
                        ),
                        onTap: () {
                          Get.back();
                          controller.pickAndUploadPhoto(
                              type, ImageSource.gallery);
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
            child: Container(
              height: 150,
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: context.cvColors().borderSubtle),
                borderRadius: BorderRadius.circular(8),
              ),
              child: photoFile != null
                  ? Image.file(photoFile, fit: BoxFit.cover)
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

  Widget _buildTextField(
    BuildContext context, {
    required String label,
    required TextEditingController controller,
    required String hint,
    required String errorText,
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
        if (errorText.isNotEmpty)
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
    required String errorText,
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
        if (errorText.isNotEmpty)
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

  Widget _buildDatePicker(BuildContext context) {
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
              initialDate: DateTime(2000),
              firstDate: DateTime(1900),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              controller.birthDate.value = picked;
              controller.birthDateError.value = '';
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
              controller.birthDate.value != null
                  ? '${controller.birthDate.value!.year}-${controller.birthDate.value!.month.toString().padLeft(2, '0')}-${controller.birthDate.value!.day.toString().padLeft(2, '0')}'
                  : 'YYYY-MM-DD',
              style: context.fontTextStyle(
                fontSize: 14,
                fontWeight: MSXFontWeightXT.regular,
                color: controller.birthDate.value != null
                    ? context.cvColors().textFirst
                    : context.cvColors().textSecond,
              ),
            ),
          ),
        ),
        if (controller.birthDateError.value.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              controller.birthDateError.value,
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

  Widget _buildBottomButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          if (controller.currentStep.value > 0)
            Expanded(
              child: OutlinedButton(
                  onPressed: controller.handlePrev as void Function()?,
                  child: Text(context.l10n().xcard_btn_prev)),
            ),
          if (controller.currentStep.value > 0) const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton(
                onPressed: controller.isSubmitDisabled()
                    ? null
                    : controller.handleNext as void Function()?,
                child: controller.submitting.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(controller.currentStep.value == 2
                        ? context.l10n().xcard_kyc_btn_submit
                        : (context.l10n().xcard_btn_next))),
          ),
        ],
      ),
    );
  }
}
