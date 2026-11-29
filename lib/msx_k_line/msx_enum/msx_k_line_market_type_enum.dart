import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_apis/web_socket/futures_web_socket_manager.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

enum MSXKlineMarketType {
  /// 现货
  spot('1'),

  /// U本位合约 uNewype
  uType('2'),

  /// 交割U本位合约 deNewType
  deUType('3'),

  /// 预测合约 foreType
  forceType('4'),

  /// 币本位合约 cNewType
  cType('5'),

  /// 交割币本位合约 deCnewType
  deCType('6'),

  /// 模拟U本位 simuNewType
  simUType('7'),

  /// 模拟币本位 simcNewType
  simCType('8'),

  /// 杠杆
  margin('9'),

  ///onChain
  onChainType('10'),

  /// 股票交易
  stock('11'),

  /// RWA U本位合约，使用独立的账户状态、市场配置与接口路径。
  rwaFutures('12');

  final String value;

  const MSXKlineMarketType(this.value);

  static MSXKlineMarketType? fromString(dynamic value) =>
      MSXKlineMarketType.values.firstOrNullWhere((element) => element.value == value);

  /// 在APP端存储的key
  String get appLocalKey {
    return "kFuturesAmountType-$value";
  }

  /// 是否是币本位
  bool get isCoinMode {
    switch (this) {
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.simCType:
        return true;
      default:
        return false;
    }
  }

  String get eventTrackType {
    switch (this) {
      case MSXKlineMarketType.uType:
        return 'USDT-M';
      case MSXKlineMarketType.cType:
        return 'COIN-M';
      case MSXKlineMarketType.spot:
        return 'spot';
      case MSXKlineMarketType.rwaFutures:
        return 'RWA-FUTURES';
      default:
        return 'spot';
    }
  }

  /// 合约 WS manager
  FuturesWsManager wsManager({bool isUser = false}) {
    switch (this) {
      case MSXKlineMarketType.rwaFutures:
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
        return isUser ? FuturesWsManager.userManager : FuturesWsManager.manager;
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        return isUser ? FuturesWsManager.simUserManager : FuturesWsManager.simManager;
      default:
        return isUser ? FuturesWsManager.userManager : FuturesWsManager.manager;
    }
  }

  bool isDemoFutures() {
    switch (this) {
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.onChainType:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.rwaFutures:
        return false;
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        return true;
    }
  }

