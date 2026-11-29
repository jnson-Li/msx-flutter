import 'dart:convert';

import 'package:dartx/dartx.dart';
import 'package:dio/dio.dart' as dio show Response, ResponseType;
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_rwa_currency_config_cache.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_account_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_api_paths.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_withdraw_balance_source.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_record.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_pre_ipo_api.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_asset_bill_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_asset_bill_symbol.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_bill_list_total.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_frozen_summary.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_onchain_list_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_detail_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_stock_model.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart';
import 'package:msx/msx_k_line/msx_on_chain/msx_tab_page/assets/msx_model/msx_asset_position_list_model.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_lever_market_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_limit_amount_config_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_total_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_lever_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_onchain_total_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_overview_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';

/// 充提选币的完整币种配置请求，显式指定资产范围。
typedef MSXWalletCurrencyConfigLoader = Future<dynamic> Function({
  String? version,
  int? assetType,
  bool includeHidden,
});

class MSXWalletRepository {
  MSXWalletRepository({
    MSXRequest? balanceRequest,
    Future<dynamic> Function(String version)? rwaCurrenciesFetch,
    Future<List<MSXCurrencyConfig>?> Function()? spotCurrenciesLoad,
    MSXWalletCurrencyConfigLoader? allWithdrawCurrenciesFetch,
  })  : _balanceRequest = balanceRequest,
        _rwaCurrenciesFetch = rwaCurrenciesFetch,
        _spotCurrenciesLoad = spotCurrenciesLoad,
        _allWithdrawCurrenciesFetch = allWithdrawCurrenciesFetch;

  // 余额及合约账户请求允许注入客户端，测试可验证实际参数而不访问外部服务。
  final MSXRequest? _balanceRequest;

  // 币种配置来源同样允许注入，默认走公开配置接口和普通现货配置缓存。
  final Future<dynamic> Function(String version)? _rwaCurrenciesFetch;
  final Future<List<MSXCurrencyConfig>?> Function()? _spotCurrenciesLoad;
  final MSXWalletCurrencyConfigLoader? _allWithdrawCurrenciesFetch;

  String baseUrl = "/ex/spot/balance";

  ///解锁记录
  String unlockRecordPath =
      '/ex/fund-trans/private/user-lock-position/unlockRecord';

  ///冻结记录
  String frozenSummaryPath =
      '/ex/fund-trans/private/user-lock-position/frozen-summary';

  /// 资金账单记录
  String spotBillPath = '/ex/spot/balance/balance/bills';

  ///资金账单提现v2详情
  String spotBillWithdrawV2DetailPath = '/ex/spot/wallet/withdraw/detail/v2/';

  ///资金账单充值详情
  String spotBillRechageDetailPath = '/ex/spot/wallet/deposit/';

  ///资金账单提现详情
  String spotBillWithdrawDetailPath = '/ex/spot/wallet/withdraw/v2/';

  String spotBillUrgeActionPath = '/ex/spot/wallet/withdraw/withdraw-urge/';

  ///资金账单取消提现
  String spotBillWithdrawCanclePath = '/ex/spot/wallet/withdraw/cancel/';

  /// 合约币种体验金
  final String _getFuturesTrialFundPath = '/user/welfare/bonus-detail-list';

  // 获取所有币种折算价格
  String get _priceCurrencyPath =>
      "/ex/spot/balance/public/price/currency/convert";

  /// 小额配置
  Future<MSXLimitAmountConfigModel?> getLimitAmountConfig() async {
    // final result =
    //     await MSXRequest().get(path: "/ex/fund-trans/fund/convert/getConfig");
    // return result == null ? null : LimitAmountConfigModel.fromJson(result);
    return null;
  }

  /// 现货资产
  Future<MSXWalletSpotViewModel?> getSpotAssetData(
      {required String convert, required String currencies,
      MSXSpotProduct product = MSXSpotProduct.spot}) async {
    final paths = MSXSpotApiPaths(product);
    final result = await (_balanceRequest ?? MSXRequest()).get(
        path: paths.balances,
        queryParameters: paths.balancesQuery(
            convert: convert, currencies: currencies));
    return result == null ? null : MSXWalletSpotViewModel.fromJson(result);
  }

