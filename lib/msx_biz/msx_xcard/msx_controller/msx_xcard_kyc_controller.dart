import 'dart:io';
import 'package:dio/dio.dart' as dio;
import 'package:image_picker/image_picker.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';

class MSXXCardKycController extends GetxController {
  final MSXXCardRepository _repository = MSXXCardRepository();
  final ImagePicker _picker = ImagePicker();

  var currentStep = 0.obs;
  var kycStatus =
      0.obs; // 0: not submitted, 1: reviewing, 2: approved, 3: rejected
  var uploading = false.obs;
  var submitting = false.obs;

  // Step 1: Basic Info
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  var gender = 0.obs; // 1: male, 2: female
  var birthDate = Rxn<DateTime>();

  var firstNameError = ''.obs;
  var lastNameError = ''.obs;
  var genderError = ''.obs;
  var birthDateError = ''.obs;

  // Step 2: Document Info
  var documentType = 0.obs; // 1: ID, 2: Passport
  final documentNumberController = TextEditingController();
  var countryCode = ''.obs;

  var documentTypeError = ''.obs;
  var documentNumberError = ''.obs;
  var countryError = ''.obs;

  // Step 3: Photos (Files for preview, Paths for submission)
  var frontPhoto = Rxn<File>();
  var backPhoto = Rxn<File>();
  var personPhoto = Rxn<File>();

