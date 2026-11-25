
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_margin_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_model/msx_spot_trade_model.dart';
import 'package:msx/msx_apis/web_socket/spot_web_socket_manager.dart';

abstract class MSXMarginTradeChangedListener {
  ///风险率
  void didReceiveRiskRateChanged(MSXMarginBalance balance);
}

abstract class MSXMarginRepository {
  MSXMarginRepository({this.delegate, this.symbol});

  MSXMarginTradeChangedListener? delegate;
  String? symbol;

  String? _userKey;

  /// 开始订阅
  void startFollow() {
    _getUserKey().then((value) {
      _userKey = value;
      _userKey?.let((self) => _addFollow(self, symbol ?? ''));
    }).onError((error, stackTrace) => null);
  }

  ///停止订阅
  void stopFollow() {
    if (_userKey == null) {
      return;
    }
    if (symbol == null) {
      return;
    }
    _removeFollow(_userKey!, symbol!);
  }

  Future<dynamic> _getUserKey();

  void _addFollow(String userKey, String marketName);

  void _removeFollow(String userKey, String marketName);

  /// 计算风险率
  /// [(买方币总资产-买方币未还利息)/最新成交价+(卖方币总资产-卖方币未还利息)]/(买方币借入资产/最新成交价+卖方币借入资产)*100%
  String computeLeverageRiskRatio(String? price, MSXMarginCoinAmountBean? bean) {
    if (price == null || price.isEmpty || price == "--") {
      return "--";
    }
    if (bean == null) {
      return "--";
    }
    //(买方币总资产-买方币未还利息) buy 是usdt
    var quoteTotalAmount = bean.quote?.totalAmount == null? 0.decimal:bean.quote?.totalAmount?.decimal;
    var quoteInterestAmount = bean.quote?.interestAmount == null? 0.decimal:bean.quote?.interestAmount?.decimal;
    var a =  quoteTotalAmount! - quoteInterestAmount!;
    var b = a | (price.decimal);
    var baseTotalAmount = bean.base?.totalAmount == null? 0.decimal:bean.base?.totalAmount?.decimal;
    var baseInterestAmount = bean.base?.interestAmount == null? 0.decimal:bean.base?.interestAmount?.decimal;
    var c = baseTotalAmount! - baseInterestAmount!;
    var d = b + c;
    var quoteLoanAmount = bean.quote?.loanAmount == null ? 0.decimal:bean.quote?.loanAmount?.decimal;
    var e = quoteLoanAmount! | (price.decimal);
    var dd = bean.base?.loanAmount == null ? 0.decimal:bean.base?.loanAmount?.decimal;
    var f = e + dd!;
    if (f == 0.decimal) {
      return "--";
    }
    var g = d | f;
    if(g < 0.decimal){
      return "--";
    }
    var data = (g * 100.decimal).floor(scale:2);
    var formatValue = data.toString();
    var realScale = data.scale;
    if (2 > realScale) {
      for (var i = 0; i < (2 - realScale); i++) {
        formatValue += '0';
      }
    }
    return formatValue;
  }

  /// 计算爆仓价
  /// （买方币种借贷金额 * 爆仓风险率 + 买方币种未还利息 – 买方币种总资产）/（卖方币种总资产 – 卖方币种未还利息 – 卖方币种借贷金额 * 爆仓风险率）
  /// 若（卖方币种总资产 – 卖方币种未还利息 – 卖方币种借贷金额 * 爆仓风险率）>0,爆仓价进一
  /// 若（卖方币种总资产 – 卖方币种未还利息 – 卖方币种借贷金额 * 爆仓风险率）<0,爆仓价舍掉
  /// 若（卖方币种总资产 – 卖方币种未还利息 – 卖方币种借贷金额 * 爆仓风险率）=0,
  /// 且（买方币种借贷金额 * 爆仓风险率 + 买方币种未还利息 – 买方币种总资产）>=0
  /// 立即爆仓
  /// 若（卖方币种总资产 – 卖方币种未还利息 – 卖方币种借贷金额 * 爆仓风险率）=0,
  /// 且（买方币种借贷金额 * 爆仓风险率 + 买方币种未还利息 – 买方币种总资产）<0
  /// 永不爆仓
  String computeLeverageStopOutPrice(
      String riskRate, MSXMarginCoinAmountBean bean,int? quoteCurrencyPrecision) {
    if( bean.quote?.loanAmount?.decimal == 0.decimal &&
        bean.base?.loanAmount?.decimal == 0.decimal){
      return "--";
    }
    //（买方币种借贷金额 * 爆仓风险率 + 买方币种未还利息 – 买方币种总资产）/（卖方币种总资产 – 卖方币种未还利息 – 卖方币种借贷金额 * 爆仓风险率）
    var quoteLoanAmount = bean.quote?.loanAmount == null ? 0.decimal: bean.quote?.loanAmount?.decimal;
    var quoteInterestAmount = bean.quote?.interestAmount == null ? 0.decimal:bean.quote?.interestAmount?.decimal;
    var quoteTotalAmount = bean.quote?.totalAmount == null ? 0.decimal:bean.quote?.totalAmount?.decimal;
    var a =  quoteLoanAmount! * riskRate.decimal;
    var b = a + quoteInterestAmount! - quoteTotalAmount!;
    var baseLoanAmount = bean.base?.loanAmount == null ? 0.decimal: bean.base?.loanAmount?.decimal;
    var baseTotalAmount = bean.base?.totalAmount == null ? 0.decimal: bean.base?.totalAmount?.decimal;
    var baseInterestAmount = bean.base?.interestAmount == null ? 0.decimal: bean.base?.interestAmount?.decimal;
    var c = baseLoanAmount! * riskRate.decimal;
    var d = baseTotalAmount! - baseInterestAmount! - c;
    if (d == 0.decimal) {
      return "--";
    }
    var e = b | d;
    if(e < 0.decimal){
      return "--";
    }
    var precision = quoteCurrencyPrecision ?? 2;
    var data = 0.decimal;
    if(d > 0.decimal){
      data = e.ceil(scale: precision);
    } else {
      data = e.floor(scale: precision);
    }
    var formatValue = data.toString();
    var realScale = data.scale;
    if (precision > realScale) {
      for (var i = 0; i < (precision - realScale); i++) {
        formatValue += '0';
      }
    }
    return formatValue;
  }

