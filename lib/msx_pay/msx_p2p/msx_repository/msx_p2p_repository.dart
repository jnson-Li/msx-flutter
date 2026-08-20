import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_business_equities_level_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_cexpay_c2c_person_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_personal_center_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_price_notifaction/msx_model/msx_p2p_price_notify_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_quick_message/msx_model/msx_p2p_quick_message_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_utils/msx_p2p_utils.dart';

class MSXP2pRepository {
  final String baseOtcUrl = '/ex/otc/api/app/1_0_0/';

  String get _p2pMarketConfigUrl => '${baseOtcUrl}getOtcMarketConfig?isNew=1';

  String get _p2pOrderDetailUrl => '${baseOtcUrl}getOrder';

  String get _p2pUnreadMessageCountUrl => '${baseOtcUrl}getUnreadMessageCount';

  String get _p2pSetReadUrl => '${baseOtcUrl}set-read';

  String get _doChangeOrderStatusUrl => '${baseOtcUrl}doChangeOrderStatus';

  String get _p2pAppealTypeUrl => '${baseOtcUrl}getAppealType';

  String get _p2pSubmitAppealUrl => '${baseOtcUrl}submitAppeal';

  String get _p2pAppealInfoUrl => '${baseOtcUrl}getAppealInfo';

  String get _p2pSubmitAppealProofUrl => '${baseOtcUrl}submitAppealproof';

  String get _p2pUpLoadFileUrl => '${baseOtcUrl}upload-chat-file';

  String get _p2pHistoryMessageUrl => '${baseOtcUrl}getHistoryMessage';

  String get _getCurrencyList => '${baseOtcUrl}getCurrencyList';
  ///设置收款方式
  String get _getPaymentCurrencyList => '${baseOtcUrl}getPaymentCurrencyList';

  String get _getUserCurrencyList => '${baseOtcUrl}getUserCurrencyList';

  String get _getAllPayConfigList => '${baseOtcUrl}getAllPayConfigList';

  /// 获取用户PDF
  String get _getP2PRegisterPdf => '${baseOtcUrl}view-url';

  /// 获取广告详情
  String get _getEntrustInfo => '${baseOtcUrl}getEntrustInfo';

  /// 获取用户支付方式列表
  String get _getUserPayList => '${baseOtcUrl}getUserPayList';

  /// 下单卖
  String get _doOrderSell => '${baseOtcUrl}doOrder/sell';

  /// 下单买
  String get _doOrderBuy => '${baseOtcUrl}doOrder/buy';

  String get _getP2pUserInfo => '${baseOtcUrl}getUserInfo';

  String get _getP2pBusinessInfo => '${baseOtcUrl}getTraderInfo';

  String get _getP2pUserUpdateNickName => '${baseOtcUrl}updateNickName';

  String get _getP2pEditSaveMethod => '${baseOtcUrl}saveUserPayMode';

  String get _getP2pChangeMethodStatus => '${baseOtcUrl}doChangePaymentStatus';

  String get _getP2pDeleteMethod => '${baseOtcUrl}deleteBankCard';

  String get _getP2pMerchantUserInfo => '${baseOtcUrl}getOtcMerchantUserInfo';

  /// 获取商家Vip等级列表
  String get _getBusinessLevelList => '${baseOtcUrl}vip';

  String get _doCancelP2pMerchantUserInfo => '${baseOtcUrl}doCancel';

  String get _doApplyP2pMerchantUserInfo => '${baseOtcUrl}doApply';

  /// 升级商家等级
  String get _upgradeP2PMerchant => '${baseOtcUrl}upgrade';

  String get _getP2pBondsConfig => '${baseOtcUrl}getBondsConfig';

  String get _getP2pTradeLimit => '/ex/spot/payment/trade/limit';

  String get _getAdvList => '${baseOtcUrl}get-adv-list';

  String get _getPaymentListByFiat => '${baseOtcUrl}get-payment-list-by-fiat';

  String get _getPrices => '${baseOtcUrl}getPrices';

  /// 修改广告状态
  String get _doChangeEntrustStatus => '${baseOtcUrl}doChangeEntrustStatus';

  String get _getPublishEntrust => '${baseOtcUrl}publishEntrust';

  // about price notification api
  String get _getPriceNotifyList => '${baseOtcUrl}price/notify/list';