  /// RWA 现货请求全部资产，不传查询参数。折 U 无法解析时返回 null，页面显示 --。
  Future<MSXWalletSpotViewModel?> getRwaSpotBalances() async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: const MSXSpotApiPaths(MSXSpotProduct.rwa).balances,
    );
    return MSXRwaSpotBalanceDisplay.tryParse(result);
  }

  /// 提现读取合并后的现货余额，不按币种类型过滤。
  Future<MSXWalletSpotViewModel?> getWithdrawSpotBalances() async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: '$baseUrl/balances',
    );
    return MSXRwaSpotBalanceDisplay.tryParse(result);
  }

  /// 提现币种配置每次获取完整列表，避免旧分类版本返回空增量。
  Future<List<MSXCurrencyConfig>> getAllWithdrawCurrencies() async {
    final fetch = _allWithdrawCurrenciesFetch ?? MSXHomeRepository().currencies;
    final result = await fetch(assetType: 3, includeHidden: true);
    return result == null
        ? <MSXCurrencyConfig>[]
        : MSXCurrencyConfigVersion.fromJson(result).currencies ?? [];
  }

  Future<MSXCurrencyConfig?> getAllWithdrawCurrencyConfig(String currency) async {
    final configs = await getAllWithdrawCurrencies();
    return configs.firstWhereOrNull(
        (config) => config.currency?.toLowerCase() == currency.toLowerCase());
  }

  final _rwaCurrencies = MSXRwaCurrencyConfigCache();

  /// 固定 assetType=1，首次传空版本，后续传上次完整配置的版本。
  Future<List<MSXCurrencyConfig>> getRwaCurrencies() {
    return _rwaCurrencies.load(_rwaCurrenciesFetch ??
        (version) => MSXHomeRepository().currencies(
              version: version,
              assetType: msxRwaSpotAssetType,
            ));
  }

  /// RWA 现货 USDT 可用额，供划转使用。没有 USDT 时返回 0。请求失败向外抛出。
  Future<String?> getRwaSpotAvailableAmount() async {
    final balances = await getRwaSpotBalances();
    if (balances == null) {
      return null;
    }
    return MSXRwaSpotBalanceDisplay.usdtAvailableAmount(balances);
  }

  MSXFuturesAccountRepository _rwaContractAccountRepository() =>
      MSXFuturesAccountRepository(MSXKlineMarketType.rwaFutures,
          client: _balanceRequest);

  /// 钱包与交易页读取同一个实盘 U 本位账户。未知状态交由调用方按查询失败处理。
  Future<MSXRwaContractAccountInfo?> getRwaContractAccountInfo() async {
    final opened = await _rwaContractAccountRepository().isOpen();
    if (opened == null) {
      throw const FormatException('Unified futures account status is unknown');
    }
    return MSXRwaContractAccountInfo(open: opened);
  }

  /// 开通统一实盘合约账户。只有 data 为 true 才算成功。
  Future<bool> openRwaContractAccount() async {
    if (!await _rwaContractAccountRepository().open()) {
      throw const FormatException('Unified futures account open did not succeed');
    }
    return true;
  }

  /// RWA 合约余额列表。响应不是数组时返回 null，页面显示失败而不是 0。
  Future<List<MSXRwaContractBalance>?> getRwaContractBalances() async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: '/ex/future-u/user/rwa/balance/list',
      responseType: dio.ResponseType.plain,
      responseDecoder: _decodeRwaContractBalances,
    );
    return MSXRwaContractBalanceDisplay.tryParseList(result);
  }

  /// RWA 合约 USDT 可用额，供划转使用。没有 USDT 时返回 0。列表无法解析时返回 null。
  Future<String?> getRwaContractAvailableAmount() async {
    return (await getRwaContractTransferAmounts())?.available;
  }

  /// RWA 合约 USDT 可转数量和体验金，一次请求同时取得，供划转页提示体验金回收。
  /// 列表无法解析时返回 null；请求失败向外抛出。
  Future<MSXRwaContractTransferAmounts?> getRwaContractTransferAmounts() async {
    final balances = await getRwaContractBalances();
    if (balances == null) {
      return null;
    }
    return MSXRwaContractTransferAmounts(
      available: MSXRwaContractBalanceDisplay.usdtAvailableAmount(balances),
      bonus: MSXRwaContractBalanceDisplay.usdtBonus(balances),
    );
  }

  static const _rwaBalanceAmountFields = {
    'walletBalance',
    'availableBalance',
    'bonus',
    'coupon',
    'notProfit',
    'amount',
    'transferBalance',
  };
  static final _rwaBalanceJsonToken = RegExp(
    r'("(?:[^"\\]|\\.)*")(\s*:\s*)(-?(?:0|[1-9]\d*)(?:\.\d+)?(?:[eE][+-]?\d+)?)(?=[\s,}\]])'
    r'|"(?:[^"\\]|\\.)*"',
  );

  // 保留余额字段的数字原文，防止 Dio 将高精度数值先转换为 double。
  static dynamic _decodeRwaContractBalances(dio.Response<dynamic> response) {
    final body = response.data;
    if (body is String) {
      try {
        final exactJson = body.replaceAllMapped(_rwaBalanceJsonToken, (match) {
          final key = match[1];
          if (key == null || !_rwaBalanceAmountFields.contains(jsonDecode(key))) {
            return match[0]!;
          }
          return '$key${match[2]}"${match[3]}"';
        });
        response.data = jsonDecode(exactJson);
      } on FormatException {
        throw const FormatException('无效的 RWA 合约余额接口响应');
      }
    }
    return MSXDioWrapper.responseWrapper(response);
  }

  /// 资金账户资产。折 U 估值无法解析时返回 null，页面显示 --，不用 0 代替失败。
  Future<MSXFundAccountBalances?> getFundAccountBalances() async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: '$baseUrl/fundAccount/balances',
    );
    return MSXFundAccountBalances.tryParse(result);
  }

  /// 资金账户 USDT 可用额，供划转使用。没有 USDT 时返回 0。请求失败向外抛出。
  Future<String?> getFundAccountAvailableAmount() async {
    final balances = await getFundAccountBalances();
    if (balances == null) {
      return null;
    }
    return balances.usdtWalletBalance;
  }

  /// 资金账户指定币种可用额，供提现使用。没有该币时返回 0。解析失败返回 null。请求失败向外抛出。
  Future<String?> getFundAccountAvailableOf(String currency) async {
    final balances = await getFundAccountBalances();
    return balances?.walletBalanceOf(currency);
  }

  /// 提现可用额。USDT 取资金账户 walletBalance，其他币种取 RWA 现货 availableAmount。
  /// 没有该币返回 0，解析失败返回 null，请求失败向外抛出。
  Future<String?> getWithdrawAvailableOf(String currency) async {
    if (MSXWithdrawBalanceSource.usesFundAccount(currency)) {
      return getFundAccountAvailableOf(currency);
    }
    final balances = await getWithdrawSpotBalances();
    if (balances == null) {
      return null;
    }
    return MSXWithdrawBalanceSource.rwaAvailableOf(balances, currency);
  }

  /// 提现币种配置。USDT 查普通现货配置，其他币种查 RWA 配置（assetType=1）。
  /// 找不到返回 null；RWA 配置请求失败向外抛出。
  Future<MSXCurrencyConfig?> getWithdrawCurrencyConfig(String currency) async {
    if (MSXWithdrawBalanceSource.usesFundAccount(currency)) {
      final spotConfigs = await (_spotCurrenciesLoad ??
          MSXCurrencyConfigRepository().asynGetAllCurrencyConfig)();
      return MSXWithdrawBalanceSource.configOf(
        currency,
        spotConfigs: spotConfigs,
        rwaConfigs: null,
      );
    }
    final rwaConfigs = await getRwaCurrencies();
    return MSXWithdrawBalanceSource.configOf(
      currency,
      spotConfigs: null,
      rwaConfigs: rwaConfigs,
    );
  }

  /// 资金账户流水。响应无法解析时返回 null，由页面显示失败而不是空列表。
  Future<MSXNewFundingRecordPage?> getFundRecords(
    MSXNewFundingRecordQuery query,
  ) async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: '$baseUrl/fund/records',
      queryParameters: query.toParameters(),
    );
    return MSXNewFundingRecordPage.tryParse(
      result,
      page: query.page,
      pageSize: query.size,
    );
  }

  /// 资金记录页「充币」Tab：按查询条件（默认资金账户 `bizType=15`）获取充值订单列表。解析失败返回 null。
  Future<MSXFundingDepositPage?> getFundingDepositOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: '/ex/spot/wallet/deposit/history',
      queryParameters: query.toParameters(),
    );
    return MSXFundingDepositPage.tryParse(
      result,
      page: query.page,
      pageSize: query.size,
    );
  }

  /// 资金记录页「提币」Tab：按查询条件（默认资金账户 `bizType=15`）获取提现订单列表。解析失败返回 null。
  Future<MSXFundingWithdrawPage?> getFundingWithdrawOrders(
    MSXFundingWalletOrderQuery query,
  ) async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: '/ex/spot/wallet/withdraw/history',
      queryParameters: query.toParameters(),
    );
    return MSXFundingWithdrawPage.tryParse(
      result,
      page: query.page,
      pageSize: query.size,
    );
  }

  /// 资金记录页「划转」Tab：按游标分页查询资金账户（默认 `baseBizType=FUND`）划转记录。解析失败返回 null。
  Future<MSXFundingTransferPage?> getFundingTransferRecords(
    MSXFundingTransferQuery query,
  ) async {
    final result = await (_balanceRequest ?? MSXRequest()).get(
      path: '$baseUrl/fund/transfer-record',
      queryParameters: query.toParameters(),
    );
    return MSXFundingTransferPage.tryParse(
      result,
      limit: query.limit,
    );
  }

  /// Pre-IPO 持仓。解析失败返回 null，页面显示加载失败，不用空列表代替。
  Future<MSXPreIpoAssetPage?> getPreIpoAssets({int pageIndex = 1}) async {
    final result = await MSXRequest().post(
      path: '/api/v1/ipo/asset/myAsset',
      data: MSXPreIpoQuery.parameters(pageIndex: pageIndex),
    );
    return MSXPreIpoAssetPage.tryParse(result);
  }

  /// Pre-IPO 认购订单。解析失败返回 null。
  Future<MSXPreIpoSubscriptionPage?> getPreIpoSubscriptions({
    int pageIndex = 1,
  }) async {
    final result = await MSXRequest().get(
      path: '/api/v1/ipo/asset/subscription/list',
      queryParameters: MSXPreIpoQuery.parameters(pageIndex: pageIndex),
    );
    return MSXPreIpoSubscriptionPage.tryParse(result);
  }

  /// Pre-IPO 全部剩余持仓的 USDT 估值。解析失败返回 null，页面显示 --。
  Future<MSXPreIpoValuation?> getPreIpoValuation() async {
    final result = await MSXRequest().get(
      path: '/api/v1/ipo/asset/valuation',
    );
    return MSXPreIpoValuation.tryParse(result);
  }

  /// Pre-IPO 赎回订单。解析失败返回 null。
  Future<MSXPreIpoRedemptionPage?> getPreIpoRedemptions({
    int pageIndex = 1,
  }) async {
    final result = await MSXRequest().get(
      path: '/api/v1/ipo/asset/redemption/list',
      queryParameters: MSXPreIpoQuery.parameters(pageIndex: pageIndex),
    );
    return MSXPreIpoRedemptionPage.tryParse(result);
  }

  /// 资金总览页面数据
  Future<MSXWalletOverViewModel?> getOverviewData(
      {required String convert}) async {
    final result =
    await MSXRequest().get(path: "$baseUrl/balance/total", queryParameters: {
      'convert': convert,
    });
    return result == null ? null : MSXWalletOverViewModel.fromJson(result);
  }

  /// 杠杆资产
  Future<MSXWalletLeverViewModel?> getMarginAssetData(
      {required String convert}) async {
    final result = await MSXRequest().get(
        path: "$baseUrl/lever/balances", queryParameters: {'convert': convert});
    return result == null ? null : MSXWalletLeverViewModel.fromJson(result);
  }

  /// 合约U本位 币本位支持的币种列表
  Future<List<String?>?> getFuturesUOrBSupportCoinList(
      {required String urlStr}) async {
    final result = await MSXRequest().get(
      path: "/ex/$urlStr/user/public/compat/coins",
    );
    Map<String, dynamic> jsonResult = {"coinList": result};
    MSXWalletContractAllCoinModel parsedList =
        MSXWalletContractAllCoinModel.fromJson(jsonResult);
    return result == null ? null : parsedList.coinList;
  }

  /// 代金券余额，返回规范化后的十进制字符串，避免经 double 转换丢精度或出现科学计数法。
  /// 按十进制解析并规范化（去掉多余尾零）；接口为 JSON 数字时只能取其最短表示，精度以后端为准。
  /// 无法解析、非有限数或负数一律按 "0"，请求失败也按 "0"，不影响合约余额展示。
  Future<String> fetchCouponBalanceText({bool isU = true}) async {
    try {
      final pathSegment = isU ? 'future-u' : 'future-b';
      final response = await (_balanceRequest ?? MSXRequest()).get(
        path: '/ex/$pathSegment/user/welfare/coupon',
        queryParameters: {'coin': 'usdt'},
      );
      return _parseVoucherText(response);
    } catch (error) {
      // 代金券只是余额附加信息，失败时按 0 展示，同时记录异常类型便于排查。
      logger.w('代金券余额请求失败: ${error.runtimeType}');
      return '0';
    }
  }

  /// 把单个候选值解析为非负十进制字符串；无法解析时返回 null，让调用方继续尝试下一个候选字段。
  String? _tryParseVoucherValue(dynamic value) {
    Decimal? parsed;
    if (value is num) {
      if (!value.isFinite) return null;
      parsed = Decimal.tryParse(value.toString());
    } else if (value is String) {
      parsed = Decimal.tryParse(value.trim());
    }
    if (parsed == null) return null;
    if (parsed < Decimal.zero) return '0';
    return parsed.toString();
  }

  String _parseVoucherText(dynamic response) {
    final direct = _tryParseVoucherValue(response);
    if (direct != null) {
      return direct;
    }
    if (response is Map) {
      // 兼容多种后端字段名，按优先级取第一个可解析的值。
      final candidates = [
        response['amount'],
        response['couponAmount'],
        response['coupon'],
        response['value'],
        response['data'],
      ];
      for (final item in candidates) {
        final parsed = _tryParseVoucherValue(item);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return '0';
  }

  /// 链上资产
  Future<MSXWalletOnChainTotalModel?> getOnChainTotalAmount() async {
    // final result = await MSXRequest().get(
    //   path: "/cedefi/private/api/ex/asset/info",
    // );
    // return result == null ? null : MSXWalletOnChainTotalModel.fromJson(result);
    return null;
  }

  /// 合约U本位 币本位总资产
  Future<MSXWalletContractTotalModel?> getFuturesUOrBTotalAmount(
      {required String urlStr}) async {
    final result = await MSXRequest().get(
      path: "/$urlStr/user/compat/balance/convert",
    );
    return result == null ? null : MSXWalletContractTotalModel.fromJson(result);
  }

  /// 链上资产列表
  Future<List<MSXWalletOnchainListModel>?> getOnChainTotalList() async {
    // final result = await MSXRequest().get(
    //   path: "/cedefi/private/api/ex/asset/list",
    // );
    // if (result != null && result is List) {
    //   return result.map((e) {
    //     return MSXWalletOnchainListModel.fromJson(e);
    //   }).toList();
    // }
    return null;
  }

  /// 获取链上资产流水列表
  Future<List<MSXWalletAssetBillModel>?> getOnChainAssetBillList(
      {int? pageNum,
      String? startTime,
      String? endTime,
      String? symbol,
      int? opCode}) async {
    Map<String, dynamic> queryParameters = {'pageSize': 20};
    queryParameters.addIf(pageNum != null, 'pageNum', pageNum!);
    queryParameters.addIf(startTime != null, 'startTime', startTime!);
    queryParameters.addIf(endTime != null, 'endTime', endTime!);
    queryParameters.addIf(symbol != null, 'symbol', symbol!);
    queryParameters.addIf(opCode != null, 'opCode', opCode!);

    // final resultJson = await MSXRequest()
    //     .get(
    //         path: "/cedefi/private/api/ex/asset/bill/list",
    //         queryParameters: queryParameters)
    //     .onError((error, stackTrace) {
    // });
    //
    // List<Map<String, dynamic>> jsonList = [];
    // if (resultJson["items"] != null) {
    //   jsonList = resultJson["items"].cast<Map<String, dynamic>>();
    // }
    //
    // if (jsonList.length > 0) {
    //   return jsonList.map((e) {
    //     return MSXWalletAssetBillModel.fromJson(e);
    //   }).toList();
    // }
    return [];
  }

  /// 获取链上资产持仓列表
  Future<List<XCMAssetPositionListModel>?> getOnChainAssetPositionList() async {
    // final resultJson = await MSXRequest()
    //     .get(path: "/cedefi/private/api/ex/asset/positions/list")
    //     .onError((error, stackTrace) {
    // });
    // if (resultJson is List) {
    //   return resultJson.map((e) => XCMAssetPositionListModel.fromJson(e)).toList();
    // }
    return [];
  }

  /// 获取链上资产的筛选列表
  Future<List<MSXWalletAssetBillSymbol>?> getChainSymbol() async {
    // final result = await MSXRequest().get(
    //   path: "/cedefi/private/api/ex/asset/bill/symbolList",
    // );
    //
    // List<Map<String, dynamic>> jsonList = [];
    // if (result["items"] != null) {
    //   jsonList = result["items"].cast<Map<String, dynamic>>();
    // }
    //
    // if (jsonList.length > 0) {
    //   return jsonList.map((e) {
    //     return MSXWalletAssetBillSymbol.fromJson(e);
    //   }).toList();
    // }
    return [];
  }

  ///合约U本位 币本位资产列表
  Future<String?> getWelfareCoupon(
      {required String urlStr, String? coin = 'usdt'}) async {
    final result = await MSXRequest().get(
      queryParameters: {'coin': coin},
      path: "/ex/$urlStr/user/welfare/coupon",
    );
    return result == null ? null : '$result';
  }

  ///合约U本位 币本位资产列表
  Future<List<MSXWalletContractModel?>?> getFuturesUOrBHaveAmountCoinList(
      {required String urlStr}) async {
    final result = await MSXRequest().get(
      path: "/ex/$urlStr/user/compat/balance/list",
    );
    if (result != null && result is List) {
      return result.map((e) {
        return MSXWalletContractModel.fromJson(e);
      }).toList();
    }
    return null;
  }

  // 获取所有币种折算价格
  Future<Map?> getCurrencyConvert({
    String? converts = "usd,btc",
  }) async {
    var params = {
      "converts": converts,
    };
    final result =
        await MSXRequest().get(path: _priceCurrencyPath, queryParameters: params);
    return result is Map ? result : null;
  }

  /// 数字币种进行计价币种转换
  String? calculatePricingCurrency(String coinName, String coinAmount) {
    return MSXAssistPriceRepository().calculateConvertPriceSting(
        coin: coinName, amount: coinAmount, fiat: MSXConvertRepository().currency);
  }

  //获取所有市场的配置信息
  Future<List<MSXSpotMarketConfig>> getMarketConfigList() async {
    var list = await MSXSpotMarketConfigRepository().getSpotMarketConfigFromApi();
    return list;
  }

  ///冻结记录
  Future<List<MSXWalletFrozenSummary>?> getfFrozenSummary(String? currency) async {
    final result = await MSXRequest()
        .get(path: frozenSummaryPath, queryParameters: {'currency': currency!});
    if (result == null) {
      return null;
    }
    if (result is List) {
      return result.map((e) => MSXWalletFrozenSummary.fromJson(e)).toList();
    }
    return [];
  }

  //获取所有杠杆市场的配置信息
  Future<List<MSXLeverMarketConfig?>> getMarginMarketConfigList() {
    return MSXLeverMarketConfigRepository().getLeverMarketConfigFromApi();
  }

  //获取现货币种配置列表
  Future<List<MSXCurrencyConfig?>?> getSpotCoinList(List<int>? ids) {
    return Future(() => MSXCurrencyConfigRepository().getSpotCoinList(ids));
  }

  ///解锁记录
  Future<List<MSXWalletUnlockRecords>?> getUnlockRecords(
      String? currency, String pageIndex) async {
    final result = await MSXRequest().get(
        path: unlockRecordPath,
        queryParameters: {'currency': currency!, "pageIndex": pageIndex});
    if (result == null) {
      return null;
    }
    if (result['items'] is List) {
      List records = result['items'];

      return records.map((e) => MSXWalletUnlockRecords.fromJson(e)).toList();
    }
    return [];
  }

  ///获取充值详情
  Future<MSXWalletsBillDetailModel?> getDepositDetail(String bizId) async {
    final result = await MSXRequest().get(
      path: '$spotBillRechageDetailPath$bizId',
      routeTemplate: '$spotBillRechageDetailPath:bizId',
    );
    if (result == null) {
      return null;
    }
    return MSXWalletsBillDetailModel.fromJson(result);
  }

  ///资金账单列表
  Future<MSXWalletBillListTotal?> getSpotBills(
      String currency, String types, String? fromId) async {
    Map<String, String> params = {
      'currency': currency,
      'types': types,
      'limit': '10'
    };
    if (fromId != null) {
      params['fromId'] = fromId;
    }
    final result =
    await MSXRequest().get(path: spotBillPath, queryParameters: params);
    return result == null ? null : MSXWalletBillListTotal.fromJson(result);
  }

  ///获取提现详情
  Future<MSXWalletsBillWithdrawDetailModel?> getWithdrawDetail(
      String bizId, bool fromHistory) async {
    final prefix = fromHistory
        ? spotBillWithdrawV2DetailPath
        : spotBillWithdrawDetailPath;
    final result = await MSXRequest().get(
      path: '$prefix$bizId',
      routeTemplate: '$prefix:bizId',
    );
    if (result == null) {
      return null;
    }

    return MSXWalletsBillWithdrawDetailModel.fromJson(result);
  }

  //提现加急
  Future<dynamic> withdrawUrge(String id) async {
    final result = await MSXRequest().put(
      path: '$spotBillUrgeActionPath$id',
      routeTemplate: '$spotBillUrgeActionPath:id',
    );
    return result;
  }

  ///取消提现
  Future<dynamic> cancleWithdraw(String id) async {
    final result = await MSXRequest().delete(
      path: '$spotBillWithdrawCanclePath$id',
      routeTemplate: '$spotBillWithdrawCanclePath:id',
    );
    return result;
  }

  ///获取币种的市场配置
  Future<List<MSXSpotTicker24h>> getSpotCoinMarketConfig(String coin,
      {MSXSpotProduct product = MSXSpotProduct.spot}) async {
    // RWA 详情先加载本产品交易对，再用 assetType=1 查询行情，避免混入普通现货。
    final marketRepository = MSXSpotMarketConfigRepository.forProduct(product);
    if (product == MSXSpotProduct.rwa) {
      await marketRepository.updateMarketConfigFuture();
    }
    List<MSXSpotMarketConfig> coinMarketList = marketRepository
        .getAllMarketConfig()
        .filter((element) {
          String base = element.baseCurrency ?? '';
          String quote = element.quoteCurrency ?? '';

          return base.toLowerCase() == coin.toLowerCase() ||
              quote.toLowerCase() == coin.toLowerCase();
        })
        .toList()
        .filter((element) {
          return element.displayLevel == MSXSpotMarketDisplayLevel.full ||
              element.displayLevel == MSXSpotMarketDisplayLevel.search;
        })
        .toList();
    coinMarketList = coinMarketList
        .sortedWith(
            (a, b) => (b.displayWeight ?? 0).compareTo(a.displayWeight ?? 0))
        .toList();

    if (coinMarketList.length >= 4) {
      coinMarketList = coinMarketList.sublist(0, 4);
    }
    final symbols = coinMarketList.map((e) => e.symbol ?? '').toList();

    if (symbols.isEmpty) return [];
    final allTickerList = product == MSXSpotProduct.rwa
        ? await MSXSpotRepository(product: product).ticker24h(
            symbols: symbols, assetType: msxRwaSpotAssetType)
        : await MSXSpotRepository().tickers24hFromCache();
    Map<String, MSXSpotTicker24h> tickers = {};

    allTickerList?.forEach((element) {
      tickers[element.symbol ?? ''] = element;
    });
    List<MSXSpotTicker24h> results = [];

    for (var element in symbols) {
      final ticker = tickers[element];
      if (ticker != null) {
        results.add(ticker);
      } else {
        results.add(MSXSpotTicker24h(symbol: element, changeRate: "0"));
      }
    }
    return results;
  }

  /// 合约体验金列表
  Future<List<MSXFuturesTrialFund>?> getFuturesTrialFundList(
      String apiPath, String? currency) async {
    final result = await MSXRequest()
        .get(path: "/$apiPath$_getFuturesTrialFundPath?currency=$currency");
    if (result == null) {
      return null;
    }
    if (result['items'] is List) {
      List records = result['items'];
      return records.map((e) => MSXFuturesTrialFund.fromJson(e)).toList();
    }
    return [];
  }

  /// 股票持仓数据
  Future<MSXWalletStockModel> getStockBalance() async {
    final result = await MSXRequest()
        .get(path: "/ex/equity/balance/balances");
    if (result == null) {
      return MSXWalletStockModel.fromJson({});
    }
    return MSXWalletStockModel.fromJson(result??{});
  }

  Future currencyConvert({String? convert}) async {}
}
