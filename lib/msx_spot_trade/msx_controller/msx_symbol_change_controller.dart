import 'package:flutter/cupertino.dart';

import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';

class MSXSymbolChangeController extends ChangeNotifier {
  MSXBizType? bizType;
  String? symbol;
  bool? isEtf;

  /// 区块链名称
  String? chain;

  /// 合约代币地址
  String? address;
  MSXFuturesSymbolModel? infoItem;
  MSXKlineMarketType? futuresMarketType;

  //切换市场的通知
  changeSymbol(MSXBizType? mBizType, String? mSymbol, bool? mIsEtf) {
    bizType = mBizType;
    symbol = mSymbol;
    isEtf = mIsEtf;
    notifyListeners();
    bizType = null;
    symbol = null;
    isEtf = null;
  }

  /// 切换链上的通知
  changeOnChainSymbol(
      MSXBizType? mBizType, String? mSymbol, String? mChain, String? mAddress) {
    bizType = mBizType;
    symbol = mSymbol;
    chain = mChain;
    address = mAddress;
    notifyListeners();
    bizType = null;
    symbol = null;
    chain = null;
    address = null;
  }

  //切换futures市场的通知
  changeFuturesSymbol(
    MSXFuturesSymbolModel? model, {
    MSXKlineMarketType? marketType,
  }) {
    infoItem = model;
    futuresMarketType = marketType;
    notifyListeners();
    infoItem = null;
    futuresMarketType = null;
  }
}
