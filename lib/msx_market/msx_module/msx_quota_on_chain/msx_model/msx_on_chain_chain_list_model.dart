import 'package:msx/msx_extension/msx_json_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_plate_model.dart';

/// 链模型数据
class MSXChainListModel {
  /// 链id，与榜单配置中的allow_chains做匹配，筛选归属关系
  int? chainId;

  /// 链名称，唯一标识，获取代币列表需要用该字段作为入参
  String? chainName;

  /// 展示名称
  String? dispChainName;

  /// 展示名称缩写
  String? dispShortName;

  /// 链图标
  String? imageUrl;

  /// 最小下单数量，业务逻辑中暂时没用上
  String? minOrderAmount;

  /// 非接口返回字段，由业务逻辑根据 chainId 和榜单中的 allow_chains 字段构建子集
  List<MSXChainPlateModel>? plateList;

  /// 非接口返回字段，记录当前选中的一级榜单id
  int? selectedPlateId;

  MSXChainListModel({
    this.chainId,
    this.chainName,
    this.dispChainName,
    this.dispShortName,
    this.imageUrl,
    this.minOrderAmount,
  });

  MSXChainListModel.fromJson(Map<String, dynamic> json) {
    chainId = json.getInt('chain_id');
    chainName = json.getString('chain_name');
    dispChainName = json.getString('disp_chain_name');
    dispShortName = json.getString('short_name');
    imageUrl = json.getString('image_url');
    minOrderAmount = json.getString('min_order_amount');
  }


  bool get isJuChain => chainName == 'juchain';

  /// 与链同级Tab的选项，币对选择弹窗中包含该Tab选项
  bool get isOptional => chainName == 'optional';
  static MSXChainListModel optionalChain(BuildContext context) {
    return MSXChainListModel(
      chainName: "optional",
      dispChainName: context.l10n().optional,
    );
  }

  /// 与链同级Tab的选项，币对选择弹窗中包含该Tab选项
  bool get isAll => chainName == 'all';
  static MSXChainListModel allChain(BuildContext context) {
    return MSXChainListModel(
      chainName: "all",
      imageUrl: MsximageAsset.assetSvgMsxOnChainLogoAll,
      dispChainName: context.l10n().on_chain_all_chain,
      dispShortName: context.l10n().qutoa_all_name,
    );
  }

  /// 深度拷贝方法 - 创建完全独立的对象副本
  MSXChainListModel deepCopy() {
    return MSXChainListModel()
      ..chainId = chainId
      ..chainName = chainName
      ..dispChainName = dispChainName
      ..dispShortName = dispShortName
      ..imageUrl = imageUrl
      ..minOrderAmount = minOrderAmount
      ..selectedPlateId = selectedPlateId
      ..plateList = plateList?.map(
        (plate) => plate.deepCopy(),
      ).toList();
  }
}
