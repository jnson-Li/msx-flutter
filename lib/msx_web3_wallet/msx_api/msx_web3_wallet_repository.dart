import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_common_export.dart' hide FormData;
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_approve_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_dex_routes_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_exchange_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_gas_price_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/msx_swap_token_pair_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/swap_token_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_hide_asset_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_swap_history_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_token_meta_model.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_web3_wallet/msx_db/msx_entity/msx_wallet/wallet_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/all_address_chain_asset_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';
import 'package:msx/msx_web3_wallet/msx_model/single_coin_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_dapp_banner_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_deal_record_entity.dart';
import 'package:msx/msx_web3_wallet/msx_model/web3_new_home_entity.dart';

class MSXWeb3WalletRepository {
  final String _hostDev = 'web3-wallet-test.junode.xyz';
  final String _host = 'web3-wallet.junode.xyz';

  final String publicPath = '/web3';

  /// 查询支持的链
  String get _getChainList => '$publicPath/chainList';

  /// 资产明细
  String get _getTokenBalances => '$publicPath/asset/token-balances-by-address';

  ///新预估总资产
  String get _getAssetTotalNew => '$publicPath/asset/multi-chain-address';

  /// Dapp信息
  String get _getDAppInfo => '$publicPath/dapp/recommend';

  String get _getDAppTag => '$publicPath/dapp/tag';

  String get _getDAppTagList => '$publicPath/dapp/recommend-v1';

  String get _getDAppSearch => '$publicPath/dapp/search';

  /// 交易历史记录状态查询
  String get _getTxStatus => '$publicPath/tx/transaction-detail-by-txhash';

  ///交易记录
  String get _getHistoryDealRecord => '$publicPath/transaction/list';

  ///单个币交易记录
  String get _singleCoinDealRecord =>
      "$publicPath/transaction/list-with-contract-address";

  ///交易详情
  String get _getDealDetail => '$publicPath/transaction/detail';

  ///首页资产
  String get _getWeb3HomePageDate => '$publicPath/asset/change';
  
  /// 启动app触发首页代币添加
  String get _getWeb3HomePageTokenManageTrigger => '$publicPath/asset/token-manage-trigger';
  String get _setWeb3HomePageTokenSetting => '$publicPath/setting/save';
  String get _getWeb3HomePageTokenSettingInfo => '$publicPath/setting/info';

  ///token搜索新接口
  String get _tokenSearchMuli => '$publicPath/token/multi-search';

  ///token信息
  String get _tokenMetaData => '$publicPath/token/metadata';

  ///Swap交易记录
  String get _getSwapHistory => '$publicPath/dex/tx/list';

  ///用户地址绑定
  String get _bindAddress => '$publicPath/address/binding';

  ///用户地址删除
  String get _deleteAddress => '$publicPath/address/delete';

  ///币种管理
  String get _tokenManagement => '$publicPath/token/management';

  ///获取swap币种列表
  String get _swapAllTokens => '$publicPath/dex/all-tokens';

  ///swap交易授权
  String get _swapApprove => '$publicPath/dex/tx/approve';

  ///swap获取兑换价格
  String get _swapGetQuote => '$publicPath/dex/tx/quote';

  ///swap兑换
  String get _swapExchange => '$publicPath/dex/tx/swap';

  /// swap Juchain获取交易对列表
  /// web3/dex/all-pairs
  String get _swapMSXChainAllPairs => '$publicPath/dex/all-pairs';

  ///swap搜索token代币
  String get _swapSearchToken => '$publicPath/dex/token/search';

  /// swap 获取建议的gasPrice
  String get _swapGastracker => '$publicPath/chain/gastracker';

  ///Swap之前提交TxHash
  String get _swapPreCommit => '$publicPath/dex/tx/commit';

  ///dapp banner
  String get _dappBanner => '$publicPath/dapp/banner';

  ///热门
  String get _dappHot => '$publicPath/dapp/hot';

  //提交Txhash用作神策分析
  String get _track_transfer_tx_commit => '$publicPath/analyze/tx/commit';

  MSXRequest? _request;