  MSXOverviewLeverAccountModel? changeMarginBean(MSXLeverMarketConfig? configBean,MSXMarginCoinAmountBean? bean){
    if(bean == null){
      return null;
    }
    var maxLeverage = configBean?.maxLeverage ==null ? 0.decimal :configBean?.maxLeverage?.decimal;
    var leverage = maxLeverage! - 1.decimal;
    var baseTradeAmount = bean.base?.availableAmount;
    //可借款数量=  min[capitalAmount * (市场杠杆最大倍数 - 1 ) , 市场配置最大可借数量] -  loanAmount
    var baseCapital = bean.base?.capitalAmount == null?0.decimal:bean.base?.capitalAmount?.decimal;
    var baseCapitalAmount = baseCapital! * leverage;
    var baseMinAmount = MSXDecimalEx.min(baseCapitalAmount, configBean?.maxLoanAmountSell?.decimal ?? 0.decimal);
    var baseLoan = bean.base?.loanAmount == null ?0.decimal:bean.base?.loanAmount?.decimal;
    var baseCanLoanAmount = baseMinAmount - baseLoan!;
    var quoteTradeAmount = bean.quote?.availableAmount;
    //可借款数量=  min[capitalAmount * (市场杠杆最大倍数 - 1 ) , 市场配置最大可借数量] -  loanAmount
    var quoteCapital = bean.quote?.capitalAmount == null? 0.decimal:bean.quote?.capitalAmount?.decimal;
    var quoteCapitalAmount = quoteCapital! * leverage;
    var quoteMinAmount = MSXDecimalEx.min(quoteCapitalAmount, configBean?.maxLoanAmountBuy?.decimal ?? 0.decimal);
    var quoteLoan = bean.quote?.loanAmount == null ?0.decimal:bean.quote?.loanAmount?.decimal;
    var quoteCanLoanAmount = quoteMinAmount - quoteLoan!;

    var leverBean = MSXOverviewLeverAccountModel(
      marketName: bean.symbol,
      liquidationPrice: "",
      sellCoin: MSXCoinVO(
          coinName: bean.base?.currency,
          tradeAmount: baseTradeAmount.toString(),
          tradeFreezeAmount: bean.base?.frozenAmount,
          hasLoanAmount: bean.base?.loanAmount,
          canLoanAmount: baseCanLoanAmount.toString()),
      buyCoin: MSXCoinVO(
          coinName: bean.quote?.currency,
          tradeAmount: quoteTradeAmount.toString(),
          tradeFreezeAmount: bean.quote?.frozenAmount,
          hasLoanAmount: bean.quote?.loanAmount,
          canLoanAmount: quoteCanLoanAmount.toString(),
      ),
    );
    return leverBean;
  }
}

class MSXMarginTradeRepository extends MSXMarginRepository with SpotMarginListener {
  MSXMarginTradeRepository({super.delegate, super.symbol});

  /// 开始订阅
  @override
  void _addFollow(String userKey, String marketName) {
    SpotMarginWsManager().addMarginChannel(userKey, marketName);
    SpotMarginWsManager().addListener(this);
  }

  @override
  void _removeFollow(String userKey, String marketName) {
    SpotMarginWsManager().removeMarginChannel(userKey, marketName);
    SpotMarginWsManager().removeListener(this);
  }

  @override
  Future<String?> _getUserKey() async {
    var result = MSXUserInfoManager().getUserInfo()?.token;
    return result;
  }

  @override
  void didReceiveLiquidationRate(
      SpotMarginWsManager manager, MSXMarginBalance balance) {
    delegate?.didReceiveRiskRateChanged(balance);
  }
}
