import 'dart:ffi';

import 'package:dio/dio.dart'  as dio;
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_gas_fee.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_apply_request.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';

class MSXCardRepository {
  final String jucardQuery = '/ex/spot/payment';

  ///卡片申请接口
  String get _queryApplications => '$jucardQuery/applications';

  String get _cardPath => '$jucardQuery/cards';

  ///卡片申请接口
  Future<MSXApplyJuCardStateModel?> requestJuCard(
      MSXCardApplyReeqeust request) async {
    final parameters = {
      "cardType": request.cardType,
      "firstNameCn": request.firstNameCn,
      "lastNameCn":request.lastNameCn,
      "line1":request.line1,
      "line2":request.line2,
      "liveCountryAlpha3":request.liveCountryAlpha3,
      "firstName": request.firstName,
      "lastName": request.lastName,
      "idType": request.idType,
      "idNumber": request.idNumber,
      "birthDate": request.birthDate,
      "country": request.countryAlpha3,
      "city": request.city,
      "areaCode": request.areaCode,
      "validateCode": request.validateCode,
      "phone": request.phone,
      "userId": MSXUserInfoManager().userId,
      "countryAlpha3": request.countryAlpha3,
      "documentFront": request.documentFront,
      "documentBack": request.documentBack
    };
    final resultJson =
        await MSXRequest().post(path: _queryApplications, data: parameters);
    return resultJson != null
        ? MSXApplyJuCardStateModel.fromJson(resultJson)
        : null;
  }

  ///查询卡片状态
  Future<List<MSXCardState>?> requestJuCardState(final String userId) async {
    final resultJson =
        await MSXRequest().get(path: '$_queryApplications/applications/$userId');
    if (resultJson is List) {
      return resultJson.map((e) => MSXCardState.fromJson(e)).toList();
    }
    return null;
  }

  ///查询卡片详情
  Future<MSXCardDetail?> requestJuCardDetail(final String userId) async {
    final resultJson = await MSXRequest().get(path: '$_cardPath/by-user/$userId');
    return resultJson != null ? MSXCardDetail.fromJson(resultJson) : null;
  }

  ///查询卡片余额
  Future<MSXCardBalance?> requestJuCardBalance(final String cardId) async {
    final resultJson = await MSXRequest().get(path: '$_cardPath/$cardId/balance');
    return resultJson != null ? MSXCardBalance.fromJson(resultJson) : null;
  }

  ///修改手机号

  Future<MSXUpdatePhone?> requestUpdatePhone(
      final String cardId,
      final String oldMobile,
      final String validateCode,
      final String mobile,
      final String areaCode,
      final String validateCodeConfirm) async {
    final parameters = {
      "oldMobile": oldMobile,
      "validateCode": validateCode,
      "mobile": mobile,
      "areaCode": areaCode,
      "validateCodeConfirm": validateCodeConfirm,
    };
    final resultJson =
        await MSXRequest().put(path: '$_cardPath/$cardId/phone', data: parameters);
    return resultJson != null ? MSXUpdatePhone.fromJson(resultJson) : null;
  }

  ///注销手机号
  Future<MSXCancelJuCard?> requestCancelJuCard(
      final String? cardId, String faResultId, String reason) async {
    final parameters = {
      "userId": MSXUserInfoManager().userId,
      "reason": reason,
      "faResultId": faResultId,
    };
    final resultJson = await MSXRequest()
        .post(path: '$_cardPath/$cardId/close', data: parameters);
    return resultJson != null ? MSXCancelJuCard.fromJson(resultJson) : null;
  }

  ///卡片资金记录
  Future<MSXCardRecrods?> requestJuCardRecords(final String? cardId,
      final int? page, final int pageSize, final String? type,final String? status,final String? startDate,final String? endDate) async {
    final parameters = {
      "page": page,
      "pageSize": pageSize,
      "type": type,
      "status":status,
      "startDate":startDate,
      "endDate":endDate
    };

    final resultJson = await MSXRequest()
        .post(path: '$_cardPath/$cardId/transactions', data: parameters);

    return resultJson != null ? MSXCardRecrods.fromJson(resultJson) : null;
  }

  ///发送新旧手机号验证码
  Future<bool?> requestSendOldPhoneCode(
      final String userId, final String phone, final String areaCode) async {
    final parameters = {
      "areaCode": areaCode,
    };
    final resultJson = await MSXRequest().post(
        path: '$_cardPath/$userId/$phone/send-validate-code', data: parameters);
    return resultJson != null ? resultJson : null;
  }

  ///开卡发送手机验证码
  Future<bool?> requestSendNewPhoneCode(
      final String cardId, final String phone, final String areaCode) async {
    final parameters = {
      "areaCode": areaCode,
    };
    final resultJson = await MSXRequest().post(
        path: '$_cardPath/$cardId/$phone/send-confirm-validate-code',
        data: parameters);
    return resultJson != null ? resultJson : null;
  }

  ///开卡发送手机验证码
  Future<bool?> requestSendApplyJuCardPhoneCode(
      final String userId, final String phone, String areaCode) async {
    final parameters = {
      "areaCode": areaCode,
    };
    final resultJson = await MSXRequest().post(
        path: '$_queryApplications/$userId/$phone/send-validate-code',
        data: parameters);
    return resultJson != null ? resultJson : null;
  }

