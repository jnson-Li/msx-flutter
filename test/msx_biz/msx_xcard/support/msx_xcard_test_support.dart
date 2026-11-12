import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';

/// 模拟 XCard 仓库，隔离网络请求以测试充卡弹窗与谷歌验证弹窗全链路（含 `faBizType=21` 三步换票协议）
class FakeXCardRepository extends MSXXCardRepository {
  String? last2FaBizType;
  String? last2FaVerifiedCode;
  String? last2FaCodeType;

  FakeXCardRepository()
      : super(
          getHandler: _unsupportedGet,
          postHandler: _unsupportedPost,
        );

  static Future<dynamic> _unsupportedGet({
    required String path,
    Map<String, dynamic>? queryParameters,
  }) async =>
      null;

  static Future<dynamic> _unsupportedPost({
    required String path,
    Map<String, dynamic>? data,
  }) async =>
      null;

  @override
  Future<MSXXCard2FaExchangeResult> exchangeGoogle2FaCode(
    String googleCode, {
    String? faBizType,
  }) {
    return MSXXCard2FaService(
      getHandler: (
          {required String path, Map<String, dynamic>? queryParameters}) async {
        if (path == MSXXCard2FaService.getFaCheckItemPath) {
          last2FaBizType = queryParameters?['faBizType']?.toString();
          return <String, dynamic>{
            'faCheckId': 'fa_check_mock_000000000000000001',
            'faType': 2,
            'faLastEnable': false,
            'faItems': <Map<String, dynamic>>[
              <String, dynamic>{
                'validateItemType': 2,
                'priority': 1,
                'msgType': 'USER_2011',
              },
            ],
          };
        }
        if (path == MSXXCard2FaService.checkSendCodePath) {
          last2FaVerifiedCode = queryParameters?['code']?.toString();
          last2FaCodeType = queryParameters?['codeType']?.toString();
          return true;
        }
        if (path == MSXXCard2FaService.getFaResultV2Path) {
          return <String, dynamic>{
            'faResultId': 'fa_res_test_00000000000000$last2FaVerifiedCode',
          };
        }
        return null;
      },
    ).exchangeGoogleCode(googleCode, faBizType: faBizType);
  }

  Map<String, dynamic> rechargeDataResponse = {
    'xcardBal': '6675.64',
    'cardNumber': '409636******1210',
    'minAmt': '10',
    'maxAmt': '1000000',
    'feeRate': '0',
    'fixedFee': '0',
  };

  Map<String, dynamic> submitRechargeResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> cardActiveResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> noPinLimitInfoResponse = {
    'noPinPaymentAmounCurrent': 150,
    'noPinPaymentAmountMin': 0,
    'noPinPaymentAmountMax': 2000,
  };

  Map<String, dynamic> changeCardPinOtpResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> changeCardPinResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic> setNoPinLimitResponse = {
    'code': 0,
    'msg': 'success',
  };

  Map<String, dynamic>? lastGetRechargeParams;
  Map<String, dynamic>? lastSubmitRechargeParams;
  Map<String, dynamic>? lastCardActiveParams;
  Map<String, dynamic>? lastGetNoPinLimitInfoParams;
  Map<String, dynamic>? lastChangeCardPinOtpParams;
  Map<String, dynamic>? lastChangeCardPinParams;
  Map<String, dynamic>? lastSetNoPinLimitParams;
  List<dynamic>? customCardList;

  @override
  Future<dynamic> getCardListV2(Map<String, dynamic> data) async {
    return {
      'list': customCardList ??
          <dynamic>[
            {
              'id': 1,
              'card_no': 'CARD_NO_1210',
              'cardNumber': '409636******1210',
              'status': 'normal',
              'amount': '272',
            }
          ]
    };
  }

  @override
  Future<dynamic> getRechargeData(Map<String, dynamic> data) async {
    lastGetRechargeParams = data;
    return rechargeDataResponse;
  }

  @override
  Future<dynamic> rechargeUserSubmit(Map<String, dynamic> data) async {
    lastSubmitRechargeParams = data;
    return submitRechargeResponse;
  }

  @override
  Future<dynamic> cardActive(Map<String, dynamic> data) async {
    lastCardActiveParams = data;
    return cardActiveResponse;
  }

  @override
  Future<dynamic> getNoPinLimitInfo(Map<String, dynamic> data) async {
    lastGetNoPinLimitInfoParams = data;
    return noPinLimitInfoResponse;
  }

  @override
  Future<dynamic> changeCardPinOTP(Map<String, dynamic> data) async {
    lastChangeCardPinOtpParams = data;
    return changeCardPinOtpResponse;
  }

  @override
  Future<dynamic> changeCardPin(Map<String, dynamic> data) async {
    lastChangeCardPinParams = data;
    return changeCardPinResponse;
  }

  @override
  Future<dynamic> setNoPinLimit(Map<String, dynamic> data) async {
    lastSetNoPinLimitParams = data;
    if (setNoPinLimitResponse['code'] == 0 &&
        data['noPinPaymentAmount'] != null) {
      noPinLimitInfoResponse = <String, dynamic>{
        ...noPinLimitInfoResponse,
        'noPinPaymentAmounCurrent': data['noPinPaymentAmount'],
      };
    }
    return setNoPinLimitResponse;
  }
}

/// 构建带国际化委托的测试宿主应用
Widget buildXCardTestApp(Widget child) {
  return MaterialApp(
    locale: const Locale('zh', 'CN'),
    localizationsDelegates: Lt.localizationsDelegates,
    supportedLocales: Lt.supportedLocales,
    home: Scaffold(body: child),
  );
}
