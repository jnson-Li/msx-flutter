
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_ticker_model.dart';

/// ---------- MSXFuturesTickertModel ----------
extension MSXFuturesTickerExt on MSXTickerModel {
  MSXFuturesTickertModel toFuturesTickertModel() {
    return MSXFuturesTickertModel(
      s: symbol ?? "",
      r: changeRate ?? "",
      o: open ?? "",
      l: low ?? "",
      h: high ?? "",
      c: close ?? "",
      a: quantity ?? "",
      v: volume ?? "",
      Tz8Low24: 0.0,
      FundingLongR: 0.0,
      At: 0.0,
      Prz24: 0.0,
      Tz8Turnover24: 0.0,
      High24: 0.0,
      FundingPredictedR: 0.0,
      SzAsk1: 0.0,
      SzBid1: 0.0,
      Sym: '',
      Low24: 0.0,
      SzAsk: 0.0,
      Turnover24: 0.0,
      Volume24: 0.0,
      Tz8Prz24: 0.0,
      SettPrz: 0.0,
      PrzAsk1: 0.0,
      OpenInterest: 0.0,
      PrzBid1: 0.0,
      LastPrz: 0.0,
      SEQ: 0.0,
      SzBid: 0.0,
      Tz8High24: 0.0,
      Volume: 0.0,
      my_mark_price: false,
      contractType: '',
      t: 0.0,
      isCollection: false,
      p: 0.0,
      P: 0.0,
      priceChangePercent: '',
    );
  }
}