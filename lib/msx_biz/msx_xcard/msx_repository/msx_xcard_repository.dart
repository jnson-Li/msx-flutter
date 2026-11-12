import 'package:flutter/foundation.dart';
import 'package:msx/msx_biz/msx_xcard/msx_service/msx_xcard_2fa_service.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// XCard 接口 GET 执行器签名，支持在单元测试中注入无网络桩函数校验 2FA 预检与换票链路
typedef MSXXCardGetHandler = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

/// XCard 接口 POST 执行器签名，支持在单元测试中注入无网络桩函数校验路径与入参契约
typedef MSXXCardPostHandler = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? data,
});

/// XCard 写操作统一响应结果（收敛 MSXRequest 解包契约与业务异常映射，避免上层直接判空或暴露异常原文）
class MSXXCardActionResult {
  final bool isSuccess;
  final String? errorCode;
  final String? errorMessage;
  final dynamic data;

  const MSXXCardActionResult.success({this.data})
      : isSuccess = true,
        errorCode = null,
        errorMessage = null;

  const MSXXCardActionResult.failure({
    this.errorCode,
    this.errorMessage,
  })  : isSuccess = false,
        data = null;
}

class MSXXCardRepository {
  final MSXXCardGetHandler _getHandler;
  final MSXXCardPostHandler _postHandler;

  MSXXCardRepository({
    MSXRequest? request,
    MSXXCardGetHandler? getHandler,
    MSXXCardPostHandler? postHandler,
  })  : _getHandler = getHandler ??
            (({required String path, Map<String, dynamic>? queryParameters}) async {
              // 若测试仅注入了无网络 postHandler 且未显式提供 request/getHandler，则拦截真实网络调用返回 null
              if (postHandler != null && request == null) {
                return null;
              }
              final client = request ?? MSXRequest();
              return client.get(path: path, queryParameters: queryParameters);
            }),
        _postHandler = postHandler ??
            (({required String path, Map<String, dynamic>? data}) async {
              // 若测试仅注入了无网络 getHandler 且未显式提供 request/postHandler，则对称拦截真实网络调用返回 null
              if (getHandler != null && request == null) {
                return null;
              }
              final client = request ?? MSXRequest();
              return client.post(path: path, data: data);
            });

  /// 通过统一安全中心 `faBizType=21` 校验 6 位谷歌验证码并换取 32 位一次性 `faResultId`
  Future<MSXXCard2FaExchangeResult> exchangeGoogle2FaCode(
    String googleCode, {
    String? faBizType,
  }) {
    return MSXXCard2FaService(getHandler: _getHandler).exchangeGoogleCode(
      googleCode,
      faBizType: faBizType,
    );
  }

  Future<dynamic> _post(String path, Map<String, dynamic> data) =>
      _postHandler(path: path, data: data);

  /// 执行写操作请求：MSXRequest.post 内部已通过 MSXDioWrapper 校验 code == 0 并在失败时抛出 MSXJCBizError；
  /// 当后端成功响应为 {"code": 0, "data": null} 时，解包层返回 null，此处归一化为显式 {'code': 0} 信封，
  /// 使上层无需将 null 或缺失 code 的 Map 盲目视作成功。
  Future<dynamic> _postMutation(String path, Map<String, dynamic> data) async {
    final res = await _post(path, data);
    if (res is Map && (res.containsKey('code') || res.containsKey('rc'))) {
      return res;
    }
    return <String, dynamic>{'code': 0, 'data': res};
  }

  /// 解析写操作响应信封：严格要求包含 code == 0（或 rc == 0）才判定成功，拒绝 null 或无业务码的异常结构
  static MSXXCardActionResult parseActionResponse(dynamic res) {
    if (res is Map) {
      if (res.containsKey('code')) {
        final code = res['code'];
        if (code == 0 || code == '0') {
          return MSXXCardActionResult.success(data: res['data'] ?? res);
        }
        return MSXXCardActionResult.failure(
          errorCode: code?.toString(),
          errorMessage: _extractReadableMsg(res),
        );
      }
      if (res.containsKey('rc')) {
        final rc = res['rc'];
        if (rc == 0 || rc == '0') {
          return MSXXCardActionResult.success(data: res['result'] ?? res);
        }
        return MSXXCardActionResult.failure(
          errorCode: rc?.toString(),
          errorMessage: _extractReadableMsg(res),
        );
      }
    }
    return const MSXXCardActionResult.failure();
  }

