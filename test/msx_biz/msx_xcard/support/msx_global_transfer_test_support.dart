import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart'
    show Headers, HttpClientAdapter, RequestOptions, ResponseBody;
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_repository/msx_global_transfer_repository.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';

/// 模拟全球速汇仓储层，通过注入隔离 getHandler 与 postHandler 阻断一切真实 Dio 网络请求
class MockGlobalTransferRepository extends MSXGlobalTransferRepository {
  String? last2FaVerifiedCode;
  String? last2FaBizType;

  MockGlobalTransferRepository()
      : super(
          getHandler: ({required path, queryParameters, headers}) async => null,
          postHandler: ({required path, data, headers}) async => null,
        );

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
            'faCheckId': 'fa_check_mock_000000000000000004',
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

  Map<String, dynamic>? lastSendersParams,
      lastReceiversParams,
      lastTransactionListParams,
      lastTransferParams,
      lastFieldParamsRequest;
  dynamic sendersResponse, receiversResponse, transactionDetailResponse;
  dynamic fundAccountBalancesResponse = {
    'totalUsdtAmount': '1000.0000',
    'assets': [
      {'currency': 'usdt', 'walletBalance': '1000.00000000'},
    ],
  };
  dynamic availableCurrenciesResponse = {'currencies': []};
  dynamic transactionListResponse = {'records': []};
  dynamic transferResponse = {'merchantOrderNo': 'ORD_MOCK_001'};
  Future<dynamic> Function([Map<String, dynamic>? queryParameters])?
      onGetFundAccountBalances;
  Future<dynamic> Function([Map<String, dynamic>? data])?
      onGetAvailableCurrencies;
  Future<dynamic> Function([Map<String, dynamic>? data])? onGetFieldParams;
  Future<dynamic> Function([Map<String, dynamic>? data])?
      onGetFieldsTranslation;
  Future<dynamic> Function(Map<String, dynamic>? data)? onGetSenders,
      onGetReceivers;
  Future<dynamic> Function(Map<String, dynamic> data)? onGetTransactionList,
      onTransfer;

  @override
  Future<dynamic> getFundAccountBalances(
          [Map<String, dynamic>? queryParameters]) async =>
      onGetFundAccountBalances != null
          ? onGetFundAccountBalances!(queryParameters)
          : fundAccountBalancesResponse;

  @override
  Future<dynamic> getAvailableCurrencies([Map<String, dynamic>? data]) async {
    return onGetAvailableCurrencies != null
        ? onGetAvailableCurrencies!(data)
        : availableCurrenciesResponse;
  }

  @override
  Future<dynamic> getTransactionList(Map<String, dynamic> data) async {
    lastTransactionListParams = data;
    return onGetTransactionList != null
        ? onGetTransactionList!(data)
        : transactionListResponse;
  }

  @override
  Future<dynamic> getTransactionDetail(Map<String, dynamic> data) async {
    return transactionDetailResponse;
  }

  @override
  Future<dynamic> getClientSenders([Map<String, dynamic>? data]) async {
    lastSendersParams = data;
    return onGetSenders != null ? onGetSenders!(data) : sendersResponse;
  }

  @override
  Future<dynamic> getClientReceivers([Map<String, dynamic>? data]) async {
    lastReceiversParams = data;
    return onGetReceivers != null ? onGetReceivers!(data) : receiversResponse;
  }

  dynamic fieldParamsResponse = {'fieldParams': []};
  dynamic fieldsTranslationResponse = {};
  Map<String, dynamic>? lastSubmitRfiParams;
  dynamic submitRfiResponse = {'code': 0, 'success': true};
  Future<dynamic> Function(Map<String, dynamic> data)? onAddReceiver,
      onUpsertReceiver,
      onUpsertSender,
      onSubmitRfi;

  @override
  Future<dynamic> getAvailableFieldParams([Map<String, dynamic>? data]) async {
    lastFieldParamsRequest = data;
    return onGetFieldParams != null
        ? onGetFieldParams!(data)
        : fieldParamsResponse;
  }

  @override
  Future<dynamic> getFieldsTranslation([Map<String, dynamic>? data]) async {
    return onGetFieldsTranslation != null
        ? onGetFieldsTranslation!(data)
        : fieldsTranslationResponse;
  }

  @override
  Future<dynamic> transfer(Map<String, dynamic> data) async {
    lastTransferParams = data;
    return onTransfer != null ? onTransfer!(data) : transferResponse;
  }

  @override
  Future<dynamic> addClientReceiver(Map<String, dynamic> data) async {
    return onAddReceiver != null ? onAddReceiver!(data) : {'code': 0};
  }

  @override
  Future<dynamic> upsertClientReceiver(Map<String, dynamic> data) async {
    return onUpsertReceiver != null ? onUpsertReceiver!(data) : {'code': 0};
  }

  @override
  Future<dynamic> upsertClientSender(Map<String, dynamic> data) async {
    return onUpsertSender != null ? onUpsertSender!(data) : {'code': 0};
  }

  @override
  Future<dynamic> submitRfi(Map<String, dynamic> data) async {
    lastSubmitRfiParams = data;
    return onSubmitRfi != null ? onSubmitRfi!(data) : submitRfiResponse;
  }
}

/// 隔离真实网络的 Dio 适配器，用于校验 `/ex/spot/balance/fundAccount/balances` 请求方法、路径与 `code: 200` 解包链路
class FakeSpotFundBalanceAdapter implements HttpClientAdapter {
  FakeSpotFundBalanceAdapter(this._responder);
  final Map<String, dynamic> Function(RequestOptions options) _responder;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(jsonEncode(_responder(options)), 200, headers: {
        Headers.contentTypeHeader: ['application/json']
      });

  @override
  void close({bool force = false}) {}
}
