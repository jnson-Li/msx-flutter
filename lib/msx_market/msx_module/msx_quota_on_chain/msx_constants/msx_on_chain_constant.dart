import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';

///**** 行情相关逻辑已不需要这些枚举类型处理业务逻辑，均为后端配置参数，仅保留当做替换魔法值使用 ********/
enum MSXListChainType {
  all('all'),
  solana('solana'),
  msxChain('juchain');

  const MSXListChainType(this.chainName);

  final String chainName;
}

enum MSXListType {
  hot, //热门币种
  mostly, //主流币种
}

///**** 行情相关逻辑已不需要这些枚举类型处理业务逻辑，均为后端配置参数，仅保留当做替换魔法值使用 ********/

enum MSXOnChainInterval {
  minute5('5m'),
  hour1('1h'),
  hour4('4h'),
  day1('1d');

  const MSXOnChainInterval(this.key);

  final String key;
}

extension MSXOnChainIntervalExt on MSXOnChainInterval {
  String showName(BuildContext context) {
    switch (this) {
      case MSXOnChainInterval.minute5:
        return context.l10n().on_chain_time_interval_5m;
      case MSXOnChainInterval.hour1:
        return context.l10n().on_chain_time_interval_1h;
      case MSXOnChainInterval.hour4:
        return context.l10n().on_chain_time_interval_4h;
      case MSXOnChainInterval.day1:
        return context.l10n().on_chain_time_interval_1d;
    }
  }
}
///**** 行情相关逻辑已不需要这些枚举类型处理业务逻辑，均为后端配置参数，仅保留当做替换魔法值使用 ********/


enum MSXSceneType {
  normal, //通用行情
  drawer, //侧边栏页面
}

const String solChain = 'solana';

extension MSXSortTypeExt on MSXQuotaSortTypeEnum {
  void generateOnChainParams(Map<String, dynamic> map) {
    if (this != MSXQuotaSortTypeEnum.none) {
      String orderBy = '';
      String orderType = ''; //desc,asc
      if (this == MSXQuotaSortTypeEnum.nameUp) {
        orderBy = 'baseSymbol';
        orderType = 'asc';
      } else if (this == MSXQuotaSortTypeEnum.nameDown) {
        orderBy = 'baseSymbol';
        orderType = 'desc';
      } else if (this == MSXQuotaSortTypeEnum.volUp) {
        orderBy = 'tradingVolume';
        orderType = 'asc';
      } else if (this == MSXQuotaSortTypeEnum.volDown) {
        orderBy = 'tradingVolume';
        orderType = 'desc';
      } else if (this == MSXQuotaSortTypeEnum.lastUp) {
        orderBy = 'latestPriceInUsd';
        orderType = 'asc';
      } else if (this == MSXQuotaSortTypeEnum.lastDown) {
        orderBy = 'latestPriceInUsd';
        orderType = 'desc';
      } else if (this == MSXQuotaSortTypeEnum.crUp) {
        orderBy = 'priceChange';
        orderType = 'asc';
      } else if (this == MSXQuotaSortTypeEnum.crDown) {
        orderBy = 'priceChange';
        orderType = 'desc';
      }
      map['orderBy'] = orderBy;
      map['orderType'] = orderType;
    }
  }
}