  ///卡片申请状态
  Future<int> requestIsApplyJucard(final String userId) async {
    final resultJson = await MSXRequest()
        .post(path: '$_queryApplications/$userId/query-apply-status');
    return resultJson != null ? resultJson : 0;
  }

  ///jucard详情
  Future<MSXCardDes?> requestJuCardDes_dialog(
      final String jucardId, String faResultId) async {
    final parameters = {
      "faResultId": faResultId,
      "userId": MSXUserInfoManager().userId
    };
    final resultJson = await MSXRequest()
        .post(path: '$_cardPath/$jucardId/card-number', data: parameters);
    return resultJson != null ? MSXCardDes.fromJson(resultJson) : null;
  }

  ///jucard表单
  Future<MSXCardApplyReeqeust?> requestJucardTable(String? applicationId) async {
    final parameters = {
      "applicationId": applicationId,
    };
    final resultJson = await MSXRequest().get(
        path: '$_queryApplications/detail/$applicationId', data: parameters);
    return resultJson != null ? MSXCardApplyReeqeust.fromJson(resultJson) : null;
  }

  ///jucard加密手机号
  Future<MSXEncryptPhoneData?> requestJucardEncryptPhone(String? cardId) async {
    final resultJson =
        await MSXRequest().post(path: '$_cardPath/$cardId/encrypt-phone');
    return resultJson != null ? MSXEncryptPhoneData.fromJson(resultJson) : null;
  }

  ///查询Savo汇率
  Future<MSXSavoExchangeRate?> requestSavoExchangeRate(
      String? cardId, String fromCurrency, String toCurrency) async {
    final parameters = {"fromCurrency": fromCurrency, "toCurrency": toCurrency};
    final resultJson = await MSXRequest()
        .get(path: '$_cardPath/rate', queryParameters: parameters);
    return resultJson != null ? MSXSavoExchangeRate.fromJson(resultJson) : null;
  }

  Future<MSXRechargeResult?> requestRechargeResult(
      String? cardId, String amount, String currency, String faResultId) async {
    final parameters = {
      "amount": amount,
      "currency": currency,
      "faResultId": faResultId,
      "userId": MSXUserInfoManager().userId,
    };
    final resultJson = await MSXRequest()
        .post(path: '$_cardPath/$cardId/topup', data: parameters);
    return resultJson != null ? MSXRechargeResult.fromJson(resultJson) : null;
  }

  ///判断资金账号是否充足开卡
  Future<bool> requestStartJuCard(BuildContext context) async {
    final resultJson = await MSXRequest().get(
        path: '$_queryApplications/amount/enough',
        apiErrorHandler: (e) {
          showBasicDialog(
              context: context,
              title: context.l10n().jc_notes,
              content: context.l10n().jucard_start_jucard_limit_hint,
              positiveText:context.l10n().copytrade_to_transfers,
              negativeText: context.l10n().i_know ,
              positiveOnPressed: (){
                Navigator.of(context).pop();
                String path = MSXRouterManifest.transferMain(
                    MSXTransferAccountTag.Spot.value,
                    MSXTransferAccountTag.JuPay.value,
                    "usdt",
                    "");
                context.push(path);
              },);
          return true;
        });
    return resultJson != null ? resultJson : null;
  }
  ///国家限制
  Future<List<String>?> requestCountryLimitList() async{

    final resultJson =await MSXRequest().get(path: '$_queryApplications/restricted-country/list');

    if (resultJson is List) {
      return resultJson.map((e) => e.toString()).toList();
    }
    return [];

  }


  /// 上传文件
  /// [filePath] 文件路径
  /// [filename] 文件名称
  /// [onSendProgress] 上传进度
  Future<String?> upLoadFile({
    required String filePath,
    String? filename,
    dio.ProgressCallback? onSendProgress,
  }) async {
    Map<String, dynamic> map = {};
    map['file'] = await dio.MultipartFile.fromFile(filePath, filename: filename);

    final result = await MSXRequest().upload(
      path: '$jucardQuery/upload/s3',
      formData: dio.FormData.fromMap(map),
    );
    if (result is List) {
      return result.map((element) => element.toString()).first;
    }
    return result;
  }

  ///开启3DS
  Future<bool?> start3DS(final String cardId,final String faResultId) async {
    final parameters = {
      "cardId": cardId,
      "userId": MSXUserInfoManager().userId,
      "faResultId": faResultId,
    };
    final resultJson = await MSXRequest().post(path: '$_cardPath/savo/enable-3ds',data:parameters );
    return resultJson != null ?resultJson: null;
  }
  ///关闭3DS
  Future<bool?> cloase3DS(final String cardId,final String faResultId) async {
    final parameters = {
      "cardId": cardId,
      "userId": MSXUserInfoManager().userId,
      "faResultId": faResultId,
    };
    final resultJson = await MSXRequest().post(path: '$_cardPath/savo/disable-3ds',data:parameters );
    return resultJson != null ?resultJson: null;
  }

  Future<bool?> response3DS(final String cardId,final String actionNo,final bool approve) async {
    final parameters = {
      "actionNo": actionNo,
      "approve":approve,
      "cardId": cardId,
    };
    final resultJson = await MSXRequest().post(path: '$_cardPath/savo/response-3ds',data:parameters );
    return resultJson != null ?resultJson: null;
  }





}
