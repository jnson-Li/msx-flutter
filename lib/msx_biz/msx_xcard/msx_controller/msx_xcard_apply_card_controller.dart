import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_common/msx_common_export.dart';

import '../msx_repository/msx_xcard_repository.dart';

class MSXXCardApplyCardController extends GetxController {
  MSXXCardApplyCardController({MSXXCardRepository? repository})
      : _repository = repository ?? MSXXCardRepository();

  final MSXXCardRepository _repository;

  // State
  var currentStep = 0.obs;
  var activationType = 'bind'.obs; // 'new' or 'bind'
  var selectedBin = {}.obs;

  var cardHolders = <Map<String, dynamic>>[].obs;
  var availableCardHolders = <Map<String, dynamic>>[].obs;
  var cardHoldersLoaded = false.obs;

  var selectedCardholder = Rxn<Map<String, dynamic>>();
  var showNewCardholderForm = false.obs;
  var editHolder = false.obs;

  var verifyHolderLoading = false.obs;
  var refreshHoldersLoading = false.obs;
  var nextLoading = false.obs;
  var holderUploading = false.obs;

  var bindCardNumber = ''.obs;
  var autoBindCardNumber = false.obs;
  var bindCardNumberError = ''.obs;

  // New/Edit Cardholder
  var newCardholder = {
    'firstName': '',
    'lastName': '',
    'gender': 1,
    'birthDate': '1990-01-01',
    'countryCode': '+81',
    'phoneNumber': '',
    'email': '',
    'country': 'JP',
    'city': 'JP-27-C01',
    'postalCode': '',
    'address': '',
    'holderId': '',
  }.obs;

  var newCardholderErrors = {
    'firstName': '',
    'lastName': '',
    'gender': '',
    'obverse': '',
    'reverse': '',
    'birthDate': '',
    'phoneNumber': '',
    'email': '',
    'country': '',
    'city': '',
    'postalCode': '',
    'address': '',
  }.obs;

  var holderPhotos = {
    'obversePreview': '',
    'reversePreview': '',
  }.obs;

  var holderPhotoPaths = {
    'obverse': '',
    'reverse': '',
  }.obs;

  // Shipping Address
  var shippingAddress = {
    'firstName': '',
    'lastName': '',
    'countryCode': '',
    'phoneNumber': '',
    'email': '',
    'country': '',
    'region': '',
    'city': '',
    'postalCode': '',
    'address': '',
  }.obs;

  var shippingAddressErrors = {
    'firstName': '',
    'lastName': '',
    'phoneNumber': '',
    'email': '',
    'country': '',
    'region': '',
    'city': '',
    'postalCode': '',
    'address': '',
  }.obs;

  var initialAmount = ''.obs;
  var buyCardNum = 1.obs;

  String? activationCardNumber;
  var cardHolderTemplate = Rxn<Map<String, dynamic>>();

  // TextEditingControllers
  final tcFirstName = TextEditingController();
  final tcLastName = TextEditingController();
  final tcEmail = TextEditingController();
  final tcPhone = TextEditingController();
  final tcAddress = TextEditingController();
  final tcPostalCode = TextEditingController();

  final tcShippingFirstName = TextEditingController();
  final tcShippingLastName = TextEditingController();
  final tcShippingPhone = TextEditingController();
  final tcShippingEmail = TextEditingController();
  final tcShippingAddress = TextEditingController();
  final tcShippingPostalCode = TextEditingController();

  final tcBindCardNumber = TextEditingController();

  @override
  void onInit() {
    super.onInit();

    // Listen to TextEditingControllers to update maps
    tcFirstName
        .addListener(() => newCardholder['firstName'] = tcFirstName.text);
    tcLastName.addListener(() => newCardholder['lastName'] = tcLastName.text);
    tcEmail.addListener(() => newCardholder['email'] = tcEmail.text);
    tcPhone.addListener(() => newCardholder['phoneNumber'] = tcPhone.text);
    tcAddress.addListener(() => newCardholder['address'] = tcAddress.text);
    tcPostalCode
        .addListener(() => newCardholder['postalCode'] = tcPostalCode.text);

    tcShippingFirstName.addListener(
        () => shippingAddress['firstName'] = tcShippingFirstName.text);
    tcShippingLastName.addListener(
        () => shippingAddress['lastName'] = tcShippingLastName.text);
    tcShippingPhone.addListener(
        () => shippingAddress['phoneNumber'] = tcShippingPhone.text);
    tcShippingEmail
        .addListener(() => shippingAddress['email'] = tcShippingEmail.text);
    tcShippingAddress
        .addListener(() => shippingAddress['address'] = tcShippingAddress.text);
    tcShippingPostalCode.addListener(
        () => shippingAddress['postalCode'] = tcShippingPostalCode.text);

    tcBindCardNumber
        .addListener(() => bindCardNumber.value = tcBindCardNumber.text);
  }