  String get _addPriceNotify => '${baseOtcUrl}price/notify/add';

  String get _removePriceNotify => '${baseOtcUrl}price/notify/remove';

  String get _getMarketPrice => '${baseOtcUrl}price/notify/market-price';

  String get _getQuickMessages => '${baseOtcUrl}otc/quick/msg/list';

  String get _addQuickMessages => '${baseOtcUrl}otc/quick/msg/add';

  String get _updateQuickMessages => '${baseOtcUrl}otc/quick/msg/update';

  String get _removeQuickMessages => '${baseOtcUrl}otc/quick/msg/remove';

  String get _parseAdvertByCode => '${baseOtcUrl}otc/advert/by-code';

  String get _p2pFriendFollow=>'${baseOtcUrl}relationship/follow';

  String get _p2pFollowBlockList=>'${baseOtcUrl}relationship/list';
  get apiErrorHandler => null;

  /// 获取OTC市场配置
  Future<dynamic> getP2pMarketConfig() async {
    final resultJson = await MSXRequest().get(path: _p2pMarketConfigUrl);
    return resultJson;
  }

  ///获取订单详情
  Future<MSXP2pOrderDetailModel?> getOrderDetail({required String id}) async {
    final resultJson = await MSXRequest()
        .post(path: _p2pOrderDetailUrl, formData: FormData.fromMap({'id': id}));
    if (resultJson != null) {
      return MSXP2pOrderDetailModel.fromJson(resultJson);
    }
    return null;
  }

  ///获取p2p聊天未读消息
  Future<int> getP2pUnreadMessageCount({required String orderId}) async {
    final resultJson = await MSXRequest().get(
        path: _p2pUnreadMessageCountUrl, queryParameters: {'orderId': orderId});
    return resultJson.toInt();
  }

  ///设置已读
  Future<dynamic> setRead({required String msgId}) async {
    final resultJson = await MSXRequest()
        .put(path: _p2pSetReadUrl, queryParameters: {'messageId': msgId});
    return resultJson;
  }

  ///修改订单状态
  Future<dynamic> doChangeOrderStatus(
      {String? id, required MSXP2pOrderStatus status, String? passwdId}) async {
    final resultJsn = await MSXRequest().post(
        path: _doChangeOrderStatusUrl,
        formData: FormData.fromMap({'id': id, 'status': status.value}));
    return resultJsn;
  }

  ///获取申诉类型
  Future<MSXAppealTypeModel?> getAppealType() async {
    final resultJson = await MSXRequest().post(path: _p2pAppealTypeUrl);
    if (resultJson != null) {
      return MSXAppealTypeModel.fromJson(resultJson);
    }
    return null;
  }

  ///提交申诉
  Future<dynamic> submitAppeal(
      {required String orderId,
      required String appealReason,
      required String message}) async {
    final resultJsn = await MSXRequest()
        .post(
            path: _p2pSubmitAppealUrl,
            formData: FormData.fromMap({
              'orderId': orderId,
              'appealReason': appealReason,
              'message': message
            }))
        .onError((error, stackTrace) {
      return null;
    });
    return resultJsn;
  }

  ///获取申诉详情
  Future<MSXAppealDetailModel?> getAppealInfo(
      {required String orderId, required int pageNo}) async {
    final resultJson =
        await MSXRequest().get(path: _p2pAppealInfoUrl, queryParameters: {
      'orderId': orderId,
      'pageNo': pageNo,
      'pageSize': 10,
    });
    if (resultJson != null) {
      return MSXAppealDetailModel.fromJson(resultJson);
    }
    return null;
  }

  ///提交申诉材料
  Future<dynamic> submitAppealproof(
      {String? appealId, String? message, String? images}) async {
    final resultJsn = await MSXRequest()
        .post(
            path: _p2pSubmitAppealProofUrl,
            formData: FormData.fromMap(
                {'appealId': appealId, 'message': message, 'images': images}))
        .onError((error, stackTrace) {
      return null;
    });
    return resultJsn;
  }

  ///获取历史消息
  Future<MSXP2pMessageModel?> getHistoryMessage(
      {required String orderId, required String msgId}) async {
    final resultJson = await MSXRequest().get(
        path: _p2pHistoryMessageUrl,
        queryParameters: {'orderId': orderId, 'msgId': msgId, 'pageSize': 10});
    if (resultJson != null) {
      return MSXP2pMessageModel.fromJson(resultJson);
    }
    return null;
  }

