import 'package:msx/msx_extension/msx_json_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';

/// 榜单模型数据，在行情页面中的二级Tab中显示，与现货合约中的二级板块类似
class MSXChainPlateModel {
  /// 榜单id
  int? plateId;

  /// 榜单名称，唯一标识，获取代币列表需要用该字段作为入参
  String? symbol;

  /// 榜单中文展示名称
  String? cName;

  /// 榜单英文展示名称，非中文环境下使用英文展示
  String? eName;

  /// 榜单图标，仅web端需要展示图标，app暂不需要
  String? icon;

  /// 榜单图标位置，仅web端需要展示图标，app暂不需要
  String? iconPosition;

  /// 暂时无用，使用时和后端对接
  String? rootName;

  /// 榜单支持的时间选项，获取代币列表需要用该字段作为入参
  String? allSelectTimes;

  /// 榜单所属链，用于处理哪条链下需要展示该榜单
  /// "allow_chains": "all" => 所有链都要展示
  /// "allow_chains": "210000,9999" => 分隔后和链id做匹配，字段包含链的id则展示
  String? allowChains;

  /// 父级榜单的id
  int? parentId;

  /// 榜单的所属层级，比如一级榜单、二级榜单，暂无三级榜单
  /// App行情页中的布局是
  /// 一级Tab: OnChain
  /// 二级Tab: 自选(币对选择弹窗中才有) | 全部 | BSC后端返回的链列表
  /// 三级Tab: 自定义榜单(可能会有多级榜单，UI展示待确认)
  int? level;

  /// 榜单排序，sort值小的排在前面显示
  int? sort;

  MSXChainPlateModel({
    this.plateId,
    this.symbol,
    this.cName,
    this.eName,
    this.icon,
    this.iconPosition,
    this.rootName,
    this.allSelectTimes,
    this.allowChains,
    this.parentId,
    this.level,
    this.sort,
    this.subPlateList,
  });

  /// 非接口返回字段，记录当前榜单下选中的时间间隔选中索引
  int intervalSelectedIndex = 0;

  /// 非接口返回字段，由业务逻辑根据level、parentId字段构建子集
  List<MSXChainPlateModel>? subPlateList;

  /// 非接口返回字段，记录当前选中的二级榜单id
  int? selectedSubPlateId;

  /// 非接口返回字段，根据当前语言返回实际显示的名称
  String? get displayName {
    final lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    if (lang == 'zh_CN' || lang == 'zh_TW') {
      return cName;
    } else {
      return eName;
    }
  }

  /// 非接口返回字段，是否为一级榜单
  bool get isTopLevel => parentId == 0;

  MSXChainPlateModel.fromJson(Map<String, dynamic> json) {
    plateId = json.getInt('id');
    symbol = json.getString('symbol');
    cName = json.getString('china_name');
    eName = json.getString('english_name');
    icon = json.getString('icon');
    iconPosition = json.getString('icon_position');
    rootName = json.getString('root_name');
    allSelectTimes = json.getString('all_select_times');
    allowChains = json.getString('allow_chains');
    parentId = json.getInt('parent_id');
    level = json.getInt('level');
    sort = json.getInt('sort');
  }

  /// 异常情况兜底处理，默认显示热门板块
  ///     {
  ///       "id": 5,
  ///       "symbol": "hot",
  ///       "china_name": "热门",
  ///       "english_name": "hot",
  ///       "icon": "https://web.jucoin.online/cdn/coin/ranking/hot.png",
  ///       "icon_position": "left",
  ///       "root_name": "OnChain",
  ///       "all_select_times": "5m,1h,4h,1d",
  ///       "allow_chains": "all",
  ///       "parent_id": 0,
  ///       "level": 1,
  ///       "sort": 2
  ///     },
  static MSXChainPlateModel defaultChainPlateModel(BuildContext context) {
    return MSXChainPlateModel(
      plateId: 5,
      symbol: "hot",
      cName: context.l10n().on_chain_hot_coin_title,
      eName: context.l10n().on_chain_hot_coin_title,
      icon: "https://web.jucoin.online/cdn/coin/ranking/hot.png",
      iconPosition: "left",
      rootName: "OnChain",
      allSelectTimes: "5m,1h,4h,1d",
      allowChains: "all",
      parentId: 0,
      level: 1,
      sort: 1,
    );
  }

  /// 深度拷贝方法 - 创建完全独立的对象副本
  /// 业务逻辑中会通过 selectedSubPlateId 记录当前选中的二级榜单
  MSXChainPlateModel deepCopy() {
    return MSXChainPlateModel()
      ..plateId = plateId
      ..symbol = symbol
      ..cName = cName
      ..eName = eName
      ..icon = icon
      ..iconPosition = iconPosition
      ..rootName = rootName
      ..allSelectTimes = allSelectTimes
      ..allowChains = allowChains
      ..parentId = parentId
      ..level = level
      ..sort = sort
      ..selectedSubPlateId = selectedSubPlateId
      ..subPlateList = subPlateList?.map(
        (subPlate) => subPlate.deepCopy(),
      ).toList();
  }
}