  bool _isArgsSet = false;
  void setArguments(Map<String, dynamic> args) {
    if (_isArgsSet) return;
    _isArgsSet = true;
    if (args['bin'] != null) {
      selectedBin.value = args['bin'];
    }
    if (args['activationType'] != null) {
      activationType.value = args['activationType'];
    }
    if (args['cardNumber'] != null) {
      activationCardNumber = args['cardNumber'];
    }
    _initData();
  }

  void _initData() {
    ongetCardHolders();
    ongetCardHolderTemplate();
    fetchCardNumber();
  }

  Future<void> fetchCardNumber() async {
    try {
      if (activationCardNumber != null && activationCardNumber!.isNotEmpty) {
        tcBindCardNumber.text = activationCardNumber!;
        autoBindCardNumber.value = true;
        return;
      }
      final response = await _repository.getCardNumber({});
      if (response != null) {
        String cardNumber = response.toString();
        // Replace regex: /(\d{4})(?=\d)/g, '$1 '
        String formatted = '';
        for (int i = 0; i < cardNumber.length; i++) {
          formatted += cardNumber[i];
          if ((i + 1) % 4 == 0 && i != cardNumber.length - 1) {
            formatted += ' ';
          }
        }
        tcBindCardNumber.text = formatted;
      }
    } catch (e) {
      debugPrint('fetchCardNumber failed: $e');
    }
  }

  Future<void> ongetCardHolderTemplate() async {
    try {
      final response = await _repository.xcardCardHolderTemplate({});
      if (response != null) {
        cardHolderTemplate.value = response;

        newCardholder['firstName'] = response['firstName'] ?? '';
        tcFirstName.text = newCardholder['firstName'].toString();
        newCardholder['lastName'] = response['lastName'] ?? '';
        tcLastName.text = newCardholder['lastName'].toString();
        newCardholder['email'] = response['email'] ?? '';
        tcEmail.text = newCardholder['email'].toString();
        newCardholder['phoneNumber'] = response['phoneNumber'] ?? '';
        tcPhone.text = newCardholder['phoneNumber'].toString();
        newCardholder['address'] = response['address'] ?? '';
        tcAddress.text = newCardholder['address'].toString();
        newCardholder['postalCode'] = response['postalCode'] ?? '';
        tcPostalCode.text = newCardholder['postalCode'].toString();
        newCardholder['lastName'] = response['lastName'] ?? '';
        newCardholder['address'] = response['address'] ?? '';
        newCardholder['phoneNumber'] = response['mobile'] ?? '';
        newCardholder['postalCode'] = response['postCode'] ?? '';
      }
    } catch (e) {
      debugPrint('ongetCardHolderTemplate failed: $e');
    }
  }

  Future<bool> ongetCardHolders() async {
    try {
      final response = await _repository.getCardHolders({
        "pageIndex": 1,
        "pageSize": 100,
        "card_type_id": selectedBin['cardTypeId'],
        "cardNumber": activationCardNumber,
      });
      if (response != null) {
        final List list = response['list'] ?? [];
        final deduped = <Map<String, dynamic>>[];
        final seen = <String>{};
        for (var i = 0; i < list.length; i++) {
          final h = list[i] as Map<String, dynamic>;
          final key =
              h['merchantOrderNo'] ?? h['holderId']?.toString() ?? 'i-$i';
          if (!seen.contains(key)) {
            seen.add(key);
            deduped.add(h);
          }
        }
        cardHolders.value = deduped;
        availableCardHolders.value =
            deduped.where((h) => h['IsMatch'] == 1).toList();
        cardHoldersLoaded.value = true;
        return true;
      }
    } catch (e) {
      debugPrint('ongetCardHolders failed: $e');
    }
    return false;
  }

  Future<void> handleRefreshHolders() async {
    if (refreshHoldersLoading.value) return;
    refreshHoldersLoading.value = true;
    try {
      final success = await ongetCardHolders();
      if (success) {
        // XCMToast.message(tl.msg_holders_refresh_success)
        XCMToast.message(Get.context!.l10n().set_success);
      }
    } finally {
      refreshHoldersLoading.value = false;
    }
  }

  bool get emailRequired => cardHolders.isNotEmpty;

  String validateName(String value, String fieldName) {
    if (value.trim().isEmpty) {
      return Get.context!.l10n().xcard_error_field_required(fieldName);
    }
    final nameRegex = RegExp(r'^[a-zA-Z\s]+$');
    if (!nameRegex.hasMatch(value)) {
      return Get.context!.l10n().xcard_error_name_format(fieldName);
    }
    if (value.length < 2) {
      return Get.context!.l10n().xcard_error_name_min_length(fieldName);
    }
    if (value.length > 50) {
      return Get.context!.l10n().xcard_error_name_max_length(fieldName);
    }
    return '';
  }