  var frontPhotoPath = ''.obs;
  var backPhotoPath = ''.obs;
  var personPhotoPath = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchKycStatus();
  }

  @override
  void onClose() {
    firstNameController.dispose();
    lastNameController.dispose();
    documentNumberController.dispose();
    super.onClose();
  }

  Future<void> fetchKycStatus() async {
    try {
      final response = await _repository.stockKycStatus();
      if (response != null) {
        kycStatus.value = int.tryParse(response.toString()) ?? 0;
        if (kycStatus.value == 1 || kycStatus.value == 2) {
          currentStep.value = 3;
        } else {
          currentStep.value = 0;
        }
      } else {
        currentStep.value = 0;
      }
    } catch (e) {
      currentStep.value = 0;
    }
  }

  void handleNext() {
    if (currentStep.value == 0) {
      if (!validateStepOne()) return;
    } else if (currentStep.value == 1) {
      if (!validateStepTwo()) return;
    } else if (currentStep.value == 2) {
      if (!validateStepThree()) return;
      handleSubmit();
      return;
    }
    currentStep.value++;
  }

  void handlePrev() {
    if (currentStep.value > 0) {
      currentStep.value--;
    }
  }

  bool validateStepOne() {
    bool isValid = true;
    final l10n = Get.context!.l10n();
    String firstNameLabel = l10n.xcard_label_first_name;
    String lastNameLabel = l10n.xcard_label_last_name;

    // 校验名与姓（对齐全局开卡多语言错误文案：必填、格式、最小 2 字符、最大 50 字符）
    String fName = firstNameController.text.trim();
    if (fName.isEmpty) {
      firstNameError.value = l10n.xcard_error_field_required(firstNameLabel);
      isValid = false;
    } else if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(fName)) {
      firstNameError.value = l10n.xcard_error_name_format(firstNameLabel);
      isValid = false;
    } else if (fName.length < 2) {
      firstNameError.value = l10n.xcard_error_name_min_length(firstNameLabel);
      isValid = false;
    } else if (fName.length > 50) {
      firstNameError.value = l10n.xcard_error_name_max_length(firstNameLabel);
      isValid = false;
    } else {
      firstNameError.value = '';
    }

    // Last Name
    String lName = lastNameController.text.trim();
    if (lName.isEmpty) {
      lastNameError.value = l10n.xcard_error_field_required(lastNameLabel);
      isValid = false;
    } else if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(lName)) {
      lastNameError.value = l10n.xcard_error_name_format(lastNameLabel);
      isValid = false;
    } else if (lName.length < 2) {
      lastNameError.value = l10n.xcard_error_name_min_length(lastNameLabel);
      isValid = false;
    } else if (lName.length > 50) {
      lastNameError.value = l10n.xcard_error_name_max_length(lastNameLabel);
      isValid = false;
    } else {
      lastNameError.value = '';
    }

    // Gender
    if (gender.value == 0) {
      genderError.value = l10n.xcard_kyc_select_gender;
      isValid = false;
    } else {
      genderError.value = '';
    }

    // Birth Date
    if (birthDate.value == null) {
      birthDateError.value = l10n.xcard_error_birthdate_required;
      isValid = false;
    } else {
      final today = DateTime.now();
      int age = today.year - birthDate.value!.year;
      if (today.month < birthDate.value!.month ||
          (today.month == birthDate.value!.month &&
              today.day < birthDate.value!.day)) {
        age--;
      }
      if (age < 18) {
        birthDateError.value = l10n.xcard_error_age_min;
        isValid = false;
      } else if (age > 120) {
        birthDateError.value = l10n.xcard_error_birthdate_invalid;
        isValid = false;
      } else {
        birthDateError.value = '';
      }
    }

    return isValid;
  }

  bool validateStepTwo() {
    bool isValid = true;
    final l10n = Get.context!.l10n();

    // Document Type
    if (documentType.value == 0) {
      documentTypeError.value = l10n.xcard_kyc_select_document_type;
      isValid = false;
    } else {
      documentTypeError.value = '';
    }

    // Country
    if (countryCode.value.isEmpty) {
      countryError.value = l10n.xcard_kyc_select_country_error;
      isValid = false;
    } else {
      countryError.value = '';
    }

    // Document Number
    String docNum = documentNumberController.text.trim();
    if (docNum.isEmpty) {
      documentNumberError.value = l10n.xcard_kyc_error_document_number;
      isValid = false;
    } else if (documentType.value == 1) {
      // ID Card
      if (!RegExp(r'^[a-zA-Z0-9]{6,20}$').hasMatch(docNum)) {
        documentNumberError.value = l10n.xcard_kyc_error_id_format;
        isValid = false;
      } else {
        documentNumberError.value = '';
      }
    } else if (documentType.value == 2) {
      // Passport
      if (!RegExp(r'^[a-zA-Z0-9]{6,20}$').hasMatch(docNum)) {
        documentNumberError.value = l10n.xcard_kyc_error_passport_format;
        isValid = false;
      } else {
        documentNumberError.value = '';
      }
    }

    return isValid;
  }

  bool validateStepThree() {
    final l10n = Get.context!.l10n();
    bool isPassport = documentType.value == 2;
    if (isPassport) {
      if (frontPhotoPath.value.isEmpty || personPhotoPath.value.isEmpty) {
        XCMToast.message(l10n.xcard_kyc_msg_upload_passport_person);
        return false;
      }
    } else {
      if (frontPhotoPath.value.isEmpty ||
          backPhotoPath.value.isEmpty ||
          personPhotoPath.value.isEmpty) {
        XCMToast.message(l10n.xcard_kyc_msg_upload_all_photos);
        return false;
      }
    }
    return true;
  }

  bool isSubmitDisabled() {
    if (uploading.value || submitting.value) return true;
    bool isPassport = documentType.value == 2;
    if (isPassport) {
      return frontPhotoPath.value.isEmpty || personPhotoPath.value.isEmpty;
    }
    return frontPhotoPath.value.isEmpty ||
        backPhotoPath.value.isEmpty ||
        personPhotoPath.value.isEmpty;
  }

  Future<void> pickAndUploadPhoto(int type, ImageSource source) async {
    // type: 1 = front, 2 = back, 3 = person
    try {
      final XFile? image =
          await _picker.pickImage(source: source, imageQuality: 50);
      if (image == null) return;

      uploading.value = true;
      File imageFile = File(image.path);

      // Update preview immediately
      if (type == 1) frontPhoto.value = imageFile;
      if (type == 2) backPhoto.value = imageFile;
      if (type == 3) personPhoto.value = imageFile;

      dio.FormData formData = dio.FormData.fromMap({
        "photo":
            await dio.MultipartFile.fromFile(image.path, filename: image.name)
      });

      final response = await _repository.stockKycNewUpload(formData);
      if (response != null) {
        String path = response.toString();
        if (type == 1) frontPhotoPath.value = path;
        if (type == 2) backPhotoPath.value = path;
        if (type == 3) personPhotoPath.value = path;
        XCMToast.message(Get.context!.l10n().xcard_kyc_msg_upload_success);
      }
    } catch (e) {
      XCMToast.message(Get.context!.l10n().xcard_kyc_msg_upload_retry);
      _clearPhotoPreview(type);
    } finally {
      uploading.value = false;
    }
  }

  void _clearPhotoPreview(int type) {
    if (type == 1) {
      frontPhoto.value = null;
      frontPhotoPath.value = '';
    } else if (type == 2) {
      backPhoto.value = null;
      backPhotoPath.value = '';
    } else if (type == 3) {
      personPhoto.value = null;
      personPhotoPath.value = '';
    }
  }

  void removePhoto(int type) {
    _clearPhotoPreview(type);
  }

  Future<void> handleSubmit() async {
    if (!validateStepThree()) return;

    final l10n = Get.context!.l10n();
    bool isPassport = documentType.value == 2;

    try {
      submitting.value = true;
      String birthDateStr = '';
      if (birthDate.value != null) {
        birthDateStr =
            '${birthDate.value!.year}-${birthDate.value!.month.toString().padLeft(2, '0')}-${birthDate.value!.day.toString().padLeft(2, '0')}';
      }

      Map<String, dynamic> params = {
        'country_code': countryCode.value,
        'name': firstNameController.text.trim(),
        'family_name': lastNameController.text.trim(),
        'gender': gender.value,
        'birthday': birthDateStr,
        'certificate_type': documentType.value,
        'certificate_number': documentNumberController.text.trim(),
        'obverse': frontPhotoPath.value,
        'reverse': isPassport ? frontPhotoPath.value : backPhotoPath.value,
        'my_picture': personPhotoPath.value,
      };

      final response = await _repository.stockKycApply(params);
      if (response != null) {
        XCMToast.message(l10n.xcard_kyc_msg_submit_success);
        currentStep.value = 3; // Go to success/pending step
      }
    } catch (e) {
      XCMToast.message(l10n.xcard_msg_submit_failed);
    } finally {
      submitting.value = false;
    }
  }
}
