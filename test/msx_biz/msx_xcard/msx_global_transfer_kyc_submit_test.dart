import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide FormData, MultipartFile, Response;
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_dynamic_field_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_kyc_options_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_compliance_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';

/// 构造带中文/英文多语言环境的测试宿主路由，用于验证 KYC / RFI 提交成功后的自动 `pop` 返回行为
Widget _buildHostWithPushButton({
  required String buttonLabel,
  required WidgetBuilder targetBuilder,
  Locale locale = const Locale('zh'),
}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: const <Locale>[
      Locale('zh'),
      Locale('zh', 'TW'),
      Locale('en'),
    ],
    localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: targetBuilder),
              );
            },
            child: Text(buttonLabel),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  group('MSXKycDynamicFieldHelper 动态字段契约、校验与响应判定单测', () {
    const serverIdTypes = <Map<String, dynamic>>[
      <String, dynamic>{'valueId': 1, 'value': 'Identification Card'},
      <String, dynamic>{'valueId': 2, 'value': 'Passport'},
    ];

    const serverGenderValues = <Map<String, dynamic>>[
      <String, dynamic>{'valueId': 'M', 'value': 'Male'},
      <String, dynamic>{'valueId': 'F', 'value': 'Female'},
    ];

    test('extractExtDataMap 兼容 Map、JSON 字符串与异常字符串兜底', () {
      expect(
        MSXKycDynamicFieldHelper.extractExtDataMap(<String, dynamic>{
          'extData': <String, dynamic>{'dateOfBirth': '1991-05-20'},
        }),
        equals(<String, dynamic>{'dateOfBirth': '1991-05-20'}),
      );

      expect(
        MSXKycDynamicFieldHelper.extractExtDataMap(<String, dynamic>{
          'extData': '{"senderDateOfBirth":"1993-08-12","senderIdType":"2"}',
        }),
        equals(<String, dynamic>{
          'senderDateOfBirth': '1993-08-12',
          'senderIdType': '2',
        }),
      );

      expect(
        MSXKycDynamicFieldHelper.extractExtDataMap(<String, dynamic>{
          'extData': '{broken-json',
        }),
        isEmpty,
      );
    });

    test('extractFieldParamsList 按角色过滤、升序排序并忽略 receiver 的 transferType', () {
      final response = <String, dynamic>{
        'fieldParams': <Map<String, dynamic>>[
          <String, dynamic>{
            'fieldName': 'purpose',
            'fieldUserType': 'common',
            'sorting': 1,
          },
          <String, dynamic>{
            'fieldName': 'senderDateOfBirth',
            'fieldUserType': 'sender',
            'sorting': 20,
          },
          <String, dynamic>{
            'fieldName': 'senderFirstName',
            'fieldUserType': 'sender',
            'sorting': 5,
          },
          <String, dynamic>{
            'fieldName': 'transferType',
            'fieldUserType': 'receiver',
            'sorting': 1,
          },
          <String, dynamic>{
            'fieldName': 'receiverBankAccountNumber',
            'fieldUserType': 'receiver',
            'sorting': 10,
          },
        ],
      };

      final senderFields = MSXKycDynamicFieldHelper.extractFieldParamsList(
        response,
        fieldUserType: 'sender',
      );
      expect(
        senderFields.map((e) => e['fieldName']).toList(),
        equals(<String>['senderFirstName', 'senderDateOfBirth']),
      );

      final receiverFields = MSXKycDynamicFieldHelper.extractFieldParamsList(
        response,
        fieldUserType: 'receiver',
      );
      expect(
        receiverFields.map((e) => e['fieldName']).toList(),
        equals(<String>['receiverBankAccountNumber']),
      );
    });

    test('证件类型与性别枚举自动对齐至服务端 valueId，避免提交 PASSPORT 原始字符串被拒', () {
      expect(
        MSXKycDynamicFieldHelper.resolveSubmitIdTypeValue(
          'PASSPORT',
          serverIdTypes,
        ),
        '2',
      );
      expect(
        MSXKycDynamicFieldHelper.resolveSubmitIdTypeValue(
          'ID_CARD',
          serverIdTypes,
        ),
        '1',
      );
      expect(
        MSXKycDynamicFieldHelper.isPassportDocumentType('2', serverIdTypes),
        isTrue,
      );
      expect(
        MSXKycDynamicFieldHelper.isPassportDocumentType('1', serverIdTypes),
        isFalse,
      );
      expect(
        MSXKycDynamicFieldHelper.isIdCardDocumentType('1', serverIdTypes),
        isTrue,
      );
      expect(
        MSXKycDynamicFieldHelper.normalizeStoredSelectValue(
          'senderGender',
          '1',
          serverGenderValues,
        ),
        'M',
      );
      expect(
        MSXKycDynamicFieldHelper.normalizeStoredSelectValue(
          'senderGender',
          'Female',
          serverGenderValues,
        ),
        'F',
      );
    });

    test('validateField 严格校验 senderDateOfBirth 必填、字符长度与多币种正则规则', () {
      // 1. 复现 code=11031 场景：出生日期必填为空时必须在前端拦截
      final dobError = MSXKycDynamicFieldHelper.validateField(
        context: null,
        field: const <String, dynamic>{
          'fieldName': 'senderDateOfBirth',
          'fieldUserType': 'sender',
          'fieldType': 'date',
          'required': true,
        },
        value: '   ',
        payoutCurrency: 'AUD',
      );
      expect(dobError, '出生日期不能为空');

      // 2. min / max 字符数限制校验
      final minError = MSXKycDynamicFieldHelper.validateField(
        context: null,
        field: const <String, dynamic>{
          'fieldName': 'senderCity',
          'fieldUserType': 'sender',
          'required': true,
          'min': 3,
          'max': 20,
        },
        value: 'HK',
        payoutCurrency: 'AUD',
      );
      expect(minError, '城市至少需要3个字符');

      // 3. TWD 收款人中文姓名正则提示校验
      final twdNameError = MSXKycDynamicFieldHelper.validateField(
        context: null,
        field: const <String, dynamic>{
          'fieldName': 'receiverFirstName',
          'fieldUserType': 'receiver',
          'required': true,
          'regex': r'^[\u4E00-\u9FA5]+$',
        },
        value: 'Alice',
        payoutCurrency: 'TWD',
      );
      expect(twdNameError, '收款人中文名字请输入中文名字');

      // 4. INR 分行代码 IFSC 正则提示校验
      final inrIfscError = MSXKycDynamicFieldHelper.validateField(
        context: null,
        field: const <String, dynamic>{
          'fieldName': 'receiverBankBranchCode',
          'fieldUserType': 'receiver',
          'required': true,
          'regex': r'^[A-Z]{4}0[A-Z0-9]{6}$',
        },
        value: '12345',
        payoutCurrency: 'INR',
      );
      expect(inrIfscError, contains('前4位大写字母'));
    });

    test(
        'isBizWriteResponseSuccess 与 resolveSubmitErrorToast 兼容 null 成功态及 11031 业务异常',
        () {
      // MSXDioWrapper.responseWrapper 对 {"code": 0, "data": null} 返回 null，必须判定为成功
      expect(MSXKycDynamicFieldHelper.isBizWriteResponseSuccess(null), isTrue);
      expect(
        MSXKycDynamicFieldHelper.isBizWriteResponseSuccess(
          <String, dynamic>{'id': 101},
        ),
        isTrue,
      );
      expect(
        MSXKycDynamicFieldHelper.isBizWriteResponseSuccess(
          <String, dynamic>{'code': 11031, 'msg': '必填字段不能为空'},
        ),
        isFalse,
      );

      // 未被全局拦截器标记的 MSXJCBizError 应透出后端真实 11031 错误文案而非“网络异常”
      final unhandledBizErr = MSXJCBizError(
        requestOptions: RequestOptions(
          path: '/api/v1/xcard/gt/kyc/upsertClientSender',
        ),
        code: '11031',
        type: MSXJCErrorType.other,
        message: '必填字段不能为空或特殊值: senderDateOfBirth',
        ma: const <dynamic>[],
        mc: '',
        responseBody: const <String, dynamic>{
          'code': 11031,
          'msg': '必填字段不能为空或特殊值: senderDateOfBirth',
        },
      );
      expect(
        MSXKycDynamicFieldHelper.resolveSubmitErrorToast(null, unhandledBizErr),
        '必填字段不能为空或特殊值: senderDateOfBirth',
      );

      // 已被拦截器弹窗处理过的异常返回 null，避免二次弹出“网络异常”覆盖原提示
      MSXErrorFeedback.markHandled(unhandledBizErr);
      expect(
        MSXKycDynamicFieldHelper.resolveSubmitErrorToast(null, unhandledBizErr),
        isNull,
      );

      // 401 未登录异常由全局鉴权处理，不额外弹错误 Toast
      final unauthorizedErr = MSXJCBizError.unauthorized(
        requestOptions: RequestOptions(
          path: '/api/v1/xcard/gt/kyc/upsertClientSender',
        ),
        code: '401',
        reason: 'Unauthorized',
      );
      expect(
        MSXKycDynamicFieldHelper.resolveSubmitErrorToast(null, unauthorizedErr),
        isNull,
      );
    });
  });

  group('KYC 与 RFI 页面动态字段校验及提交契约回归测试', () {
    testWidgets(
        'MSXGlobalTransferPayerKycPage 动态校验拦截空 senderDateOfBirth，补齐后按 valueId 提交并在返回 null 时成功关闭页面',
        (tester) async {
      Map<String, dynamic>? capturedSenderPayload;
      Map<String, dynamic>? capturedFieldParamsReq;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/availableFieldParams') {
            capturedFieldParamsReq = data;
            return <String, dynamic>{
              'fieldParams': <Map<String, dynamic>>[
                <String, dynamic>{
                  'fieldName': 'senderFirstName',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 1,
                },
                <String, dynamic>{
                  'fieldName': 'senderLastName',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 2,
                },
                <String, dynamic>{
                  'fieldName': 'senderGender',
                  'fieldUserType': 'sender',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 3,
                  'selectValues': <Map<String, dynamic>>[
                    <String, dynamic>{'valueId': 'M', 'value': 'Male'},
                    <String, dynamic>{'valueId': 'F', 'value': 'Female'},
                  ],
                },
                <String, dynamic>{
                  'fieldName': 'senderDateOfBirth',
                  'fieldUserType': 'sender',
                  'fieldType': 'date',
                  'required': true,
                  'sorting': 4,
                },
                <String, dynamic>{
                  'fieldName': 'senderEmail',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 5,
                },
                <String, dynamic>{
                  'fieldName': 'senderMobileNumber',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 6,
                },
                <String, dynamic>{
                  'fieldName': 'senderNationality',
                  'fieldUserType': 'sender',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 7,
                },
                <String, dynamic>{
                  'fieldName': 'senderIdType',
                  'fieldUserType': 'sender',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 8,
                  'selectValues': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'valueId': 1,
                      'value': 'Identification Card',
                    },
                    <String, dynamic>{
                      'valueId': 2,
                      'value': 'Passport',
                    },
                  ],
                },
                <String, dynamic>{
                  'fieldName': 'senderIdNumber',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 9,
                },
                <String, dynamic>{
                  'fieldName': 'senderCardValidDate',
                  'fieldUserType': 'sender',
                  'fieldType': 'date',
                  'required': true,
                  'sorting': 10,
                },
                <String, dynamic>{
                  'fieldName': 'senderCountry',
                  'fieldUserType': 'sender',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 11,
                },
                <String, dynamic>{
                  'fieldName': 'senderAddress',
                  'fieldUserType': 'sender',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 12,
                },
              ],
            };
          }
          if (path == '/api/xcard/gt/fieldsTranslation') {
            return <String, dynamic>{};
          }
          if (path == '/api/xcard/gt/kyc/upsertClientSender') {
            capturedSenderPayload = data;
            // 模拟真实环境 MSXDioWrapper.responseWrapper 解包 {"code": 0, "data": null} 返回 null
            return null;
          }
          return null;
        },
      );

      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      ctrl.selectedCurrency.value = <String, dynamic>{'payoutCurrency': 'AUD'};

      // 构造缺少 dateOfBirth 且历史 idType 为 'PASSPORT'、性别为 '1' 的初始数据
      final initialPayer = <String, dynamic>{
        'firstName': 'Tug',
        'lastName': 'Yghh',
        'email': 'test@example.com',
        'mobileAreaCode': '86',
        'mobileNumber': '13800138000',
        'extData': <String, dynamic>{
          'gender': '1',
          'nationality': 'CHN',
          'idType': 'PASSPORT',
          'idNumber': 'E467788',
          'cardValidDate': '2030-10-15',
          'country': 'HKG',
          'address': '88 Queensway Central',
          'cardPassportUrl':
              'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/passport.jpg',
          'cardPersonUrl':
              'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/person.jpg',
        },
      };

      await tester.pumpWidget(
        _buildHostWithPushButton(
          buttonLabel: '打开付款人KYC',
          targetBuilder: (_) => MSXGlobalTransferPayerKycPage(
            repository: repo,
            arguments: <String, dynamic>{'payer': initialPayer},
          ),
        ),
      );
      await tester.tap(find.text('打开付款人KYC'));
      await tester.pumpAndSettle();

      expect(capturedFieldParamsReq?['payoutCurrency'], 'AUD');
      expect(capturedFieldParamsReq?['transferType'], '3');
      expect(capturedFieldParamsReq?['payoutMethod'], '1');

      // 1. 未填出生日期时点击“下一步”，应停留在步骤 1 并渲染行内必填错误
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(find.text('出生日期不能为空'), findsOneWidget);
      expect(find.text('提交'), findsNothing);

      // 2. 点击出生日期选择器选择日期后，重新点击“下一步”应顺利进入步骤 2
      await tester.tap(find.text('请选择出生日期'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(find.text('出生日期不能为空'), findsNothing);

      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(find.text('提交'), findsOneWidget);

      // 3. 点击“提交”，验证报文完全对齐后端契约，且返回 null 时成功关闭页面返回宿主
      await tester.tap(find.text('提交'));
      await tester.pumpAndSettle();

      expect(capturedSenderPayload, isNotNull);
      expect(capturedSenderPayload!['payoutCurrency'], 'AUD');
      expect(capturedSenderPayload!['senderDateOfBirth'], '1990-01-01');
      expect(capturedSenderPayload!['senderGender'], 'M');
      expect(capturedSenderPayload!['senderIdType'], '2');
      expect(
        capturedSenderPayload!.containsKey('senderMobileAreaCode'),
        isFalse,
      );
      expect(
        capturedSenderPayload!['cardPassportUrl'],
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/passport.jpg',
      );
      expect(
        capturedSenderPayload!['cardPersonUrl'],
        'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/person.jpg',
      );
      // 页面已成功 pop 回宿主页面
      expect(find.text('打开付款人KYC'), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferPayeeKycPage 支持动态字段、级联银行省市加载、valueId 映射与 null 成功响应关闭',
        (tester) async {
      Map<String, dynamic>? capturedReceiverPayload;
      Map<String, dynamic>? capturedCitiesReq;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/availableFieldParams') {
            return <String, dynamic>{
              'fieldParams': <Map<String, dynamic>>[
                <String, dynamic>{
                  'fieldName': 'transferType',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 1,
                },
                <String, dynamic>{
                  'fieldName': 'payoutCurrency',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 2,
                },
                <String, dynamic>{
                  'fieldName': 'payoutMethod',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                  'fixedValue': '1',
                  'sorting': 3,
                },
                <String, dynamic>{
                  'fieldName': 'receiverBankAccountNumber',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 4,
                },
                <String, dynamic>{
                  'fieldName': 'receiverBankState',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 5,
                  'selectValues': <Map<String, dynamic>>[
                    <String, dynamic>{'valueId': 'GD', 'value': 'Guangdong'},
                  ],
                },
                <String, dynamic>{
                  'fieldName': 'receiverBankCity',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 6,
                },
                <String, dynamic>{
                  'fieldName': 'receiverFirstName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 7,
                },
                <String, dynamic>{
                  'fieldName': 'receiverLastName',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 8,
                },
                <String, dynamic>{
                  'fieldName': 'receiverIdType',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 9,
                  'selectValues': <Map<String, dynamic>>[
                    <String, dynamic>{
                      'valueId': 1,
                      'value': 'Identification Card',
                    },
                    <String, dynamic>{
                      'valueId': 2,
                      'value': 'Passport',
                    },
                  ],
                },
                <String, dynamic>{
                  'fieldName': 'receiverIdNumber',
                  'fieldUserType': 'receiver',
                  'fieldType': 'text',
                  'required': true,
                  'sorting': 10,
                },
              ],
            };
          }
          if (path == '/api/xcard/gt/fieldsTranslation') {
            return <String, dynamic>{};
          }
          if (path == '/api/xcard/gt/availableBankCities') {
            capturedCitiesReq = data;
            return <Map<String, dynamic>>[
              <String, dynamic>{'valueId': 'SZ', 'value': 'Shenzhen'},
            ];
          }
          if (path == '/api/xcard/gt/kyc/addClientReceiver') {
            capturedReceiverPayload = data;
            return null;
          }
          return null;
        },
      );

      final initialPayee = <String, dynamic>{
        'firstName': 'Ming',
        'lastName': 'Li',
        'bankAccountNumber': '622202123456789',
        'extData': <String, dynamic>{
          'idType': 'PASSPORT',
          'idNumber': 'G98765432',
          'cardPassportUrl':
              'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/payee_passport.jpg',
          'cardPersonUrl':
              'https://aws-msx-tests.s3.ap-southeast-1.amazonaws.com/1/user/xcard/payee_person.jpg',
        },
      };

      await tester.pumpWidget(
        _buildHostWithPushButton(
          buttonLabel: '打开收款人KYC',
          targetBuilder: (_) => MSXGlobalTransferPayeeKycPage(
            repository: repo,
            arguments: <String, dynamic>{
              'payoutCurrency': 'AUD',
              'payee': initialPayee,
            },
          ),
        ),
      );
      await tester.tap(find.text('打开收款人KYC'));
      await tester.pumpAndSettle();

      // 选择开户行省州 Guangdong -> 自动触发 availableBankCities 级联请求
      await tester.tap(find.text('银行所在省/州').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guangdong'));
      await tester.pumpAndSettle();

      expect(capturedCitiesReq?['parentCodeId'], 'GD');
      expect(capturedCitiesReq?['payoutCurrency'], 'AUD');

      // 选择级联加载出的开户行城市 Shenzhen（先向上滚动列表，确保位于底部固定按钮栏上方）
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('银行城市').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shenzhen'));
      await tester.pumpAndSettle();

      // 进入步骤 2 并提交
      await tester.tap(find.text('下一步'));
      await tester.pumpAndSettle();
      expect(find.text('提交'), findsOneWidget);

      await tester.tap(find.text('提交'));
      await tester.pumpAndSettle();

      expect(capturedReceiverPayload, isNotNull);
      expect(capturedReceiverPayload!['payoutCurrency'], 'AUD');
      expect(capturedReceiverPayload!['receiverCurrency'], 'AUD');
      expect(capturedReceiverPayload!['payoutMethod'], '1');
      expect(capturedReceiverPayload!['receiverBankState'], 'GD');
      expect(capturedReceiverPayload!['receiverBankCity'], 'SZ');
      expect(capturedReceiverPayload!['receiverIdType'], '2');
      expect(
        capturedReceiverPayload!.containsKey('receiverMobileAreaCode'),
        isFalse,
      );
      expect(
        capturedReceiverPayload!.containsKey('transferType'),
        isFalse,
      );
      expect(find.text('打开收款人KYC'), findsOneWidget);
    });

    testWidgets(
        'MSXGlobalTransferCompliancePage 在 submitRfi 返回 null ({code: 0, data: null}) 时判定为提交成功并返回',
        (tester) async {
      Map<String, dynamic>? capturedRfiPayload;

      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/submitRfi') {
            capturedRfiPayload = data;
            return null;
          }
          return null;
        },
      );

      await tester.pumpWidget(
        _buildHostWithPushButton(
          buttonLabel: '打开合规补充页',
          targetBuilder: (_) => MSXGlobalTransferCompliancePage(
            repository: repo,
            arguments: const <String, dynamic>{
              'orderNo': 'GT20261030001',
              'rfiInfos': <Map<String, dynamic>>[
                <String, dynamic>{
                  'rfiId': 'RFI_01',
                  'rfiUserType': 'sender',
                  'rfiFieldInfo': <String, dynamic>{
                    'fieldName': 'sourceOfFundsNote',
                    'fieldTitle': '资金来源说明',
                    'fieldType': 'input',
                    'required': true,
                    'sorting': 1,
                  },
                },
              ],
            },
          ),
        ),
      );

      await tester.tap(find.text('打开合规补充页'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Salary savings');
      await tester.pumpAndSettle();

      await tester.tap(find.text('提交'));
      await tester.pumpAndSettle();

      expect(capturedRfiPayload, isNotNull);
      expect(capturedRfiPayload!['orderNo'], 'GT20261030001');
      expect(capturedRfiPayload!['rfiInfos'], <Map<String, dynamic>>[
        <String, dynamic>{
          'rfiId': 'RFI_01',
          'rfiValue': 'Salary savings',
        },
      ]);
      expect(find.text('打开合规补充页'), findsOneWidget);
    });

    testWidgets(
        '添加付款人国籍与所在国家/地区底部弹框：国籍展示「搜索国籍」，国家/地区展示「搜索国家/地区」并支持搜索过滤选择',
        (tester) async {
      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/availableFieldParams') {
            return <String, dynamic>{
              'fieldParams': <Map<String, dynamic>>[
                <String, dynamic>{
                  'fieldName': 'senderNationality',
                  'fieldUserType': 'sender',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 1,
                },
                <String, dynamic>{
                  'fieldName': 'senderCountry',
                  'fieldUserType': 'sender',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 2,
                },
                <String, dynamic>{
                  'fieldName': 'senderIdIssueCountry',
                  'fieldUserType': 'sender',
                  'fieldType': 'select',
                  'required': false,
                  'sorting': 3,
                },
              ],
            };
          }
          if (path == '/api/xcard/gt/fieldsTranslation') {
            return <String, dynamic>{};
          }
          return null;
        },
      );

      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      ctrl.selectedCurrency.value = <String, dynamic>{'payoutCurrency': 'AUD'};

      await tester.pumpWidget(
        _buildHostWithPushButton(
          buttonLabel: '打开添加付款人',
          targetBuilder: (_) => MSXGlobalTransferPayerKycPage(
            repository: repo,
          ),
        ),
      );
      await tester.tap(find.text('打开添加付款人'));
      await tester.pumpAndSettle();

      // 1. 验证国籍（senderNationality）底部弹框
      await tester.tap(find.text('请选择国籍'));
      await tester.pumpAndSettle();

      final payerSearchFinder = find.byKey(MSXKYCOptionsData.searchInputKey);
      expect(payerSearchFinder, findsOneWidget);
      final payerSearchField = tester.widget<TextField>(payerSearchFinder);
      expect(payerSearchField.decoration?.hintText, '搜索国籍');
      expect(find.text('搜索国籍'), findsOneWidget);
      expect(find.text('搜索币种'), findsNothing);

      // 搜索过滤并选中“中国 (CHN)”
      await tester.enterText(payerSearchFinder, 'CHN');
      await tester.pumpAndSettle();
      await tester.tap(find.text('中国 (CHN)'));
      await tester.pumpAndSettle();
      expect(find.text('中国 (CHN)'), findsOneWidget);

      // 2. 验证付款人所在/居住国家/地区（senderCountry）底部弹框展示「搜索国家/地区」
      await tester.tap(find.text('请选择居住的国家/地区'));
      await tester.pumpAndSettle();

      final countrySearchFinder = find.byKey(MSXKYCOptionsData.searchInputKey);
      expect(countrySearchFinder, findsOneWidget);
      final countrySearchField = tester.widget<TextField>(countrySearchFinder);
      expect(countrySearchField.decoration?.hintText, '搜索国家/地区');
      expect(find.text('搜索国家/地区'), findsOneWidget);
      expect(find.text('搜索币种'), findsNothing);

      await tester.enterText(countrySearchFinder, 'AUS');
      await tester.pumpAndSettle();
      await tester.tap(find.text('澳大利亚 (AUS)'));
      await tester.pumpAndSettle();
      expect(find.text('澳大利亚 (AUS)'), findsOneWidget);
    });

    testWidgets(
        '添加收款人国籍与国家/地区底部弹框：国籍展示「搜索国籍」，国家/地区展示「搜索国家/地区」',
        (tester) async {
      final repo = MSXGlobalTransferRepository(
        postHandler: ({required path, data, headers}) async {
          if (path == '/api/xcard/gt/availableFieldParams') {
            return <String, dynamic>{
              'fieldParams': <Map<String, dynamic>>[
                <String, dynamic>{
                  'fieldName': 'receiverNationality',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 1,
                },
                <String, dynamic>{
                  'fieldName': 'receiverCountry',
                  'fieldUserType': 'receiver',
                  'fieldType': 'select',
                  'required': true,
                  'sorting': 2,
                },
              ],
            };
          }
          if (path == '/api/xcard/gt/fieldsTranslation') {
            return <String, dynamic>{};
          }
          return null;
        },
      );

      final ctrl = Get.put(MSXGlobalTransferController(repository: repo));
      ctrl.selectedCurrency.value = <String, dynamic>{'payoutCurrency': 'AUD'};

      await tester.pumpWidget(
        _buildHostWithPushButton(
          buttonLabel: '打开添加收款人',
          targetBuilder: (_) => MSXGlobalTransferPayeeKycPage(
            repository: repo,
          ),
        ),
      );
      await tester.tap(find.text('打开添加收款人'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('请选择国籍'));
      await tester.pumpAndSettle();

      final payeeSearchFinder = find.byKey(MSXKYCOptionsData.searchInputKey);
      expect(payeeSearchFinder, findsOneWidget);
      final payeeSearchField = tester.widget<TextField>(payeeSearchFinder);
      expect(payeeSearchField.decoration?.hintText, '搜索国籍');
      expect(find.text('搜索国籍'), findsOneWidget);
      expect(find.text('搜索币种'), findsNothing);

      await tester.enterText(payeeSearchFinder, 'SGP');
      await tester.pumpAndSettle();
      await tester.tap(find.text('新加坡 (SGP)'));
      await tester.pumpAndSettle();
      expect(find.text('新加坡 (SGP)'), findsOneWidget);

      // 验证收款人国家/地区（receiverCountry）底部弹框展示「搜索国家/地区」
      await tester.tap(find.text('请选择国家/地区'));
      await tester.pumpAndSettle();

      final payeeCountrySearchFinder =
          find.byKey(MSXKYCOptionsData.searchInputKey);
      expect(payeeCountrySearchFinder, findsOneWidget);
      final payeeCountrySearchField =
          tester.widget<TextField>(payeeCountrySearchFinder);
      expect(payeeCountrySearchField.decoration?.hintText, '搜索国家/地区');
      expect(find.text('搜索国家/地区'), findsOneWidget);
      expect(find.text('搜索币种'), findsNothing);
    });

    testWidgets('国籍与国家/地区搜索框文案多语言映射（简中/繁中/英文）', (tester) async {
      for (final entry in <MapEntry<Locale, List<String>>>[
        const MapEntry(Locale('zh'), <String>['搜索国籍', '搜索国家/地区']),
        const MapEntry(Locale('zh', 'TW'), <String>['搜尋國籍', '搜尋國家／地區']),
        const MapEntry(
          Locale('en'),
          <String>['Search Nationality', 'Search Country/Region'],
        ),
      ]) {
        await tester.pumpWidget(
          _buildHostWithPushButton(
            locale: entry.key,
            buttonLabel: 'probe',
            targetBuilder: (_) => const SizedBox.shrink(),
          ),
        );
        await tester.pump();
        final ctx = tester.element(find.text('probe'));
        for (final nationalityKey in <String>[
          'senderNationality',
          'receiverNationality',
          'nationality',
        ]) {
          expect(
            MSXKycDynamicFieldHelper.resolveSelectModalSearchHint(
              context: ctx,
              fieldName: nationalityKey,
            ),
            entry.value[0],
          );
        }
        for (final countryKey in <String>[
          'senderCountry',
          'senderIdIssueCountry',
          'receiverCountry',
          'receiverIdIssueCountry',
        ]) {
          expect(
            MSXKycDynamicFieldHelper.resolveSelectModalSearchHint(
              context: ctx,
              fieldName: countryKey,
            ),
            entry.value[1],
          );
        }
        expect(
          MSXKycDynamicFieldHelper.resolveSelectModalSearchHint(
            context: ctx,
            fieldName: 'customField',
            label: '所在国家/地区',
          ),
          entry.value[1],
        );
        expect(
          MSXGlobalTransferStrings.tr(ctx, 'search_nationality'),
          entry.value[0],
        );
        expect(
          MSXGlobalTransferStrings.tr(ctx, 'search_country_region'),
          entry.value[1],
        );
      }
    });
  });
}