  String validateBirthDate(String value) {
    if (value.isEmpty) {
      return Get.context!.l10n().xcard_error_birthdate_required;
    }
    final birthDate = DateTime.tryParse(value);
    if (birthDate == null) {
      return Get.context!.l10n().xcard_error_birthdate_invalid;
    }
    final today = DateTime.now();
    var age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    if (age < 18) {
      return Get.context!.l10n().xcard_error_age_min;
    }
    if (age > 120) {
      return Get.context!.l10n().xcard_error_birthdate_invalid;
    }
    return '';
  }

  String validatePhoneNumber(String value) {
    if (value.trim().isEmpty) {
      return Get.context!.l10n().xcard_error_phone_required;
    }
    final phoneRegex = RegExp(r'^[0-9]{5,20}$');
    if (!phoneRegex.hasMatch(value)) {
      return Get.context!.l10n().xcard_error_phone_format;
    }
    return '';
  }

  String validateEmail(String value) {
    if (value.trim().isEmpty) {
      return Get.context!.l10n().xcard_error_email_required;
    }
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailRegex.hasMatch(value.trim())) {
      return Get.context!.l10n().xcard_error_email_format;
    }
    return '';
  }

  String validateAddress(String value) {
    if (value.trim().isEmpty) {
      return Get.context!.l10n().xcard_error_address_required;
    }
    final addressRegex = RegExp(r'^[a-zA-Z0-9\s-]+$');
    if (!addressRegex.hasMatch(value)) {
      return Get.context!.l10n().xcard_error_address_format;
    }
    if (value.length < 5) {
      return Get.context!.l10n().xcard_error_address_min_length;
    }
    if (value.length > 200) {
      return Get.context!.l10n().xcard_error_address_max_length;
    }
    return '';
  }

  String validateBillAddress(String value) {
    if (value.trim().isEmpty) {
      return Get.context!.l10n().xcard_error_address_required;
    }
    final addressRegex = RegExp(r'^[a-zA-Z0-9\s-]+$');
    if (!addressRegex.hasMatch(value)) {
      return Get.context!.l10n().xcard_error_bill_address_format;
    }
    if (value.length < 2) {
      return Get.context!.l10n().xcard_error_bill_address_min_length;
    }
    if (value.length > 40) {
      return Get.context!.l10n().xcard_error_bill_address_max_length;
    }
    return '';
  }

  String validateBillPostalCode(String value) {
    final v = value.trim();
    if (v.isEmpty) {
      return Get.context!.l10n().xcard_error_postal_code_required;
    }
    final reg = RegExp(r'^[a-zA-Z0-9]{1,15}$');
    if (!reg.hasMatch(v)) {
      return Get.context!.l10n().xcard_error_bill_postal_code_format;
    }
    if (v.length < 2) {
      return Get.context!.l10n().xcard_error_bill_postal_code_min_length;
    }
    if (v.length > 15) {
      return Get.context!.l10n().xcard_error_bill_postal_code_max_length;
    }
    return '';
  }

  void handleNext() async {
    final isPhysical = selectedBin['type'] == 'Physical';
    final isBind = activationType.value == 'bind';

    if (currentStep.value == 0) {
      if (showNewCardholderForm.value) {
        final l10n = Get.context!.l10n();

        final errors = {
          'firstName': validateName(
              newCardholder['firstName']?.toString() ?? '',
              l10n.xcard_label_first_name),
          'lastName': validateName(newCardholder['lastName']?.toString() ?? '',
              l10n.xcard_label_last_name),
          'gender':
              (newCardholder['gender'] == null || newCardholder['gender'] == '')
                  ? l10n.xcard_error_select_gender
                  : '',
          'obverse': (holderPhotoPaths['obverse']?.isEmpty ?? true)
              ? l10n.xcard_error_obverse_required
              : '',
          'reverse': (holderPhotoPaths['reverse']?.isEmpty ?? true)
              ? l10n.xcard_error_reverse_required
              : '',
          'birthDate':
              validateBirthDate(newCardholder['birthDate']?.toString() ?? ''),
          'countryCode':
              (newCardholder['countryCode']?.toString().isEmpty ?? true)
                  ? l10n.xcard_error_select_area_code
                  : '',
          'phoneNumber': validatePhoneNumber(
              newCardholder['phoneNumber']?.toString() ?? ''),
          'email': emailRequired
              ? validateEmail(newCardholder['email']?.toString() ?? '')
              : '',
          'country': (newCardholder['country']?.toString().isEmpty ?? true)
              ? l10n.xcard_error_select_country
              : '',
          'city': (newCardholder['city']?.toString().isEmpty ?? true)
              ? l10n.xcard_error_select_city
              : '',
          'postalCode': validateBillPostalCode(
              newCardholder['postalCode']?.toString() ?? ''),
          'address':
              validateBillAddress(newCardholder['address']?.toString() ?? ''),
        };

        newCardholderErrors.value = errors;

        if (errors.values.any((e) => e.isNotEmpty)) {
          return;
        }

        final payload = {
          'cardHolderModel': selectedBin['metadata']?['cardHolderModel'],
          'cardTypeId': selectedBin['cardTypeId'],
          'areaCode': newCardholder['countryCode'],
          'mobile': newCardholder['phoneNumber'],
          'firstName': newCardholder['firstName'],
          'lastName': newCardholder['lastName'],
          'gender': newCardholder['gender'],
          'obverse': holderPhotoPaths['obverse'],
          'reverse': holderPhotoPaths['reverse'],
          'nationality': newCardholder['country'],
          'country': newCardholder['country'],
          'town': newCardholder['city'],
          'address': newCardholder['address'],
          'postCode': newCardholder['postalCode'],
          'birthday': newCardholder['birthDate'],
          'cardNumber': activationCardNumber,
        };
        if (emailRequired) {
          payload['email'] = newCardholder['email'];
        }

        if (editHolder.value) {
          payload['holderId'] =
              int.tryParse(newCardholder['holderId']?.toString() ?? '0') ?? 0;
          final res = await _repository.updateCardHolder(payload);
          if (res != null) {
            editHolder.value = false;
            showNewCardholderForm.value = false;
            ongetCardHolders();
            XCMToast.message(l10n.xcard_msg_cardholder_update_success);
          }
        } else {
          final res = await _repository.createCardHolder(payload);
          if (res != null) {
            showNewCardholderForm.value = false;
            selectedCardholder.value = {'holderId': res};
            ongetCardHolders();
            XCMToast.message(l10n.xcard_msg_cardholder_created);
          }
        }
        return;
      }

      if (selectedCardholder.value == null) {
        XCMToast.message(Get.context!.l10n().xcard_step_select_cardholder);
        return;
      }

      nextLoading.value = true;
      try {
        final res = await _repository.xcardUserCardHolderStatus({
          'holderId': int.tryParse(
                  selectedCardholder.value!['holderId']?.toString() ?? '0') ??
              0,
        });
        if (res != null && res['isPassed'] == true) {
          currentStep.value++;
        } else {
          ongetCardHolders();
          XCMToast.message(Get.context!.l10n().xcard_msg_cardholder_review_failed);
        }
      } finally {
        nextLoading.value = false;
      }
    } else if (isPhysical && !isBind && currentStep.value == 1) {
      if ((shippingAddress['firstName'] ?? '').isEmpty) {
        XCMToast.message(
          MSXGlobalTransferStrings.tr(
            Get.context,
            'xcard_err_shipping_first_name_required',
          ),
        );
        return;
      }
      currentStep.value++;
    } else {
      currentStep.value++;
    }
  }

  void handlePrev() {
    if (showNewCardholderForm.value) {
      showNewCardholderForm.value = false;
      editHolder.value = false;
      return;
    }
    if (currentStep.value > 0) {
      currentStep.value--;
    }
  }

  void handleSubmit() async {
    nextLoading.value = true;
    try {
      // 开卡初始充值金额使用纯 Decimal 解析与序列化，严禁通过 double.tryParse 引入二进制浮点误差
      final parsedAmount =
          Decimal.tryParse(initialAmount.value.trim()) ?? Decimal.zero;
      final dynamic amountPayload = parsedAmount <= Decimal.zero
          ? 0
          : MSXXCardRechargeController.formatCleanDecimal(parsedAmount);
      final res = await _repository.cardCreatedCard({
        'holderId': int.tryParse(
                selectedCardholder.value?['holderId']?.toString() ?? '0') ??
            0,
        'amount': amountPayload,
        'buyCardNum': buyCardNum.value,
        'cardTypeId': int.tryParse(
                selectedCardholder.value?['cardTypeId']?.toString() ?? '0') ??
            0,
        'cardNumber': bindCardNumber.value.replaceAll(' ', ''),
        'extData': shippingAddress,
      });
      if (res != null) {
        currentStep.value++;
      }
    } catch (e) {
      XCMToast.message(Get.context!.l10n().xcard_msg_submit_failed);
    } finally {
      nextLoading.value = false;
    }
  }

  @override
  void onClose() {
    tcFirstName.dispose();
    tcLastName.dispose();
    tcEmail.dispose();
    tcPhone.dispose();
    tcAddress.dispose();
    tcPostalCode.dispose();
    tcShippingFirstName.dispose();
    tcShippingLastName.dispose();
    tcShippingPhone.dispose();
    tcShippingEmail.dispose();
    tcShippingAddress.dispose();
    tcShippingPostalCode.dispose();
    tcBindCardNumber.dispose();
    super.onClose();
  }
}