  /// K 线周期是否跟数字货币现货走。RWA 现货详情共用这套周期，分时回包是 1m。
  bool get usesSpotKlineInterval {
    switch (this) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.stock:
        return true;
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
      case MSXKlineMarketType.onChainType:
      case MSXKlineMarketType.rwaFutures:
        return false;
    }
  }

  /// 是否是现货（spot、margin）
  bool get isSpot {
    switch (this) {
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.onChainType:
        return true;
      case MSXKlineMarketType.rwaFutures:
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
        return false;
    }
  }

  String futuresTypeApi() {
    switch (this) {
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
        return 'future-u';
      case MSXKlineMarketType.rwaFutures:
        return 'future-u';
      case MSXKlineMarketType.simUType:
        return 'fapp-mock/future-u';
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
        return 'future-c';
      case MSXKlineMarketType.simCType:
        return 'fapp-mock/future-c';
      default:
        return 'future-u';
    }
  }

  /// 市场身份用于事件和缓存；RWA 与普通 U 共用网关但必须保留独立身份。
  String futuresMarketKey() =>
      this == MSXKlineMarketType.rwaFutures ? 'rwa-futures' : futuresTypeApi();

  /// 业务路径单独生成，RWA 标识位于 user、trade、market 等业务段之后。
  String futuresApiPath(String business) =>
      msxFuturesApiPathForMarketKey(futuresMarketKey(), business);

  /// 统一 U 本位账户接口的数字品种过滤值。
  int? get accountAssetType {
    if (this == MSXKlineMarketType.rwaFutures) return 1;
    if (this == MSXKlineMarketType.uType ||
        this == MSXKlineMarketType.deUType ||
        this == MSXKlineMarketType.forceType) {
      return 0;
    }
    return null;
  }

  MSXKlineMarketType? get unifiedFuturesPeer {
    final assetType = accountAssetType;
    if (assetType == null) return null;
    return assetType == 0 ? MSXKlineMarketType.rwaFutures : MSXKlineMarketType.uType;
  }

  String get typeKey {
    switch (this) {
      case MSXKlineMarketType.stock:
        return 'k_stock_';
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        return 'k_spot_';
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
        return 'k_futures_u_';
      case MSXKlineMarketType.rwaFutures:
        return 'k_futures_rwa_';
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
        return 'k_futures_c_';
      case MSXKlineMarketType.simUType:
        return 'k_sim_u_';
      case MSXKlineMarketType.simCType:
        return 'k_sim_c_';
      case MSXKlineMarketType.onChainType:
        return 'k_on_chain_';
    }
  }

  bool get isFutureU {
    switch (this) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.onChainType:
      case MSXKlineMarketType.margin:
        return false;
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.forceType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.rwaFutures:
        return true;
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.simCType:
        return false;
    }
  }

  /// 判断接口类型对应的保证金模式。RWA U 本位仍属于 U 本位语义，
  /// 但接口路由前缀独立，因此页面不能用路由字符串是否等于 `future-u` 判断。
  static bool isUFuturesApiType(String apiType) {
    return apiType == MSXKlineMarketType.uType.futuresTypeApi() ||
        apiType == MSXKlineMarketType.rwaFutures.futuresMarketKey() ||
        apiType == MSXKlineMarketType.deUType.futuresTypeApi() ||
        apiType == MSXKlineMarketType.forceType.futuresTypeApi() ||
        apiType == MSXKlineMarketType.simUType.futuresTypeApi();
  }

  /// 获取合约市场的显示名称
  String getSliderViewShowName(
    String symbol, {
    MSXFuturesSymbolModel? futuresConfig,
    MSXSpotMarketConfig? spotConfig,
  }) {
    switch (this) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        final displayName = spotConfig?.displayName;
        if (displayName != null) {
          return displayName;
        }
        return symbol.replaceFirst('_', '/').toUpperCase();
      default:
        //展示拼接名称
        final symbolName = symbol.replaceFirst('_', '').toUpperCase();
        if (futuresConfig != null) {
          var res = symbolName;
          if (futuresConfig.contractType.toUpperCase() == 'PERPETUAL') {
            //取symbol
          } else if (futuresConfig.contractType.toUpperCase() == 'PREDICT') {
            final appInfo = MSXAppInfoManager().appInfo;
            if (appInfo?.lang == 'zh_TW' || appInfo?.lang == 'zh_CN') {
              res = futuresConfig.cnName;
            } else {
              res = futuresConfig.enName;
            }
          } else {
            //交割
            res = futuresConfig.pair.replaceFirst('_', '').toUpperCase();
          }
          return res;
        } else {
          return symbolName;
        }
    }
  }

  /// 获取交易对名称是否是永续跟交割预测
  String getPerpetualName(BuildContext context, String symbol, MSXFuturesSymbolModel? config) {
    if (config != null) {
      if (config.contractType.toUpperCase() == 'PERPETUAL') {
        return context.l10n().flutter_futures_contract_swap;
      } else if (config.contractType.toUpperCase() == 'PREDICT') {
        return context.l10n().flutter_futures_forecast;
      } else {
        var res = context.l10n().flutter_futures_contract_delivery;
        final appInfo = MSXAppInfoManager().appInfo;
        if (appInfo?.lang == 'zh_TW' || appInfo?.lang == 'zh_CN') {
          res = config.cnName;
        } else {
          res = config.enName;
        }
        if (res.length > 8) {
          res = res.substring(0, res.length - 6) + res.substring(res.length - 4);
        }
        res = res.replaceFirst('${config.pair} ', '');
        return res;
      }
    } else {
      return '';
    }
  }

  /// 转为合约市场类型
  MSXFuturesType? get futuresType => _toFuturesType();

  MSXFuturesType? _toFuturesType() {
    switch (this) {
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
      case MSXKlineMarketType.stock:
      case MSXKlineMarketType.onChainType:
        return null;
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.rwaFutures:
        return MSXFuturesType.uFuturesPerpetual;
      case MSXKlineMarketType.deUType:
        return MSXFuturesType.uFuturesDelivery;
      case MSXKlineMarketType.forceType:
        return MSXFuturesType.uFuturesPrediction;
      case MSXKlineMarketType.cType:
        return MSXFuturesType.coinFuturesPerpetual;
      case MSXKlineMarketType.deCType:
        return MSXFuturesType.coinFuturesDelivery;
      case MSXKlineMarketType.simUType:
        return MSXFuturesType.demoUFuturesPerpetual;
      case MSXKlineMarketType.simCType:
        return MSXFuturesType.demoCoinFuturesPerpetual;
    }
  }

  /// 业务模块接口参数值：1.现货、2.杠杆、3.ETF、4.ETF指数、5.U本位合约、6.币本位合约、7.全币种合约
  int get module {
    if (this == MSXKlineMarketType.uType) {
      return 5;
    } else if (this == MSXKlineMarketType.simCType) {
      return 6;
    } else if (this == MSXKlineMarketType.forceType) {
      return 5;
    }
    return 5;
  }

  /// 保证金
  String marginTitleUnit(String symbol) {
    String unit = "USDT";
    if (this == MSXKlineMarketType.uType ||
        this == MSXKlineMarketType.forceType ||
        this == MSXKlineMarketType.deUType ||
        this == MSXKlineMarketType.simUType) {
      unit = "USDT";
    } else if (this == MSXKlineMarketType.simCType || this == MSXKlineMarketType.deCType) {
      String coinStr = symbol.split("_")[0];
      unit = coinStr.toUpperCase();
    }
    return unit;
  }

  /// 持仓均价 标记价格 强平价格 开仓均价 的单位
  String regularPriceUnit() {
    String unit = "USDT";
    if (this == MSXKlineMarketType.uType ||
        this == MSXKlineMarketType.forceType ||
        this == MSXKlineMarketType.deUType) {
      unit = "USDT";
    } else if (this == MSXKlineMarketType.cType || this == MSXKlineMarketType.deCType) {
      unit = "USD";
    } else if (this == MSXKlineMarketType.simUType) {
      unit = "USDT";
    } else if (this == MSXKlineMarketType.simCType) {
      unit = "USD";
    }
    return unit;
  }
}

