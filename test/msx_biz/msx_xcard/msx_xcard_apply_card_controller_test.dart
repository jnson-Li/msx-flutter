import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_apply_card_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';

class _Repository extends MSXXCardRepository {
  final holderRequests = <Map<String, dynamic>>[];
  final statusRequests = <Map<String, dynamic>>[];
  Map<String, dynamic>? holders;
  Map<String, dynamic>? template;
  String? cardNumber;
  bool failHolderLoad = false;
  int numberRequests = 0;
  int templateRequests = 0;
  final status = Completer<Map<String, dynamic>?>();

  @override
  Future<dynamic> getCardHolders(Map<String, dynamic> data) async {
    holderRequests.add(Map.of(data));
    if (failHolderLoad) throw StateError('fixture holder request failed');
    return holders;
  }

  @override
  Future<dynamic> xcardCardHolderTemplate(Map<String, dynamic> data) async {
    templateRequests++;
    return template;
  }

  @override
  Future<dynamic> getCardNumber(Map<String, dynamic> data) async {
    numberRequests++;
    return cardNumber;
  }

  @override
  Future<dynamic> xcardUserCardHolderStatus(Map<String, dynamic> data) {
    statusRequests.add(Map.of(data));
    return status.future;
  }
}

void main() {
  late _Repository repository;
  late MSXXCardApplyCardController controller;

  setUp(() {
    repository = _Repository();
    controller = MSXXCardApplyCardController(repository: repository);
    controller.onInit();
  });

  tearDown(() => controller.onClose());

  Future<Lt> mountLocalization(WidgetTester tester) async {
    await Lokalise.initMock();
    await tester.pumpWidget(const GetMaterialApp(
      locale: Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: Text('fixture')),
    ));
    await tester.pumpAndSettle();
    return Lt.of(tester.element(find.text('fixture')));
  }

  test('初始化按卡类型加载匹配持卡人，已有卡号时不请求分配', () async {
    repository.holders = {
      'list': [
        {'holderId': 1, 'merchantOrderNo': 'fixture-a', 'IsMatch': 1},
        {'holderId': 2, 'merchantOrderNo': 'fixture-a', 'IsMatch': 1},
        {'holderId': 3, 'IsMatch': 0},
        {'holderId': 4, 'IsMatch': 1},
      ],
    };

    controller.setArguments({
      'bin': {'cardTypeId': 8, 'type': 'Physical'},
      'activationType': 'bind',
      'cardNumber': '1234',
    });
    controller.setArguments({
      'bin': {'cardTypeId': 9}
    });
    await Future<void>.delayed(Duration.zero);

    expect(repository.holderRequests.single, {
      'pageIndex': 1,
      'pageSize': 100,
      'card_type_id': 8,
      'cardNumber': '1234',
    });
    expect(repository.templateRequests, 1);
    expect(repository.numberRequests, 0);
    expect(controller.bindCardNumber.value, '1234');
    expect(controller.autoBindCardNumber.value, isTrue);
    expect(controller.cardHoldersLoaded.value, isTrue);
    expect(
        controller.cardHolders.map((holder) => holder['holderId']), [1, 3, 4]);
    expect(
      controller.availableCardHolders.map((holder) => holder['holderId']),
      [1, 4],
    );
    expect(controller.emailRequired, isTrue);
  });

  test('缺少预填卡号时按四位一组显示分配的卡号，录入同步到申请状态', () async {
    repository.cardNumber = '123456789';
    await controller.fetchCardNumber();

    expect(repository.numberRequests, 1);
    expect(controller.tcBindCardNumber.text, '1234 5678 9');
    expect(controller.bindCardNumber.value, '1234 5678 9');
    expect(controller.autoBindCardNumber.value, isFalse);

    controller.tcBindCardNumber.text = '4321';
    expect(controller.bindCardNumber.value, '4321');
  });

  test('加载持卡人模板后显示姓名、邮箱和地址，编辑同步到表单', () async {
    repository.template = {
      'firstName': 'Sample',
      'lastName': 'Holder',
      'email': 'fixture@example.invalid',
      'phoneNumber': '12345',
      'address': 'Fixture Street',
      'postalCode': 'AB12',
      'mobile': '12345',
      'postCode': 'AB12',
    };
    await controller.ongetCardHolderTemplate();

    expect(controller.tcFirstName.text, 'Sample');
    expect(controller.tcLastName.text, 'Holder');
    expect(controller.tcEmail.text, 'fixture@example.invalid');
    expect(controller.tcPhone.text, '12345');
    expect(controller.tcAddress.text, 'Fixture Street');
    expect(controller.tcPostalCode.text, 'AB12');

    controller.tcFirstName.text = 'Edited';
    controller.tcShippingPhone.text = '54321';
    expect(controller.newCardholder['firstName'], 'Edited');
    expect(controller.shippingAddress['phoneNumber'], '54321');
  });

  test('持卡人加载失败时保持未加载状态，重试可区分空列表', () async {
    repository.failHolderLoad = true;
    expect(await controller.ongetCardHolders(), isFalse);
    expect(controller.cardHoldersLoaded.value, isFalse);

    repository.failHolderLoad = false;
    repository.holders = {'list': []};
    expect(await controller.ongetCardHolders(), isTrue);
    expect(controller.cardHoldersLoaded.value, isTrue);
    expect(controller.availableCardHolders, isEmpty);
    expect(controller.emailRequired, isFalse);
  });

  testWidgets('新持卡人表单无效时停在当前步骤并显示字段错误', (tester) async {
    final l10n = await mountLocalization(tester);
    controller.showNewCardholderForm.value = true;
    controller.cardHolders.add({'holderId': 1});
    controller.tcFirstName.text = '1';
    controller.tcPhone.text = 'abc';
    controller.newCardholder['birthDate'] = 'invalid';
    controller.tcPostalCode.text = '?';
    controller.tcAddress.text = '?';

    controller.handleNext();

    final errors = controller.newCardholderErrors;
    expect(errors['firstName'],
        l10n.xcard_error_name_format(l10n.xcard_label_first_name));
    expect(errors['obverse'], l10n.xcard_error_obverse_required);
    expect(errors['reverse'], l10n.xcard_error_reverse_required);
    expect(errors['birthDate'], l10n.xcard_error_birthdate_invalid);
    expect(errors['phoneNumber'], l10n.xcard_error_phone_format);
    expect(errors['email'], l10n.xcard_error_email_required);
    expect(errors['postalCode'], l10n.xcard_error_bill_postal_code_format);
    expect(errors['address'], l10n.xcard_error_bill_address_format);
    expect(controller.currentStep.value, 0);
    expect(repository.statusRequests, isEmpty);
  });

  testWidgets('持卡人校验接受有效资料并拒绝未成年和超长字段', (tester) async {
    final l10n = await mountLocalization(tester);
    final year = DateTime.now().year;
    expect(controller.validateBirthDate('${year - 19}-01-01'), isEmpty);
    expect(controller.validateBirthDate('${year - 17}-12-31'),
        l10n.xcard_error_age_min);
    expect(controller.validateBirthDate('${year - 122}-01-01'),
        l10n.xcard_error_birthdate_invalid);
    expect(controller.validatePhoneNumber('12345'), isEmpty);
    expect(controller.validateEmail('fixture@example.invalid'), isEmpty);
    expect(controller.validateName('Sample', l10n.xcard_label_first_name),
        isEmpty);
    expect(controller.validateBillAddress('Fixture Street'), isEmpty);
    expect(controller.validateBillPostalCode('AB12'), isEmpty);
    expect(controller.validateBillPostalCode('A'),
        l10n.xcard_error_bill_postal_code_min_length);
    expect(controller.validateBillAddress(List.filled(41, 'A').join()),
        l10n.xcard_error_bill_address_max_length);
  });

  test('持卡人审核通过后才进入下一步，完成后清理加载状态', () async {
    controller.selectedCardholder.value = {'holderId': '42'};
    controller.handleNext();

    expect(repository.statusRequests.single, {'holderId': 42});
    expect(controller.currentStep.value, 0);
    expect(controller.nextLoading.value, isTrue);

    repository.status.complete({'isPassed': true});
    await Future<void>.delayed(Duration.zero);
    expect(controller.currentStep.value, 1);
    expect(controller.nextLoading.value, isFalse);

    controller.handlePrev();
    expect(controller.currentStep.value, 0);
    controller.handlePrev();
    expect(controller.currentStep.value, 0);
  });
}
