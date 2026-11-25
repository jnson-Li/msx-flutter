/* 
// Example Usage
Map<String, dynamic> map = jsonDecode(<myJSONString>);
var myRootNode = Root.fromJson(map);
*/ 
class MSXAsset {
    String? symbol;
    int? symbolId;
    String? btcNetAmount;
    String? btcLoanAmount;
    String? usdtNetAmount;
    String? usdtLoanAmount;
    MSXBase? base;
    MSXQuote? quote;

    MSXAsset({this.symbol, this.symbolId, this.btcNetAmount, this.btcLoanAmount, this.usdtNetAmount, this.usdtLoanAmount, this.base, this.quote});

    MSXAsset.fromJson(Map<String, dynamic> json) {
        symbol = json['symbol'];
        symbolId = json['symbolId'];
        btcNetAmount = json['btcNetAmount'];
        btcLoanAmount = json['btcLoanAmount'];
        usdtNetAmount = json['usdtNetAmount'];
        usdtLoanAmount = json['usdtLoanAmount'];
        base = json['base'] != null ? MSXBase?.fromJson(json['base']) : null;
        quote = json['quote'] != null ? MSXQuote?.fromJson(json['quote']) : null;
    }

    Map<String, dynamic> toJson() {
        final Map<String, dynamic> data = <String, dynamic>{};
        data['symbol'] = symbol;
        data['symbolId'] = symbolId;
        data['btcNetAmount'] = btcNetAmount;
        data['btcLoanAmount'] = btcLoanAmount;
        data['usdtNetAmount'] = usdtNetAmount;
        data['usdtLoanAmount'] = usdtLoanAmount;
        data['base'] = base!.toJson();
        data['quote'] = quote!.toJson();
        return data;
    }
}

class MSXBase {
    String? currency;
    int? currencyId;
    String? frozenAmount;
    String? availableAmount;
    String? totalAmount;
    String? loanAmount;
    String? capitalAmount;
    String? interestAmount;
    int? updatedTime;

    MSXBase({this.currency, this.currencyId, this.frozenAmount, this.availableAmount, this.totalAmount, this.loanAmount, this.capitalAmount, this.interestAmount, this.updatedTime});

    MSXBase.fromJson(Map<String, dynamic> json) {
        currency = json['currency'];
        currencyId = json['currencyId'];
        frozenAmount = json['frozenAmount'];
        availableAmount = json['availableAmount'];
        totalAmount = json['totalAmount'];
        loanAmount = json['loanAmount'];
        capitalAmount = json['capitalAmount'];
        interestAmount = json['interestAmount'];
        updatedTime = json['updatedTime'];
    }

    Map<String, dynamic> toJson() {
        final Map<String, dynamic> data = <String, dynamic>{};
        data['currency'] = currency;
        data['currencyId'] = currencyId;
        data['frozenAmount'] = frozenAmount;
        data['availableAmount'] = availableAmount;
        data['totalAmount'] = totalAmount;
        data['loanAmount'] = loanAmount;
        data['capitalAmount'] = capitalAmount;
        data['interestAmount'] = interestAmount;
        data['updatedTime'] = updatedTime;
        return data;
    }
}

class MSXQuote {
    String? currency;
    int? currencyId;
    String? frozenAmount;
    String? availableAmount;
    String? totalAmount;
    String? loanAmount;
    String? capitalAmount;
    String? interestAmount;
    int? updatedTime;

    MSXQuote({this.currency, this.currencyId, this.frozenAmount, this.availableAmount, this.totalAmount, this.loanAmount, this.capitalAmount, this.interestAmount, this.updatedTime});

    MSXQuote.fromJson(Map<String, dynamic> json) {
        currency = json['currency'];
        currencyId = json['currencyId'];
        frozenAmount = json['frozenAmount'];
        availableAmount = json['availableAmount'];
        totalAmount = json['totalAmount'];
        loanAmount = json['loanAmount'];
        capitalAmount = json['capitalAmount'];
        interestAmount = json['interestAmount'];
        updatedTime = json['updatedTime'];
    }

    Map<String, dynamic> toJson() {
        final Map<String, dynamic> data = <String, dynamic>{};
        data['currency'] = currency;
        data['currencyId'] = currencyId;
        data['frozenAmount'] = frozenAmount;
        data['availableAmount'] = availableAmount;
        data['totalAmount'] = totalAmount;
        data['loanAmount'] = loanAmount;
        data['capitalAmount'] = capitalAmount;
        data['interestAmount'] = interestAmount;
        data['updatedTime'] = updatedTime;
        return data;
    }
}

class MSXWalletLeverViewModel {
    String? totalBtcConvertAmount;
    String? totalBtcLoanAmount;
    String? totalBtcNetAmount;
    String? totalUsdtLoanAmount;
    String? totalUsdtNetAmount;
    List<MSXAsset?>? assets;

    MSXWalletLeverViewModel({this.totalBtcConvertAmount, this.totalBtcLoanAmount, this.totalBtcNetAmount, this.totalUsdtLoanAmount, this.totalUsdtNetAmount, this.assets});

    MSXWalletLeverViewModel.fromJson(Map<String, dynamic> json) {
        totalBtcConvertAmount = json['totalBtcConvertAmount'];
        totalBtcLoanAmount = json['totalBtcLoanAmount'];
        totalBtcNetAmount = json['totalBtcNetAmount'];
        totalUsdtLoanAmount = json['totalUsdtLoanAmount'];
        totalUsdtNetAmount = json['totalUsdtNetAmount'];
        if (json['assets'] != null) {
         assets = <MSXAsset>[];
         json['assets'].forEach((v) {
         assets!.add(MSXAsset.fromJson(v));
        },
         );
      }
    }

    Map<String, dynamic> toJson() {
        final Map<String, dynamic> data = <String, dynamic>{};
        data['totalBtcConvertAmount'] = totalBtcConvertAmount;
        data['totalBtcLoanAmount'] = totalBtcLoanAmount;
        data['totalBtcNetAmount'] = totalBtcNetAmount;
        data['totalUsdtLoanAmount'] = totalUsdtLoanAmount;
        data['totalUsdtNetAmount'] = totalUsdtNetAmount;
        data['assets'] = assets?.map((v) => v?.toJson()).toList();
        return data;
    }
}

