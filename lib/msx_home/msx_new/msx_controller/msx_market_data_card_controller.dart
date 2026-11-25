import 'package:get/get.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';

/// 市场数据卡片控制器
class MSXMarketDataCardController extends GetxController {
  final MSXHomeRepository repository = MSXHomeRepository();
  final MSXHostAppRepository _hostAppRepository = MSXHostAppRepository();
  late MSXTopMarketRepository _topMarketRepository;
  
  /// 热门币种数据
  final RxList<dynamic> hotSymbols = <dynamic>[].obs;
  
  /// 新币数据
  final RxList<dynamic> newSymbols = <dynamic>[].obs;
  
  /// 涨幅榜数据
  final RxList<dynamic> increaseSymbols = <dynamic>[].obs;
  
  /// 跌幅榜数据
  final RxList<dynamic> decreaseSymbols = <dynamic>[].obs;
  
  /// 合约数据
  final RxList<dynamic> contractSymbols = <dynamic>[].obs;
  
  /// 是否正在加载市场数据
  final RxBool isLoadingMarketData = false.obs;
  
  /// 市场数据更新时间
  final Rx<DateTime> lastUpdateTime = DateTime.now().obs;
  
  @override
  void onInit() {
    super.onInit();
    _initializeTopMarketRepository();
    loadMarketData();
  }
  
  /// 初始化市场数据仓库
  void _initializeTopMarketRepository() {
    _topMarketRepository = MSXTopMarketRepository();
    // 可以添加监听器
  }
  
  /// 加载市场数据
  Future<void> loadMarketData() async {
    isLoadingMarketData.value = true;
    try {
      // 这里可以添加获取市场数据的逻辑
      // 例如：热门币种、新币、涨跌幅榜等
      await _loadHotSymbols();
      await _loadNewSymbols();
      await _loadIncreaseSymbols();
      await _loadDecreaseSymbols();
      await _loadContractSymbols();
      
      lastUpdateTime.value = DateTime.now();
    } catch (e) {
    } finally {
      isLoadingMarketData.value = false;
    }
  }
  
  /// 加载热门币种
  Future<void> _loadHotSymbols() async {
    try {
      // 这里添加获取热门币种的逻辑
      // final result = await repository.getHotSymbols();
      // hotSymbols.value = result ?? [];
    } catch (e) {
    }
  }
  
  /// 加载新币
  Future<void> _loadNewSymbols() async {
    try {
      // 这里添加获取新币的逻辑
    } catch (e) {
    }
  }
  
  /// 加载涨幅榜
  Future<void> _loadIncreaseSymbols() async {
    try {
      // 这里添加获取涨幅榜的逻辑
    } catch (e) {
    }
  }
  
  /// 加载跌幅榜
  Future<void> _loadDecreaseSymbols() async {
    try {
      // 这里添加获取跌幅榜的逻辑
    } catch (e) {
    }
  }
  
  /// 加载合约数据
  Future<void> _loadContractSymbols() async {
    try {
      // 这里添加获取合约数据的逻辑
    } catch (e) {
    }
  }
  
  /// 刷新市场数据
  Future<void> refreshMarketData() async {
    await loadMarketData();
  }
  
  /// 开始市场数据监听
  void startMarketDataFollow() {
    try {
      _topMarketRepository.startTopMarketFollow();
    } catch (e) {
    }
  }
  
  /// 停止市场数据监听
  void stopMarketDataFollow() {
    try {
      _topMarketRepository.stopTopMarketFollow();
    } catch (e) {
    }
  }
  
  /// 获取市场数据
  Map<String, dynamic> getMarketData() {
    return {
      'hotSymbols': hotSymbols,
      'newSymbols': newSymbols,
      'increaseSymbols': increaseSymbols,
      'decreaseSymbols': decreaseSymbols,
      'contractSymbols': contractSymbols,
      'isLoading': isLoadingMarketData.value,
      'lastUpdateTime': lastUpdateTime.value,
    };
  }
  
  @override
  void onClose() {
    super.onClose();
    stopMarketDataFollow();
  }
} 