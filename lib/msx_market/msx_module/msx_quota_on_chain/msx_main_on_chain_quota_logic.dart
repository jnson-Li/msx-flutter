import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_data/msx_on_chain_data_manager.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_chain_list_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_plate_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_debug.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';

class MSXMainOnChainQuotaLogic extends GetxController {
  String? convertUnit;

  RxList<MSXChainListModel> chainList = <MSXChainListModel>[].obs;
  List<MSXChainPlateModel> plateList = [];

  /// 当前选中的链在列表中的索引
  Rxn<int> chainSelectedIndex = Rxn<int>();

  Future<void> getConvertCoinUnit() async {
    final convertCoinUnit = MSXConvertRepository().getLegalTenderUnit();

    convertUnit = convertCoinUnit;
  }

  @override
  void onInit() {
    getConvertCoinUnit();
    super.onInit();
  }

  /// 获取链配置信息，MSXOnChainDataManager().getChainList()带内存缓存
  /// 根据业务场景进行数据加工
  /// 行情页面：all + configs
  /// 币对选择页面：自选 + all + configs
  Future<void> getChainList({
    required BuildContext context,
    required bool isPopup,
  }) async {
    // 链 Tab 文案依赖 context，在请求前生成，避免请求返回后使用已失效的 context。
    final optionalChain =
        isPopup ? MSXChainListModel.optionalChain(context) : null;
    final allChain = MSXChainListModel.allChain(context);
    List<MSXChainListModel> result = await MSXOnChainDataManager().getChainList();
    onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 开始加工链配置数据 hashCode: ${identityHashCode(this)} chain配置数据: ${result.map((e) => e.dispChainName).toList().join(', ')}");
    List<MSXChainListModel> temp = [];
    // 添加自选 Tab选项
    if (optionalChain != null) {
      temp.add(optionalChain);
    }
    // 添加all Tab选项
    temp.add(allChain);
    temp.addAll(result);
    chainList.value = temp.map((e) => e.deepCopy()).toList();
    onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 链配置数据加工完成 hashCode: ${identityHashCode(this)} chain最终配置数据: ${chainList.map((e) => e.dispChainName).toList().join(', ')}");
  }

  /// 获取榜单配置信息，MSXOnChainDataManager().getChainList()带内存缓存
  Future<void> getPlateList({
    required BuildContext context,
    required bool isPopup,
  }) async {
    List<MSXChainPlateModel> result = await MSXOnChainDataManager().getPlateList();
    onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 开始加工榜单配置数据 hashCode: ${identityHashCode(this)} plate配置数据: ${result.map((e) => e.displayName).toList().join(', ')}");
    plateList = result.map((e) => e.deepCopy()).toList();
    onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 榜单配置数据加工完成 hashCode: ${identityHashCode(this)} plate最终配置数据: ${plateList.map((e) => e.displayName).toList().join(', ')}");
  }

  /// 处理链和榜单的归属关系，整合成业务逻辑中需要使用的实际数据
  void processConfigData({
    required BuildContext context,
    required bool isPopup,
  }) {
    onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 开始处理链和榜单的关联关系");
    if (chainList.isEmpty) {
      onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 链的配置数据为空");
      return;
    }
    // 0. 删除多余 || 填充默认
    plateList.removeWhere((e) => e.symbol == "favorite");
    if (plateList.isEmpty) {
      onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 榜单配置数据为空，使用默认的榜单");
      var defaultPlate = MSXChainPlateModel.defaultChainPlateModel(context);
      plateList = [defaultPlate];
      onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 默认的榜单为：${defaultPlate.displayName}");
    }
    // 1. 构建榜单的树形结构（根据 parentId 和 level）
    final Map<int, MSXChainPlateModel> plateMap = {}; // 用于快速查找榜单
    final List<MSXChainPlateModel> topLevelPlates = []; // 存储一级榜单
    for (var plate in plateList) {
      if (plate.plateId == null) continue;
      plateMap[plate.plateId!] = plate;
    }
    for (var plate in plateList) {
      if (plate.isTopLevel) {
        // 这里不需要.deepCopy()，因为需要你从 plateMap[plate.parentId] 取一级榜单进行 subPlateList 的添加
        topLevelPlates.add(plate);
      } else {
        final parent = plateMap[plate.parentId];
        if (parent != null) {
          // 调用.deepCopy()保证不同链下的二级榜单对象是独立的内存数据
          parent.subPlateList ??= [];
          parent.subPlateList!.add(plate.deepCopy());
        }
      }
    }
    // 2. 榜单显示顺序，sort小的在前面
    topLevelPlates.sort((a, b) => (a.sort ?? 0).compareTo(b.sort ?? 0));
    for (var plate in topLevelPlates) {
      plate.subPlateList?.sort((a, b) => (a.sort ?? 0).compareTo(b.sort ?? 0));
    }
    // 3. 将榜单分配给对应的链
    for (var chain in chainList) {
      if (chain.isOptional) continue;
      chain.plateList = [];
      for (var plate in topLevelPlates) {
        if (_isPlateAllowedForChain(plate, chain.chainId)) {
          // 调用.deepCopy()保证不同链下的一级榜单对象是独立的内存数据
          chain.plateList!.add(plate.deepCopy());
        }
      }
      onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, ✅链 '${chain.dispChainName}' (ID: ${chain.chainId}) 分配的榜单:");
      if (chain.plateList.isEmptyOrNull) {
        onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, - 无匹配榜单（配置了榜单，但是有某个链上没有对应的榜单，需要联系后端看是否数据正常数据）, 填充默认榜单");
        chain.plateList = [MSXChainPlateModel.defaultChainPlateModel(context)];
      }
      for (var plate in chain.plateList ?? []) {
        onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, => 一级榜单: ${plate.displayName} (所属链: ${plate.allowChains})");
        for (var subPlate in plate.subPlateList ?? []) {
          onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, ==> 二级榜单: ${subPlate.displayName} (ID: ${subPlate.symbol}), 所属链: ${subPlate.allowChains}");
        }
      }
    }
    // 4. 处理完毕，手动触发更新，触发页面obx
    onChainApiLog("[OnChainQuotaController] isPopup: $isPopup, 链和榜单的关联关系处理完毕，触发页面刷新");
    chainList.refresh();
  }

  /// 判断榜单是否允许在指定链上显示
  bool _isPlateAllowedForChain(MSXChainPlateModel plate, int? chainId) {
    if (plate.allowChains == 'all') {
      return true;
    }
    if (chainId == null || plate.allowChains == null) {
      return false;
    }
    final allowedChainIds = (plate.allowChains ?? "")
        .split(',')
        .map(int.tryParse)
        .whereType<int>()
        .toList();
    return allowedChainIds.contains(chainId);
  }
}