  /// 上传文件
  /// [filePath] 文件路径
  /// [filename] 文件名称
  /// [onSendProgress] 上传进度
  Future<MSXUpLoadFileChatModel?> upLoadFile({
    required String filePath,
    required String orderId,
    String? filename,
    ProgressCallback? onSendProgress,
  }) async {
    Map<String, dynamic> map = {};
    map['orderId'] = orderId;
    map['file'] = await MultipartFile.fromFile(filePath, filename: filename);

    final result = await MSXRequest().upload(
      path: _p2pUpLoadFileUrl,
      formData: FormData.fromMap(map),
      onSendProgress: onSendProgress,
    );
    return result != null ? MSXUpLoadFileChatModel.fromJson(result) : null;
  }

  /// 交易中心获取法币下拉列表
  Future<List<MSXCurrencyListModel>?> getCurrencyList() async {
    final resultJson = await MSXRequest().get(path: _getCurrencyList);
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXCurrencyListModel.fromJson(e)).toList();
      return list;
    }
    return null;
  }

  /// 添加币种的法币
  Future<List<MSXCurrencyListModel>?> getPaymentCurrencyList() async {
    final resultJson = await MSXRequest().get(path: _getPaymentCurrencyList);
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXCurrencyListModel.fromJson(e)).toList();
      return list;
    }
    return null;
  }

  /// 获取用户国家法币列表
  Future<List<MSXCurrencyListModel>?> getUserCurrencyList() async {
    if (!MSXUserInfoManager().isLogin()) {
      return null;
    }
    final resultJson = await MSXRequest().get(path: _getUserCurrencyList);
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXCurrencyListModel.fromJson(e)).toList();
      return list;
    }
    return null;
  }

  /// 获取用户PDF
  Future<String?> getP2PRegisterPdf() async {
    final result = await MSXRequest().get(path: _getP2PRegisterPdf);
    return result['merchantAppGuideUrl'];
  }

  /// 获取广告详情
  Future<MSXAdvModel?> getEntrustInfo({String? id}) async {
    final parameters = {'id': id};
    final result =
        await MSXRequest().get(path: _getEntrustInfo, queryParameters: parameters);
    return result != null ? MSXAdvModel.fromJson(result) : null;
  }

  /// 下单
  Future<int?> doOrder(
      {required MSXP2pEntrustDTO entrust, ApiErrorHandler? errorHandler}) async {
    final path = entrust.types == '0' ? _doOrderSell : _doOrderBuy;
    final parameters = entrust.toJson();
    final result = await MSXRequest().post(
        path: path, queryParameters: parameters, apiErrorHandler: errorHandler);
    return result['id'];
  }

  ///获取P2P用户的基本资料
  Future<MSXP2pUserInfoModel?> getP2pUserInfo() async {
    if (!MSXUserInfoManager().isLogin()) {
      return null;
    }
    final resultJson = await MSXRequest().get(path: _getP2pUserInfo);
    return resultJson != null ? MSXP2pUserInfoModel.fromJson(resultJson) : null;
  }

  ///获取商家的基本资料
  Future<MSXBusinessCenterModel?> getP2pBusinessInfo(String businessId) async {
    final resultJson = await MSXRequest().get(
        path: _getP2pBusinessInfo,
        queryParameters: {'traderUserId': businessId});
    return resultJson != null ? MSXBusinessCenterModel.fromJson(resultJson) : null;
  }

  ///更新P2P用户的昵称
  Future updateP2pUserNickName({required String nickName}) async {
    await MSXRequest().post(
        path: _getP2pUserUpdateNickName,
        queryParameters: {'nickName': nickName});
  }

  ///编辑、保存用户支付方式
  Future editSaveP2pMethod(
      {required MSXEditAddPayoutMethodsRequest requestModel}) async {
    final parameters = requestModel.toJson();
    await MSXRequest().post(path: _getP2pEditSaveMethod, data: parameters);
    return;
  }

  ///修改支付方式激活状态
  Future changeMethodStatus({required String id, required int status}) async {
    await MSXRequest().post(
        path: _getP2pChangeMethodStatus,
        queryParameters: {'id': id, 'status': status});
    return;
  }

  /// 删除用户支付方式
  Future deleteP2pMethod({required String? id}) async {
    await MSXRequest()
        .post(path: _getP2pDeleteMethod, queryParameters: {'id': id});
    return;
  }

  /// 商家申请信息
  Future<MSXMerchantUserInfoResp?> getMerchantUserInfo() async {
    final resultJson =
        await MSXRequest().get(path: _getP2pMerchantUserInfo, queryParameters: {
      "lan": MSXAppInfoManager().appInfo?.lang ?? 'en',
      "token": MSXUserInfoManager().getUserInfo()?.token,
      "userId": MSXUserInfoManager().getUserInfo()?.userId,
      "sign": ""
    });
    return resultJson != null
        ? MSXMerchantUserInfoResp.fromJson(resultJson)
        : null;
  }

  /// 商家Vip等级列表
  Future<List<MSXBusinessEquitiesLevelModel>?> getBusinessLevelList() async {
    final resultJson = await MSXRequest().get(path: _getBusinessLevelList);
    if (resultJson is List) {
      var list = resultJson
          .map((e) => MSXBusinessEquitiesLevelModel.fromJson(e))
          .toList();
      return list;
    }
    return null;
  }

  /// 取消商家认证
  Future doCancelMerchantUserInfo() async {
    await MSXRequest().get(path: _doCancelP2pMerchantUserInfo, queryParameters: {
      "lan": MSXAppInfoManager().appInfo?.lang ?? 'en',
      "token": MSXUserInfoManager().getUserInfo()?.token,
      "userId": MSXUserInfoManager().getUserInfo()?.userId,
      "sign": ""
    });
  }

  /// 升级商家等级
  Future<bool?> upgradeMerchant(
      {int? level, String? email, String? telegram}) async {
    Map<String, dynamic> requestData = {};
    if (level != null) {
      requestData["level"] = level;
    }
    if (telegram.isNotNullOrBlank) {
      requestData["telegram"] = telegram;
    }
    if (email.isNotNullOrBlank) {
      //默认带入用户已绑定的邮箱
      requestData["email"] = email;
    }
    var isSuccess = await MSXRequest().post(
        path: _upgradeP2PMerchant,
        queryParameters: {
          "lan": MSXAppInfoManager().appInfo?.lang ?? 'en',
          "token": MSXUserInfoManager().getUserInfo()?.token,
          "userId": MSXUserInfoManager().getUserInfo()?.userId,
        },
        data: requestData);
    return isSuccess;
  }

  /// 申请商家认证
  Future doApplyMerchantUserInfo(
      {int? level, String? telegram, String? mobile, String? email}) async {
    Map<String, dynamic> requestData = {};
    if (level != null) {
      requestData["level"] = level;
    }
    if (telegram.isNotNullOrBlank) {
      requestData["telegram"] = telegram;
    }
    if (mobile.isNotNullOrBlank) {
      requestData["mobile"] = mobile;
    }
    if (email.isNotNullOrBlank) {
      requestData["email"] = email;
    }

    await MSXRequest().post(
        path: _doApplyP2pMerchantUserInfo,
        queryParameters: {
          "lan": MSXAppInfoManager().appInfo?.lang ?? 'en',
          "token": MSXUserInfoManager().getUserInfo()?.token,
          "userId": MSXUserInfoManager().getUserInfo()?.userId,
          "sign": ""
        },
        data: requestData);
  }

  /// 获取保证金配置
  Future<MSXBondsConfigResp?> getBondsConfig() async {
    final resultJson = await MSXRequest().get(path: _getP2pBondsConfig);
    return resultJson != null ? MSXBondsConfigResp.fromJson(resultJson) : null;
  }

  ///获取是否限制p2p的第三方支付
  Future<bool> getP2pTradeLimit() async {
    if (MSXUserInfoManager().isLogin()) {
      final resultJson = await MSXRequest().get(path: _getP2pTradeLimit);
      var limit = resultJson['limit'];
      if (limit is bool) {
        return limit;
      }
      return false;
    } else {
      var appLan = await MSXLocalizationUtils().getCurrentLan();
      return appLan == 'ko';
    }
  }

  ///获取用户保存的支付方式
  Future<List<MSXP2pPayMethodModel>?> getUserPayList() async {
    if (!MSXUserInfoManager().isLogin()) {
      return null;
    }
    final resultJson = await MSXRequest().get(path: _getUserPayList);
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXP2pPayMethodModel.fromJson(e)).toList();
      return list;
    }
    return null;
  }

  ///获取所有支付方式
  Future<List<MSXAllPaymentMethodModel>?> getAllPayConfigList() async {
    final resultJson = await MSXRequest().get(path: _getAllPayConfigList);
    if (resultJson is List) {
      var list =
          resultJson.map((e) => MSXAllPaymentMethodModel.fromJson(e)).toList();
      return list;
    }
    return null;
  }

  ///获取广告列表
  ///@params amount:筛选条件里的金额,paymentConfigId筛选条件里的支付方式,entrustUserId:商家中心需要的商家ID
  Future<List<MSXAdvModel>?> getAdvList(
      {bool? isMyself,
      String? market,
      int? types,
      int? pageNo,
      String? amount,
      int? paymentConfigId,
      String? entrustUserId,
      int? priceStatus}) async {
    final requestMap = {
      'isMyself': isMyself == true ? 1 : 0,
      'isNewVersion': true,
      'pageSize': 10,
    };
    //交易类型 0、卖 1、买
    if (types != null) {
      requestMap['types'] = types;
    }
    if (market != null) {
      requestMap['market'] = market;
    }
    if (amount != null) {
      requestMap['amount'] = amount;
    }
    if (paymentConfigId != null) {
      requestMap['paymentConfigId'] = paymentConfigId;
    }
    if (entrustUserId != null) {
      requestMap['entrustUserId'] = entrustUserId;
    }
    if (pageNo != null) {
      requestMap['pageNo'] = pageNo;
    }
    if (priceStatus != null) {
      requestMap['priorityType'] = priceStatus;
    }
    final resultJson = await MSXRequest()
        .post(path: _getAdvList, formData: FormData.fromMap(requestMap));
    if (resultJson is List) {
      var list = resultJson.map((e) => MSXAdvModel.fromJson(e)).toList();
      return list;
    }
    return resultJson;
  }

  ///根据法币获取支付方式列表
  Future<List<MSXP2pTradeTypeModel>?> getPaymentListByFiat(
      {String? allText, String? fiat}) async {
    final resultJson = await MSXRequest()
        .get(path: _getPaymentListByFiat, queryParameters: {'fiat': fiat});
    if (resultJson is List) {
      var tradeTypeValue = MSXP2pTemporaryVariables().p2pTradeTypeScreenValue;
      var list = resultJson
          .map((e) => MSXP2pTradeTypeModel.fromJson(e, model: tradeTypeValue))
          .toList();
      list.insert(
          0,
          MSXP2pTradeTypeModel(
              id: null, payName: allText, select: tradeTypeValue?.id == null));
      return list;
    }
    return null;
  }

  ///获取参考价格
  Future<Map<String, dynamic>> getPrices() async {
    final resultJson = await MSXRequest().get(path: _getPrices);
    if (resultJson is Map<String, dynamic>) {
      return resultJson;
    }
    return {};
  }

  /// 修改广告状态 [id]ID [status]0、已下架，1、已上架，2、停止接单
  Future doChangeEntrustStatus(
      {required String id, required String status}) async {
    final parameters = {
      'id': id,
      'status': status,
    };
    final result = await MSXRequest().post(
        path: _doChangeEntrustStatus, formData: FormData.fromMap(parameters));
    return result;
  }

  ///发布广告
  Future<dynamic> publishEntrust({
    required bool status,
    String? id,
    MSXP2pSide? side,
    String? market,
    List<MSXP2pPayMethodModel>? payList,
    String? amount,
    String? memo,
    String? minTradeAmount,
    String? maxTradeAmount,
    String? price,
    String? limitPrice,
    String? floatRate,
    String? priceAdjustmentRange,
    String? faResultId,
  }) async {
    var map = {
      'status': status ? 1 : 0,
      'id': id,
      'types': side == MSXP2pSide.buy ? 1 : 0,
      'market': market,
      'repayTypes': payList?.map((e) => e.payId).join('|'),
      'amount': amount,
      'price': price,
      'limitPrice': limitPrice,
      'minTradeAmount': minTradeAmount,
      'maxTradeAmount': maxTradeAmount,
      'memo': memo,
      'isAcceptAuto': 0,
      'floatRate': floatRate,
      'priceAdjustmentRange': priceAdjustmentRange,
      'faResultId': faResultId
    };
    final resultJson = await MSXRequest()
        .post(path: _getPublishEntrust, formData: FormData.fromMap(map));
    return resultJson;
  }

  //about price notify api function
  Future<List<MSXP2pPriceNotifyModel>?> getPriceNotifyList(
      int pageIndex, int pageSize) async {
    final resultJson = await MSXRequest().get(
      path: _getPriceNotifyList,
      queryParameters: {
        'pageIndex': pageIndex,
        'pageSize': pageSize,
      },
    );
    try {
      final items = resultJson['items'];
      if (items is List) {
        return items
            .map((e) => MSXP2pPriceNotifyModel.fromJson(e))
            .cast<MSXP2pPriceNotifyModel>()
            .toList();
      }
    } catch (e) {}
    return null;
  }

  Future<bool> createPriceNotify({
    required String crypto,
    required String fiat,
    required int tradeType,
    required double price,
  }) async {
    final result = await MSXRequest().post(
      path: _addPriceNotify,
      data: {
        'market': '${crypto.toLowerCase()}_${fiat.toLowerCase()}',
        'tradeType': tradeType,
        'price': price,
      },
    );
    return result ?? false;
  }

  Future<bool> removePriceNotify(int? id) async {
    final result = await MSXRequest().post(
      path: _removePriceNotify + '/$id',
    );
    return result ?? false;
  }

  ///tradeTyp integer 0:买单 1:卖单
  Future<MSXP2pPriceNotifyModel?> getMarketPriceCrypto2fiat(int tradeType,
      String crypto, String fiat, ApiErrorHandler? apiErrorHandler) async {
    final resultJson = await MSXRequest().get(
        path: _getMarketPrice,
        queryParameters: {
          'tradeType': tradeType,
          'market': '${crypto.toLowerCase()}_${fiat.toLowerCase()}'
        },
        apiErrorHandler: apiErrorHandler);
    return resultJson != null ? MSXP2pPriceNotifyModel.fromJson(resultJson) : null;
  }

  ///about quick message
  Future<List<MSXP2pQuickMessageModel>?> getQuickMessages() async {
    final resultJson = await MSXRequest().get(
      path: _getQuickMessages,
    );
    if (resultJson is List) {
      return resultJson.map((e) => MSXP2pQuickMessageModel.fromJson(e)).toList();
    }
    return null;
  }

  Future<MSXP2pQuickMessageModel?> addQuickMessages(
      int tradeType, String content) async {
    final result = await MSXRequest().post(
        path: _addQuickMessages,
        data: {"tradeType": tradeType, "content": content, "contentType": 1});
    return result != null ? MSXP2pQuickMessageModel.fromJson(result) : null;
  }

  Future<bool> updateQuickMessages(int id, String content) async {
    final result = await MSXRequest().post(
        path: _updateQuickMessages,
        data: {"id": id, "content": content, "contentType": 1});
    return result ?? false;
  }

  Future<bool> removeQuickMessages(int id) async {
    final result = await MSXRequest().post(path: _removeQuickMessages + '/$id');
    return result ?? false;
  }

  Future<MSXAdvModel?> parseAdvertByCode(String shareCode) async {
    final result = await MSXRequest().get(
        path: _parseAdvertByCode, queryParameters: {"shareCode": shareCode});
    return result != null ? MSXAdvModel.fromJson(result) : null;
  }


  ///关注商户拉黑商户
  Future<bool?> actionFollowAndBlock(int state,String merchantId) async {
    final result = await MSXRequest().post(
        path: _p2pFriendFollow, data: {"state": state,"merchantId":merchantId});
    return result != null ? result : null;
  }

  ///关注商户拉黑商户
  Future<MSXpayC2cPersonModel?> getFollowAndBlockList(int state,int pageIndex,int pageSize) async {
    final result = await MSXRequest().get(
        path: _p2pFollowBlockList, queryParameters: {"state": state,"pageIndex":pageIndex,'pageSize':pageSize});
    return result != null ? MSXpayC2cPersonModel.fromJson(result) : null;
  }


}
