import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

class MSXFuturesTickertModel {
  factory MSXFuturesTickertModel.fromTicker(MSXFuturesTicker m) {
    return MSXFuturesTickertModel.fromMap(
      m.toMap(),
    );
  }
  
    double Tz8Low24 = 0.0;
    double FundingLongR = 0.0;
    double At = 0;
    
    double Prz24 = 0;
    double Tz8Turnover24 = 0.0;
    double High24 = 0;
    double FundingPredictedR = 0.0;
    double SzAsk1 = 0;
    double SzBid1 = 0;
    String Sym = "";
    double Low24 = 0;
    double SzAsk = 0;
    double Turnover24 = 0.0;
    double Volume24 = 0;
    double Tz8Prz24 = 0.0;
    double SettPrz = 0.0;
    double PrzAsk1 = 0;
    double OpenInterest = 0;
    double PrzBid1 = 0;
    double LastPrz = 0;
    double SEQ = 0;
    double SzBid = 0;
    double Tz8High24 = 0;
    double Volume = 0;
    bool my_mark_price = false;
    String contractType  = "";
    
    //MARK:-----新合约U本位相关
    /// 24小时成交量
    String a = "";
    
    /// 最新价
    String c = "";

    /// 24小时最高价
    String h = "";
    
    /// 24小时最低价
    String l = "";
    
    /// 24小时前第一笔成交
    String o = "";
    
    /// 24小时涨跌幅
    String r = "";
    
    /// 交易对
    String s = "";

    /// 时间
    double t = 0;
    
    /// 24小时成交额
    String v = "";
    
    /// 交易对是否被收藏
    bool isCollection = false;
    
    // 币安源 24 小时价格变化
    double p = 0;
    // websocket 24小时价格变化比
    double P = 0;
    // http 24小时价格变动百分比
    String priceChangePercent = "";

  MSXFuturesTickertModel({
    required this.Tz8Low24,
    required this.FundingLongR,
    required this.At,
    required this.Prz24,
    required this.Tz8Turnover24,
    required this.High24,
    required this.FundingPredictedR,
    required this.SzAsk1,
    required this.SzBid1,
    required this.Sym,
    required this.Low24,
    required this.SzAsk,
    required this.Turnover24,
    required this.Volume24,
    required this.Tz8Prz24,
    required this.SettPrz,
    required this.PrzAsk1,
    required this.OpenInterest,
    required this.PrzBid1,
    required this.LastPrz,
    required this.SEQ,
    required this.SzBid,
    required this.Tz8High24,
    required this.Volume,
    required this.my_mark_price,
    required this.contractType,
    required this.a,
    required this.c,
    required this.h,
    required this.l,
    required this.o,
    required this.r,
    required this.s,
    required this.t,
    required this.v,
    required this.isCollection,
    required this.p,
    required this.P,
    required this.priceChangePercent,
  });

  factory MSXFuturesTickertModel.fromMap(Map<String, dynamic> map) {
    return MSXFuturesTickertModel(
      Tz8Low24: map['Tz8Low24']?.toDouble() ?? 0.0,
      FundingLongR: map['FundingLongR']?.toDouble() ?? 0.0,
      At: map['At']?.toDouble() ?? 0.0,
      Prz24: map['Prz24']?.toDouble() ?? 0.0,
      Tz8Turnover24: map['Tz8Turnover24']?.toDouble() ?? 0.0,
      High24: map['High24']?.toDouble() ?? 0.0,
      FundingPredictedR: map['FundingPredictedR']?.toDouble() ?? 0.0,
      SzAsk1: map['SzAsk1']?.toDouble() ?? 0.0,
      SzBid1: map['SzBid1']?.toDouble() ?? 0.0,
      Sym: map['Sym'] ?? '',
      Low24: map['Low24']?.toDouble() ?? 0.0,
      SzAsk: map['SzAsk']?.toDouble() ?? 0.0,
      Turnover24: map['Turnover24']?.toDouble() ?? 0.0,
      Volume24: map['Volume24']?.toDouble() ?? 0.0,
      Tz8Prz24: map['Tz8Prz24']?.toDouble() ?? 0.0,
      SettPrz: map['SettPrz']?.toDouble() ?? 0.0,
      PrzAsk1: map['PrzAsk1']?.toDouble() ?? 0.0,
      OpenInterest: map['OpenInterest']?.toDouble() ?? 0.0,
      PrzBid1: map['PrzBid1']?.toDouble() ?? 0.0,
      LastPrz: map['LastPrz']?.toDouble() ?? 0.0,
      SEQ: map['SEQ']?.toDouble() ?? 0.0,
      SzBid: map['SzBid']?.toDouble() ?? 0.0,
      Tz8High24: map['Tz8High24']?.toDouble() ?? 0.0,
      Volume: map['Volume']?.toDouble() ?? 0.0,
      my_mark_price: map['my_mark_price'] ?? false,
      contractType: map['contractType'] ?? '',
      a: map['a'] ?? '',
      c: map['c'] ?? '',
      h: map['h'] ?? '',
      l: map['l'] ?? '',
      o: map['o'] ?? '',
      r: map['r'] ?? '',
      s: map['s'] ?? '',
      t: map['t']?.toDouble() ?? 0.0,
      v: map['v'] ?? '',
      isCollection: map['isCollection'] ?? false,
      p: map['p']?.toDouble() ?? 0.0,
      P: map['P']?.toDouble() ?? 0.0,
      priceChangePercent: map['priceChangePercent'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'Tz8Low24': Tz8Low24,
      'FundingLongR': FundingLongR,
      'At': At,
      'Prz24': Prz24,
      'Tz8Turnover24': Tz8Turnover24,
      'High24': High24,
      'FundingPredictedR': FundingPredictedR,
      'SzAsk1': SzAsk1,
      'SzBid1': SzBid1,
      'Sym': Sym,
      'Low24': Low24,
      'SzAsk': SzAsk,
      'Turnover24': Turnover24,
      'Volume24': Volume24,
      'Tz8Prz24': Tz8Prz24,
      'SettPrz': SettPrz,
      'PrzAsk1': PrzAsk1,
      'OpenInterest': OpenInterest,
      'PrzBid1': PrzBid1,
      'LastPrz': LastPrz,
      'SEQ': SEQ,
      'SzBid': SzBid,
      'Tz8High24': Tz8High24,
      'Volume': Volume,
      'my_mark_price': my_mark_price,
      'a': a,
      'c': c,
      'h': h,
      'l': l,
      'o': o,
      'r': r,
      's': s,
      't': t,
      'v': v,
      'isCollection': isCollection,
      'p': p,
      'P': P,
      'priceChangePercent': priceChangePercent,
    };
  }
}