  /// 将请求异常映射为脱敏业务结果：仅提取 jc3/jc4 业务错误文案，禁止向 UI 暴露原始堆栈、Response 字符串或敏感字段
  static MSXXCardActionResult mapActionException(
    Object error, {
    String operation = 'xcard_action',
  }) {
    debugPrint('[MSXXCardRepository] $operation failed: ${error.runtimeType}');
    if (error is MSXJCBizError) {
      if (error.type == MSXJCErrorType.jc3 ||
          error.type == MSXJCErrorType.jc4) {
        final msg = error.message.trim().isNotEmpty
            ? error.message.trim()
            : error.mc.trim();
        return MSXXCardActionResult.failure(
          errorCode: error.code,
          errorMessage: msg.isNotEmpty ? msg : null,
        );
      }
      return MSXXCardActionResult.failure(errorCode: error.code);
    }
    if (error is Map) {
      return MSXXCardActionResult.failure(
        errorCode: error['code']?.toString(),
        errorMessage: _extractReadableMsg(error),
      );
    }
    return const MSXXCardActionResult.failure();
  }

  static String? _extractReadableMsg(Map<dynamic, dynamic> map) {
    final raw = (map['msg'] ?? map['info'] ?? map['mc'])?.toString().trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  /// 获取卡片类型
  Future<dynamic> getCardType(Map<String, dynamic> data) async {
    return await MSXRequest().post(path: "/api/xcard/card/type", data: data);
  }

  /// 新 kyc认证
  Future<dynamic> stockKycApply(Map<String, dynamic> data) async {
    return await MSXRequest().post(path: "/api/stock_kyc/apply", data: data);
  }

  /// 新上传图片接口
  Future<dynamic> stockKycNewUpload(dynamic data) async {
    return await MSXRequest()
        .post(path: "/api/stock_kyc/new_upload", data: data);
  }

  /// kyc状态查询
  Future<dynamic> stockKycStatus() async {
    return await MSXRequest().get(path: "/api/stock_kyc/status");
  }

  /// 获取卡片城市
  Future<dynamic> getCardCitys(Map<String, dynamic> data) async {
    return await MSXRequest().post(path: "/api/xcard/card/citys", data: data);
  }

  /// 创建持卡人
  Future<dynamic> createCardHolder(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/card/created/holder", data: data);
  }

  /// 持卡人列表
  Future<dynamic> getCardHolders(Map<String, dynamic> data) async {
    return await MSXRequest().post(path: "/api/xcard/card/holders", data: data);
  }

  /// 创建卡
  Future<dynamic> cardCreatedCard(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/card/created/card", data: data);
  }

  /// 绑卡前校验是否需要填写邮箱（V2）
  Future<dynamic> xcardCardV2CreatedCheck(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/created-check", data);
  }

  /// 绑卡提交（V2，兼容普通绑卡与 B2C 开卡持卡人资料提交）
  Future<dynamic> xcardCardV2Created(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/created", data);
  }

  /// 绑卡状态查询接口（V2，`POST /api/xcard/card/v2/bind-start`）。
  /// 说明：对齐 Web 端 `src/api/xcard.js` 与 `ShowCards.jsx` `requestBindStatus` 协议约定，
  /// 发起绑卡写操作走 `/api/xcard/card/v2/created`，而 `/api/xcard/card/v2/bind-start`
  /// 为后端按 `{ cardNo, id }` 查询当前卡片绑定进度 `{ statusInformation, email }` 的幂等只读查询接口。
  Future<dynamic> xcardCardV2BindStart(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/bind-start", data);
  }

  /// 只读查询指定卡片的 V2 绑定进度（对齐 Web `ShowCards.jsx` `requestBindStatus` 幂等轮询契约）。
  /// 当 `cardNo` 为空或包含掩码 `*`（占位卡）时直接跳过请求返回 `null`，避免无效轮询。
  Future<dynamic> queryCardV2BindStatus({
    required String cardNo,
    dynamic id,
  }) async {
    final normalizedCardNo = cardNo.trim();
    if (normalizedCardNo.isEmpty || normalizedCardNo.contains('*')) {
      return null;
    }
    return await xcardCardV2BindStart(<String, dynamic>{
      'cardNo': normalizedCardNo,
      if (id != null && id.toString().isNotEmpty) 'id': id,
    });
  }

  /// 卡绑定流程中更换邮箱（V2）
  Future<dynamic> xcardCardV2ChangeEmail(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/change-email", data);
  }

  /// 查询卡号或卡片 ID 的 B2C 实名认证状态（POST /api/xcard/card/v2/b2c-auth-status）
  Future<dynamic> xcardCardV2B2cAuth(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/b2c-auth-status", data);
  }

  /// 获取 XCard B2C 开卡支持的国籍代码列表（POST /api/xcard/card/v2/nationality-list）
  Future<dynamic> getXcardNationalityList([
    Map<String, dynamic> data = const <String, dynamic>{},
  ]) async {
    return await _post("/api/xcard/card/v2/nationality-list", data);
  }

  /// 获取 XCard B2C 开卡支持的居住国家/州省/城市级联选项（POST /api/xcard/card/v2/region-options）
  Future<dynamic> getXcardTownList(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/region-options", data);
  }

  /// 重新提交 B2C 开卡持卡人实名资料（POST /api/xcard/card/v2/holder-resubmit）
  Future<dynamic> xcardCardV2HolderResubmit(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/holder-resubmit", data);
  }

  /// 卡列表
  Future<dynamic> getCardList(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/list", data);
  }

  /// 卡列表V2
  Future<dynamic> getCardListV2(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/list", data);
  }

  /// 获取划转信息
  Future<dynamic> getTransferInfo(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/transfer/data", data: data);
  }

  /// 内部转账
  Future<dynamic> internalTransferPost(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/int_trf/fundTransfer", data: data);
  }

  Future<dynamic> internalTransferPostV2(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/v2/int_trf/fundTransfer", data: data);
  }

  /// 通过邮箱或UID查询用户信息
  Future<dynamic> queryInternalTransferUser(String account) async {
    return await MSXRequest().get(
      path: "/api/int_trf/user/info",
      queryParameters: {'account': account},
    );
  }

  /// 通过钱包地址查询用户信息（地址为平台内部用户时返回用户信息）
  Future<dynamic> queryInternalTransferUserByAddress(String address) async {
    return await MSXRequest().get(
      path: "/api/int_trf/address/user/info",
      queryParameters: {'address': address},
    );
  }

  /// 获取不可用
  Future<dynamic> getUnavailableBalanceInfo(
      [Map<String, dynamic>? params]) async {
    return await MSXRequest().get(
      path: "/api/stock_wallet/unavailable_balance",
      queryParameters: params,
    );
  }

  /// 提交划转信息
  Future<dynamic> submitTransferInfo(Map<String, dynamic> data) async {
    return await MSXRequest().post(path: "/api/xcard/transfer/sub", data: data);
  }

  /// 交易账户-带单账户
  Future<dynamic> submitTraderTransferInfo(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/copy-api/v1/trader/account/fund-transfer", data: data);
  }

  /// 资金账户-带单账户
  Future<dynamic> submitTraderFundingTransfer(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/copy-api/v1/trader/account/copy-to-funding", data: data);
  }

  /// 带单账户划转历史
  Future<dynamic> traderTransferHistoryPage(Map<String, dynamic> data) async {
    return await MSXRequest().post(
        path: "/copy-api/v1/trader/account/fund-transfer/history", data: data);
  }

  /// 带单账户持仓
  Future<dynamic> traderAccountPositionPage(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/copy-api/v1/trader/account/positions", data: data);
  }

  /// 获取划转记录
  Future<dynamic> getTransferRecord(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/transfer/page", data: data);
  }

  /// xcard-获取充值信息
  Future<dynamic> getRechargeData(Map<String, dynamic> data) async {
    return await _post("/api/xcard/recharge/data", data);
  }

  /// xcard-用户提交充值
  Future<dynamic> rechargeUserSubmit(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/recharge/submit", data);
  }

  /// 物理卡激活
  Future<dynamic> cardActive(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/card/active", data);
  }

  /// 获取持卡人详情
  Future<dynamic> getCardHolderDetail(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/holder/detail", data);
  }

  /// 更新持卡人信息
  Future<dynamic> updateCardHolder(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/card/update/holder", data);
  }

  /// 更新持卡人姓名
  Future<dynamic> updateCardUsername(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/card/update/username", data);
  }

  /// 卡交易记录
  Future<dynamic> cardOperationTransaction(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/operation/transaction", data);
  }

  /// 购卡记录
  Future<dynamic> cardBuyRecord(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/card/buy/record", data: data);
  }

  /// 卡隐私信息
  Future<dynamic> xcardCardPrivacy(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/privacy", data);
  }

  /// 卡置顶
  Future<dynamic> cardTop(Map<String, dynamic> data) async {
    return await MSXRequest().post(path: "/api/xcard/card/top", data: data);
  }

  /// 卡消费授权记录
  Future<dynamic> xcardCardAuthTransaction(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/auth/transaction", data);
  }

  /// 卡冻结
  Future<dynamic> cardFreeze(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/card/freeze", data);
  }

  ///卡详情信息
  Future<dynamic> cardDetailInfo(Map<String, dynamic> data) async {
    return await MSXRequest().post(path: "/api/xcard/card/info", data: data);
  }

  ///卡详情信息V2
  Future<dynamic> cardDetailInfoV2(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/v2/info", data);
  }

  /// 充值费率
  Future<dynamic> xcardRechargeRate(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/recharge/accountInfo", data: data);
  }

  /// 查询用户的持卡人状态，判断持卡人是否通过审核
  Future<dynamic> xcardUserCardHolderStatus(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/user/card-holder-status", data: data);
  }

  /// 持卡人模版
  Future<dynamic> xcardCardHolderTemplate(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/card/holder/template", data: data);
  }

  /// 获取卡号
  Future<dynamic> getCardNumber(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/card/CardNumber", data: data);
  }

  /// 查询用户免费划转额度
  Future<dynamic> xcardUserTransferQuota(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/user/free-transfer-quota", data: data);
  }

  /// 预计手续费
  Future<dynamic> xcardTransferFee(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/transfer/estimate-fee", data: data);
  }

  /// 刷新登录时间
  Future<dynamic> refreshLoginTime(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/recharge/flushLoginTime", data: data);
  }

  /// 刷卡返现记录
  Future<dynamic> getCardCashback(Map<String, dynamic> data) async {
    return await _post("/api/xcard/cashback/page", data);
  }

  /// 获取返现记录
  Future<dynamic> getCashbackRecord(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/cashback/assets/record", data: data);
  }

  /// 根据id获取返现详情
  Future<dynamic> getCashbackDetailById(Map<String, dynamic> data) async {
    return await MSXRequest()
        .post(path: "/api/xcard/cashback/detial", data: data);
  }

  /// 获取卡片免密支付限额信息
  Future<dynamic> getNoPinLimitInfo(Map<String, dynamic> data) async {
    return await _post("/api/xcard/card/no-pin-limit-info", data);
  }

  /// 设置卡片免密支付限额
  Future<dynamic> setNoPinLimit(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/card/no-pin-limit", data);
  }

  /// 修改卡片 PIN 码或免密限额前发送邮箱验证码（codeType: 'xcard_pin' | 'no_auth_amount'）
  Future<dynamic> changeCardPinOTP(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/card/send/otp", data);
  }

  /// 修改卡片 PIN 码
  Future<dynamic> changeCardPin(Map<String, dynamic> data) async {
    return await _postMutation("/api/xcard/card/revise/pin", data);
  }

  /// 提交物理卡激活请求并返回强类型业务结果（对齐 Web POST /api/xcard/card/active，兼容解包层返回 null 或内层数据）
  Future<MSXXCardActionResult> submitCardActivation({
    required String cardNo,
    required String pin,
    required String activeCode,
  }) async {
    try {
      final res = await cardActive({
        'cardNo': cardNo,
        'pin': pin,
        'activeCode': activeCode,
      });
      return parseActionResponse(res);
    } catch (e) {
      return mapActionException(e, operation: 'cardActive');
    }
  }

  /// 提交卡片冻结操作并返回强类型业务结果（对齐 Web POST /api/xcard/card/freeze）
  Future<MSXXCardActionResult> submitCardFreeze({
    required String cardNo,
    required String twoFACode,
  }) async {
    try {
      final res = await cardFreeze({
        'cardNo': cardNo,
        'twoFACode': twoFACode,
      });
      return parseActionResponse(res);
    } catch (e) {
      return mapActionException(e, operation: 'cardFreeze');
    }
  }

  /// 提交卡片充值请求并返回强类型业务结果（对齐 Web POST /api/xcard/recharge/submit）
  Future<MSXXCardActionResult> submitRechargeOrder({
    required String cardNo,
    required String amt,
    String? twoFACode,
  }) async {
    try {
      final res = await rechargeUserSubmit({
        'cardNo': cardNo,
        'amt': amt,
        if (twoFACode != null && twoFACode.isNotEmpty) 'twoFACode': twoFACode,
      });
      return parseActionResponse(res);
    } catch (e) {
      return mapActionException(e, operation: 'rechargeUserSubmit');
    }
  }

  /// 发送支付设置邮箱验证码并返回强类型业务结果（对齐 Web POST /api/xcard/card/send/otp）
  Future<MSXXCardActionResult> sendCardSettingOtp({
    required String cardNo,
    required String codeType,
  }) async {
    try {
      final res = await changeCardPinOTP({
        'cardNo': cardNo,
        'codeType': codeType,
      });
      return parseActionResponse(res);
    } catch (e) {
      return mapActionException(e, operation: 'changeCardPinOTP');
    }
  }

  /// 提交修改卡片 PIN 码请求并返回强类型业务结果（对齐 Web POST /api/xcard/card/revise/pin）
  Future<MSXXCardActionResult> reviseCardPin({
    required String cardNo,
    required String pin,
    required String emailCode,
  }) async {
    try {
      final res = await changeCardPin({
        'cardNo': cardNo,
        'pin': pin,
        'emailCode': emailCode,
      });
      return parseActionResponse(res);
    } catch (e) {
      return mapActionException(e, operation: 'changeCardPin');
    }
  }

  /// 提交设置免密支付额度请求并返回强类型业务结果（对齐 Web POST /api/xcard/card/no-pin-limit）
  Future<MSXXCardActionResult> updateNoPinLimit({
    required String cardNo,
    required String noPinPaymentAmount,
    required String emailCode,
  }) async {
    try {
      final res = await setNoPinLimit({
        'cardNo': cardNo,
        'noPinPaymentAmount': noPinPaymentAmount,
        'emailCode': emailCode,
      });
      return parseActionResponse(res);
    } catch (e) {
      return mapActionException(e, operation: 'setNoPinLimit');
    }
  }

  /// 提交修改持卡人姓名请求并返回强类型业务结果（对齐 Web POST /api/xcard/card/update/username）
  Future<MSXXCardActionResult> submitUpdateCardUsername({
    required String firstName,
    required String lastName,
    required int holderId,
    required String merchantOrderNo,
    required String twoFACode,
  }) async {
    try {
      final res = await updateCardUsername({
        'firstName': firstName,
        'lastName': lastName,
        'holderId': holderId,
        'merchantOrderNo': merchantOrderNo,
        'twoFACode': twoFACode,
      });
      return parseActionResponse(res);
    } catch (e) {
      return mapActionException(e, operation: 'updateCardUsername');
    }
  }
}
