import 'dart:convert';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:get/get.dart';

import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_financial_product_model.dart';

/// 金融产品数据服务（单例）
/// 用于交易 tab 和资产 tab
class MSXFinancialProductDataService extends GetxController {
  static const String _cacheKey = 'financial_product_list_cache';

  /// 金融产品列表
  final RxList<MSXFinancialProductModel> productList = <MSXFinancialProductModel>[].obs;

  /// 是否正在加载
  final RxBool isLoading = false.obs;

  /// 是否已经加载过数据
  final RxBool hasLoadedData = false.obs;

  /// 仓库
  late MSXHomeRepository _homeRepository;

  /// 是否正在请求中（防止重复请求）
  bool _isRequesting = false;

  @override
  void onInit() {
    super.onInit();
    _initRepository();
    // 初始化时加载缓存数据
    _loadCacheData();
  }

  /// 初始化仓库
  void _initRepository() {
    try {
      _homeRepository = Get.find<MSXHomeRepository>();
    } catch (e) {
      _homeRepository = MSXHomeRepository();
    }
  }

  /// 加载缓存数据
  Future<void> _loadCacheData() async {
    try {
      final cacheJson = MSXMMKVUtil.getString(_cacheKey);
      if (cacheJson != null && cacheJson.isNotEmpty) {
        final List<dynamic> jsonList = jsonDecode(cacheJson);
        final cachedList = jsonList.map((e) => MSXFinancialProductModel.fromJson(e)).toList();
        productList.assignAll(cachedList);
        hasLoadedData.value = true;
      }
    } catch (e) {
    }
  }

  /// 保存数据到缓存
  Future<void> _saveCacheData(List<MSXFinancialProductModel> list) async {
    try {
      final jsonList = list.map((e) => e.toJson()).toList();
      final jsonString = jsonEncode(jsonList);
      MSXMMKVUtil.setString(_cacheKey,jsonString);
    } catch (e) {
    }
  }

  /// 获取金融产品列表
  /// 首先返回缓存数据，然后异步请求接口更新数据
  Future<List<MSXFinancialProductModel>> getProductList({bool forceRefresh = false}) async {
    // 如果有缓存数据且不是强制刷新，先返回缓存数据
    if (!forceRefresh && productList.isNotEmpty) {
      // 异步请求接口更新数据
      _fetchProductListFromApi();
      return productList.toList();
    }

    // 如果没有缓存数据或强制刷新，等待接口返回
    if (!_isRequesting) {
      await _fetchProductListFromApi();
    }

    return productList.toList();
  }

  /// 从接口获取金融产品列表
  Future<void> _fetchProductListFromApi() async {
    // 防止重复请求
    if (_isRequesting) {
      return;
    }

    try {
      _isRequesting = true;
      isLoading.value = true;

      final result = await _homeRepository.getFinancialList();

      if (result != null && result.isNotEmpty) {
        productList.assignAll(result);
        hasLoadedData.value = true;

        // 保存到缓存
        await _saveCacheData(result);

      } else {
        // 接口返回空数据，如果缓存有数据，保持缓存数据
        if (productList.isEmpty) {
          hasLoadedData.value = true;
        }
      }
    } catch (e) {
      // 请求失败时，如果缓存有数据，保持缓存数据
      if (productList.isEmpty) {
        hasLoadedData.value = true;
      }
    } finally {
      _isRequesting = false;
      isLoading.value = false;
    }
  }

  /// 刷新数据（强制从接口获取）
  @override
  Future<void> refresh() async {
    await getProductList(forceRefresh: true);
  }

  /// 清除缓存
  Future<void> clearCache() async {
    try {
      MSXMMKVUtil.remove(_cacheKey);
      productList.clear();
      hasLoadedData.value = false;
    } catch (e) {
    }
  }

  /// 根据币种名称获取产品
  MSXFinancialProductModel? getProductByCurrencyName(String currencyName) {
    try {
      return productList.firstWhere(
        (product) => product.currencyName?.toLowerCase() == currencyName.toLowerCase(),
      );
    } catch (e) {
      return null;
    }
  }

  /// 根据产品ID获取产品
  MSXFinancialProductModel? getProductByProductId(String productId) {
    try {
      return productList.firstWhere(
        (product) => product.productId == productId,
      );
    } catch (e) {
      return null;
    }
  }
}