  MSXRequest get request {
    var req = _request ??= MSXRequest.host(isTestEnv ? _hostDev : _host);
    if (MSXRequest().appInfo != null) {
      req.appInfo = MSXRequest().appInfo;
    }
    return req;
  }
}

extension MSXWeb3WalletRequest on MSXWeb3WalletRepository {
  /// 查询支持的链
  Future<List<ChainModel>> getChainList() async {
    Map<String, dynamic> parameters = {};
    final result =
        await web3Get(path: _getChainList, queryParameters: parameters);
    if (result is List) {
      return result.map((e) => ChainModel.fromJson(e)).toList();
    }
    return [];
  }

  Future<List<BalanceModel>> getTokenBalances(
      {required String chainId,
      required String address,
      required List<String> tokenAddressesList}) async {
    Map<String, dynamic> parameters = {
      "walletAddress": address,
      "chainId": chainId,
      "tokenAddressesList": tokenAddressesList
    };
    final result = await web3Post(path: _getTokenBalances, data: parameters);
    if (result is List) {
      return result.map((e) => BalanceModel.fromJson(e)).toList();
    }
    return [];
  }

  ///新总资产，多链多地址的
  Future<List<AllAddressChainAssetResult>?> getAssetTotalNewMap({
    required List<String> chainId,
    required List<WalletEntity> addresses,
  }) async {
    try {
      List<Map<String, dynamic>> requestBody = [];
      for (final address in addresses) {
        var evmChainId = List.from(chainId);
        evmChainId.removeWhere((a) =>
            a == gSolanaChainInfo.chainId.toString() ||
            a == gTronChainInfo.chainId.toString());
        if (evmChainId.isNotEmpty) {
          requestBody.add({
            "address": address.address,
            "chainId": evmChainId.join(","),
          });
        }
        if (chainId.contains(gSolanaChainInfo.chainId.toString())) {
          requestBody.add({
            "address": address.solAddress,
            "chainId": gSolanaChainInfo.chainId.toString(),
          });
        }
        if (chainId.contains(gTronChainInfo.chainId.toString())) {
          requestBody.add({
            "address": address.tronAddress,
            "chainId": gTronChainInfo.chainId.toString(),
          });
        }
      }
      final result = await request.postDynamic(
          path: _getAssetTotalNew,
          data: requestBody,
          apiErrorHandler: web3OnError);

      if (result is List) {
        var data =
            result.map((e) => AllAddressChainAssetResult.fromJson(e)).toList();
        return data;
      }
      return [];
    } catch (e) {
      return null;
    }
  }