/// MSXKlineMarketType 扩展工具方法
extension MSXKlineMarketTypeExtension on MSXKlineMarketType {
  /// 根据合约类型字符串转换为 MSXKlineMarketType
  ///
  /// 支持的合约类型：
  /// - "futures-u": U本位永续合约
  /// - "futures-c": 币本位永续合约
  /// - "futures-u-delivery": U本位交割合约
  /// - "futures-c-delivery": 币本位交割合约
  /// - "futures-u-demo": U本位模拟合约
  /// - "futures-d-demo": 币本位模拟合约
  static MSXKlineMarketType? fromFuturesType(String? type) {
    if (type == null) return null;

    switch (type.toLowerCase()) {
      case "futures-u":
        return MSXKlineMarketType.uType;
      case "futures-c":
        return MSXKlineMarketType.cType;
      case "futures-u-delivery":
        return MSXKlineMarketType.deUType;
      case "futures-c-delivery":
        return MSXKlineMarketType.deCType;
      case "futures-u-demo":
        return MSXKlineMarketType.simUType;
      case "futures-d-demo":
        return MSXKlineMarketType.simCType;
      default:
        return null;
    }
  }

  /// 将 MSXKlineMarketType 转换为合约类型字符串
  String toFuturesTypeString() {
    switch (this) {
      case MSXKlineMarketType.uType:
        return "futures-u";
      case MSXKlineMarketType.cType:
        return "futures-c";
      case MSXKlineMarketType.deUType:
        return "futures-u-delivery";
      case MSXKlineMarketType.deCType:
        return "futures-c-delivery";
      case MSXKlineMarketType.simUType:
        return "futures-u-demo";
      case MSXKlineMarketType.simCType:
        return "futures-d-demo";
      default:
        return "";
    }
  }

  /// 检查是否为合约类型
  bool get isFutures {
    switch (this) {
      case MSXKlineMarketType.uType:
      case MSXKlineMarketType.cType:
      case MSXKlineMarketType.deUType:
      case MSXKlineMarketType.deCType:
      case MSXKlineMarketType.simUType:
      case MSXKlineMarketType.simCType:
      case MSXKlineMarketType.forceType:
        return true;
      default:
        return false;
    }
  }
}

/// 兼容仍以市场字符串传参的行情/收藏调用方，禁止把市场身份直接拼入 URL。
String msxFuturesApiPathForMarketKey(String marketKey, String business) =>
    marketKey == 'rwa-futures'
        ? '/ex/future-u/$business/rwa'
        : '/ex/$marketKey/$business';