  ///新首页数据
  Future<Web3NewHomeData?> getNewHomepageData(
      {required String type,
      required int endTime,
      required String address,
      required String chainId,
      CancelToken? cancelToken}) async {
    try {
      Map<String, dynamic> parameters = {
        "type": type,
        "endTime": endTime,
        "address": address,
        "chainId": chainId,
      };

      final result = await web3Get(
          path: _getWeb3HomePageDate,
          queryParameters: parameters,
          cancelToken: cancelToken);
      if (result is Map<String, dynamic>) {
        return Web3NewHomeData.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// 启动app触发首页代币添加
  Future postAssetTokenManageTrigger({
    required List<AddressReqModel> addressList,
    CancelToken? cancelToken
  }) async {
    try {
      List<Map<String, dynamic>> body = addressList.map((m) => m.toJson()).toList();

      await request.postDynamic(
        path: _getWeb3HomePageTokenManageTrigger,
        data: body,
        cancelToken: cancelToken
      );
      return null;
    } catch (e) {
      return null;
    }
  }
  /// 查询隐藏低价值高风险代币设置
  Future<Web3NewHomeHideAssetEntity?> getTokenSettingInfo({
    required int chainId,
    required String address,
    CancelToken? cancelToken
  }) async {
    try {
      Map<String, dynamic> params = {
        "chainId": chainId,
        "address": address
      };

      final result = await request.get(
        path: _getWeb3HomePageTokenSettingInfo,
        queryParameters: params,
        cancelToken: cancelToken
      );
      if (result is Map<String, dynamic>) {
        return Web3NewHomeHideAssetEntity.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }
  /// 隐藏低价值高风险代币
  Future setTokenSetting(Web3NewHomeHideAssetEntity data) async {
    try {
       final result = await request.post(
        path: _setWeb3HomePageTokenSetting,
        data: data.toJson(),
      );
      return result;
    } catch (e) {
      return null;
    }
  }
  


  ///交易记录
  Future<Web3DealRecordData?> getHistoryDealRecord({
    required String chainId,
    required String addresses,
    String cursor = "",
  }) async {
    try {
      Map<String, dynamic> parameters = {
        "chainId": chainId,
        "address": addresses,
        if (cursor.isNotEmpty) "cursor": cursor,
      };

      final result = await web3Get(
        path: _getHistoryDealRecord,
        queryParameters: parameters,
      );

      if (result is Map<String, dynamic>) {
        return Web3DealRecordData.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  ///单个币的详情
  Future<SingleCoinDealRecordData?> getSingleCoinDealRecord(
      {required String chainId,
      required String address,
      String? cursor,
      required String contractAddress}) async {
    try {
      Map<String, dynamic> parameters = {
        "chainId": chainId,
        "address": address,
        if (cursor != null && cursor.isNotEmpty) "cursor": cursor,
        "contractAddress": contractAddress
      };
      final result = await web3Get(
        path: _singleCoinDealRecord,
        queryParameters: parameters,
      );
      if (result is Map<String, dynamic>) {
        return SingleCoinDealRecordData.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  ///交易详情
  Future<Map<dynamic, dynamic>?> getDealDetail({
    required String chainId,
    required String txHash,
  }) async {
    try {
      Map<String, dynamic> parameters = {
        "chainId": chainId,
        "txHash": txHash,
      };
      final result = await web3Get(
        path: _getDealDetail,
        queryParameters: parameters,
      );

      return result is Map ? result : {};
    } catch (e) {
      return {};
    }
  }

  ///获取dapp信息
  Future<List<DappInfoModel>> getDappInfo() async {
    final result = await web3Get(
      path: _getDAppInfo,
    );
    if (result is List) {
      var data = result.map((e) => DappInfoModel.fromJson(e)).toList();
      return data;
    }
    return [];
  }

  ///获取dapp信息
  Future<List<DappTypeModelData>> getDAppRecommendType() async {
    final result = await web3Get(
      path: _getDAppTag,
    );
    if (result is List) {
      var data = result.map((e) => DappTypeModelData.fromJson(e)).toList();
      return data;
    }
    return [];
  }

  Future<List<DappTypleListModel>> getDAppRecommendTypeList(
      Map<String, dynamic> params) async {
    final result = await web3Get(
      path: _getDAppTagList,
      queryParameters: params,
    );
    if (result is List) {
      var data = result.map((e) => DappTypleListModel.fromJson(e)).toList();
      return data;
    }
    return [];
  }

  Future<List<DappTypleListModel>> getDAppHotList(
      Map<String, dynamic> params) async {
    final result = await web3Get(
      path: _dappHot,
      queryParameters: params,
    );
    if (result is List) {
      if (result.isEmpty) {
        return [];
      }
      var data = result.map((e) => DappTypleListModel.fromJson(e)).toList();
      return data;
    }
    return [];
  }

  //获取Dapp banner的
  Future<List<Web3Banner>> getDAppBannerList() async {
    final result = await web3Get(
      path: _dappBanner,
    );
    if (result is List) {
      var data = result.map((e) => Web3Banner.fromJson(e)).toList();
      return data;
    }
    return [];
  }

  Future<List<DappTypleListModel>> getDAppSearchList(String keyword) async {
    final result = await web3Get(
        path: _getDAppSearch, queryParameters: {"keyword": keyword});
    if (result is List) {
      var data = result.map((e) => DappTypleListModel.fromJson(e)).toList();
      return data;
    }
    return [];
  }

  ///获取dapp信息
  Future<Map<String, dynamic>> getTxStatus(
      {required List<String> txList, required String chainId}) async {
    if (txList.isEmpty) {
      return {};
    }

    final result = await web3Post(
        path: _getTxStatus, data: {"chainId": chainId, "txHash": txList});
    if (result is Map<String, dynamic>) {
      return result;
    }

    return {};
  }

  //币种搜索
  Future<Map<String, List<CommonTokenModel>>> tokenSearch(
      {required String keyword,
      required List<Map<String, dynamic>> addresses}) async {
    final result = await web3Post(
        path: _tokenSearchMuli,
        data: {"keywords": keyword, "addresses": addresses});
    if (result is Map) {
      List<dynamic> list = result["noAdded"];
      List<dynamic> AddList = result["added"];
      List<CommonTokenModel> data =
          list.map((e) => CommonTokenModel.fromJson(e)).toList();
      data.sort((e1, e2) => e1.weight.compareTo(e2.weight));
      List<CommonTokenModel> addedData =
          AddList.map((e) => CommonTokenModel.fromJson(e)).toList();
      addedData.sort((e1, e2) => e1.weight.compareTo(e2.weight));
      return {"added": addedData, "noAdded": data};
    }
    return {};
  }

  ///交易记录
  Future<TokenMetaModel?> getTokenMetaData({
    required int chainId,
    required String address,
  }) async {
    try {
      Map<String, dynamic> parameters = {
        "chainId": chainId,
        "address": address,
      };

      final result = await web3Get(
        path: _tokenMetaData,
        queryParameters: parameters,
      );

      if (result is Map<String, dynamic>) {
        return TokenMetaModel.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  ///Swap 交易记录
  Future<Web3SwapHistoryEntity?> getSwapHistory({
    required String chainId,
    required String addresses,
    required int requestPage,
    required int size,
  }) async {
    try {
      Map<String, dynamic> parameters = {
        "chainId": chainId,
        "address": addresses,
        "page": requestPage,
        "size": size,
      };

      final result = await web3Get(
        path: _getSwapHistory,
        queryParameters: parameters,
      );

      if (result is Map<String, dynamic>) {
        return Web3SwapHistoryEntity.fromJson(result);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  //用户地址绑定
  Future<bool> addressBinding(
      {required List<AddressReqModel> addressList}) async {
    try {
      var reqList = addressList.map((m) => m.toJson()).toList();
      final _ =
          await web3Post(path: _bindAddress, data: {"addressList": reqList});
      return true;
    } catch (error) {
      return false;
    }
  }

  //用户删除地址
  Future<bool> addressDelete({required AddressReqModel address}) async {
    try {
      var reqList = address.toJson();
      final _ = await web3Post(path: _deleteAddress, data: reqList);
      return true;
    } catch (error) {
      return false;
    }
  }

  //用户删除地址 type 操作类型(0 - 删除, 1 - 新增)
  Future<bool> tokenManagement(
      {required String userAddress,
      required int chainId,
      required int type,
      required String contractAddress}) async {
    try {
      var reqList = {
        "address": userAddress,
        "chainId": chainId,
        "contractAddress": contractAddress,
        "type": type
      };
      final _ = await web3Post(path: _tokenManagement, data: reqList);
      return true;
    } catch (error) {
      return false;
    }
  }
}

extension MSXWeb3SwapRequest on MSXWeb3WalletRepository {
  ///swap 获取币种列表
  ///@param chainId 链ID
  ///@param page  //页码
  ///@param size  //每页数量
  Future<List<SwapTokenModel>> getSwapAllTokens({
    required int chainId,
    required int page,
    required int size,
    required String address,
  }) async {
    try {
      final param = {
        "chainId": chainId,
        "page": page,
        "size": size,
        "address": address
      };
      final result =
          await web3Get(path: _swapAllTokens, queryParameters: param);
      final list = result['list'];
      if (list is List) {
        return list.map((e) => SwapTokenModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  ///swap 交易授权
  ///@param chainId 链ID
  ///@param owner 用户钱包地址
  ///@param tokenContractAddress token地址
  ///@param amount  授权额度
  Future<SwapApproveModel?> getSwapApprove({
    required int chainId,
    required String owner,
    required String tokenContractAddress,
    required String amount,
  }) async {
    try {
      final param = {
        "chainId": chainId,
        "owner": owner,
        "tokenContractAddress": tokenContractAddress,
        "amount": amount
      };
      final result = await web3Get(path: _swapApprove, queryParameters: param);
      if (result is Map<String, dynamic>) {
        return SwapApproveModel.fromJson(result);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  ///swap 获取兑换价格
  ///@param chainId 链ID
  ///@param swapMode  exactIn or exactOut
  ///@param amount 数量
  ///@param fromToken  输入币种
  ///@param toToken  输出币种
  Future<SwapDexRoutesModel?> getSwapQuote(
      {required int chainId,
      required String swapMode,
      required String amount,
      required String fromToken,
      required String toToken,
      CancelToken? cancelToken}) async {
    try {
      final param = {
        "chainId": chainId,
        "swapMode": swapMode,
        "amount": amount,
        "fromToken": fromToken,
        "toToken": toToken
      };
      final result = await web3Get(
          path: _swapGetQuote,
          queryParameters: param,
          cancelToken: cancelToken);
      if (result is Map<String, dynamic>) {
        return SwapDexRoutesModel.fromJson(result);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  ///swap 兑换
  ///@param chainId 链ID
  ///@param swapMode  exactIn or exactOut
  ///@param amount 数量
  ///@param fromToken  输入币种
  ///@param toToken  输出币种
  ///@param slippage 滑点，0-1
  ///@param userWallet 用户钱包地址
  ///@param gasLimit 选填
  ///@param gasLevel 选填 Average, fast, slow
  Future<SwapExchangeModel?> swapExchange({
    required int chainId,
    required String swapMode,
    required String amountIn,
    required String amountOut,
    required String fromToken,
    required String toToken,
    required String slippage,
    required String userWallet,
    String? gasLimit,
    String? gasLevel,
    String? fee,
  }) async {
    try {
      var param = {
        "chainId": chainId,
        "swapMode": swapMode,
        "amountIn": amountIn,
        "amountOut": amountOut,
        "fromToken": fromToken,
        "toToken": toToken,
        "slippage": slippage,
        "userWallet": userWallet,
      };
      if (gasLimit != null) {
        param["gasLimit"] = gasLimit;
      }
      if (gasLevel != null) {
        param["gasLevel"] = gasLevel;
      }
      if (fee != null) {
        param["fee"] = fee;
      }
      final result = await web3Get(path: _swapExchange, queryParameters: param);
      if (result is Map<String, dynamic>) {
        return SwapExchangeModel.fromJson(result);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  ///swap获取Juchain获取交易对列表
  ///@param page int 页码
  ///@param size int 每页数量
  Future<List<SwapJucoinTokenPairModel>> getMSXChainTokenAllPairs({
    required int chainId,
    required int page,
    required int pageSize,
  }) async {
    try {
      final param = {
        "chainId": chainId,
        "page": page,
        "size": pageSize,
      };
      final result =
          await web3Get(path: _swapMSXChainAllPairs, queryParameters: param);
      final list = result['list'];
      if (list is List) {
        return list.map((e) => SwapJucoinTokenPairModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  ///swap搜索代币
  ///@param page int 页码
  ///@param size int 每页数量
  Future<List<SwapTokenModel>> swapSearchToken({
    required String chains,
    required String keyword,
    required String address,
  }) async {
    try {
      final param = {
        "chains": chains,
        "keyword": keyword,
        "address": address,
      };
      final result =
          await web3Get(path: _swapSearchToken, queryParameters: param);

      if (result is List) {
        return result.map((e) => SwapTokenModel.fromJson(e)).toList();
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }

  ///swap获取建议的gasPrice
  ///@param chainId int 链id
  Future<SwapGasPriceModel?> getSwapGastracker({
    required int chainId,
    required int pageSize,
  }) async {
    try {
      final param = {
        "chainId": chainId,
      };
      final result =
          await web3Get(path: _swapGastracker, queryParameters: param);
      if (result is Map<String, dynamic>) {
        return SwapGasPriceModel.fromJson(result);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }

  ///Swap之前提交TxHash
  ///@param chainId int 链id
  ///@param txhash String
  ///@param fromToken String
  ///@param toToken String
  ///@param fromTokenAmount String
  ///@param toTokenAmount String
  ///@param dexRouter String dexRouter合约地址
  Future<void> swapPreCmmit({
    required int chainId,
    required String txhash,
    required String fromAddress,
    required String fromToken,
    required String toToken,
    required String fromTokenAmount,
    required String toTokenAmount,
    String? dexRouter,
    String? gasPrice,
    String? gasLimit,
    String? fromTokenSymbol,
    String? toTokenSymbol,
    int? fromTokenDecimals,
    int? toTokenDecimals,
  }) async {
    try {
      var param = {
        "chainId": chainId,
        "txhash": txhash,
        "fromAddress": fromAddress,
        "fromToken": fromToken,
        "toToken": toToken,
        "fromTokenAmount": fromTokenAmount,
        "toTokenAmount": toTokenAmount,
      };
      if (dexRouter != null) {
        param["dexRouter"] = dexRouter;
      }
      if (gasPrice != null) {
        param["gasPrice"] = gasPrice;
      }
      if (gasLimit != null) {
        param["gasLimit"] = gasLimit;
      }
      if (fromTokenSymbol != null) {
        param["fromTokenSymbol"] = fromTokenSymbol;
      }
      if (toTokenSymbol != null) {
        param["toTokenSymbol"] = toTokenSymbol;
      }
      if (fromTokenDecimals != null) {
        param["fromTokenDecimals"] = fromTokenDecimals;
      }
      if (toTokenDecimals != null) {
        param["toTokenDecimals"] = toTokenDecimals;
      }
      await web3Post(path: _swapPreCommit, data: param);
    } catch (e) {
      rethrow;
    }
  }

  ///提交Txhash用作神策分析
  ///@param chainId int 链id
  ///@param txhash String
  ///@param fromAddress String
  ///@param toAddress String
  ///@param amount String
  ///@param token String
  ///@param tokenSymbol String
  ///@param tokenDecimals int
  ///@param appVersion String
  ///@param platform String
  ///@param assetType String
  Future<void> trackTransferTxCommit({
    required int chainId,
    required String txhash,
    required String fromAddress,
    required String toAddress,
    required String amount,
    required String token,
    required String tokenSymbol,
    required int tokenDecimals,
    required String appVersion,
    required String platform,
    required String assetType,
  }) async {
    try {
      var param = {
        "chainId": chainId,
        "txhash": txhash,
        "fromAddress": fromAddress,
        "toAddress": toAddress,
        "amount": amount,
        "token": token,
        "tokenSymbol": tokenSymbol,
        "tokenDecimals": tokenDecimals,
        "appVersion": appVersion,
        "platform": platform,
        "assetType": assetType,
      };
      await web3Post(path: _track_transfer_tx_commit, data: param);
    } catch (e) {
      rethrow;
    }
  }

  bool web3OnError(MSXJCBizError error) {
    if (error.code == "501") {
      BuildContext? context = Global.navigatorKey.currentState?.context;
      context?.let((self) {
        XCMToast.message(self.l10n().web3_error_501);
      });
      return true;
    }
    return false;
  }

  Future web3Get({
    required String path,
    Map<String, dynamic>? data,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    CancelToken? cancelToken,
    String? topDomain,
    bool showNetError = false,
  }) {
    return request.get(
        path: path,
        data: data,
        queryParameters: queryParameters,
        headers: headers,
        cancelToken: cancelToken,
        topDomain: topDomain,
        apiErrorHandler: web3OnError,
        showNetError: showNetError);
  }

  Future web3Post({
    required String path,
    Map<String, dynamic>? data,
    FormData? formData,
    CancelToken? cancelToken,
    String? topDomain,
    Map<String, dynamic>? queryParameters,
    Map<String, dynamic>? headers,
    bool showNetError = false,
  }) {
    return request.post(
        path: path,
        data: data,
        formData: formData,
        cancelToken: cancelToken,
        topDomain: topDomain,
        queryParameters: queryParameters,
        headers: headers,
        showNetError: showNetError,
        apiErrorHandler: web3OnError);
  }
}
