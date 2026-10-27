import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:lpinyin/lpinyin.dart';

enum MSXWalletsWithdrawType { outter, innnrt }

extension MSXWalletsWithdrawTypeExtension on MSXWalletsWithdrawType {
  String typeValue() {
    switch (this) {
      case MSXWalletsWithdrawType.outter:
        return "0";
      case MSXWalletsWithdrawType.innnrt:
        return "1";
    }
  }
}

enum MSXWalletsWithdrawAccountType { email, userID }

extension MSXWalletsWithdrawAccountTypeExtension on MSXWalletsWithdrawAccountType {
  String name(BuildContext context) {
    switch (this) {
      // case MSXWalletsWithdrawAccountType.phone:
      //   return context.l10n().wallet_withdraw_phone_number;
      case MSXWalletsWithdrawAccountType.email:
        return context.l10n().wallet_withdraw_email;
      case MSXWalletsWithdrawAccountType.userID:
        return context.l10n().wallet_withdraw_user_id;
    }
  }

  static MSXWalletsWithdrawAccountType getType(int type) {
    switch (type) {
      case 1:
        return MSXWalletsWithdrawAccountType.email;
      // case 2:
      //   return MSXWalletsWithdrawAccountType.phone;
      case 3:
        return MSXWalletsWithdrawAccountType.userID;
      default:
        return MSXWalletsWithdrawAccountType.email;
    }
  }

  //////1邮箱 2手机号 3用户ID
  String httpValue() {
    switch (this) {
      // case MSXWalletsWithdrawAccountType.phone:
      //   return "2";
      case MSXWalletsWithdrawAccountType.email:
        return "1";
      case MSXWalletsWithdrawAccountType.userID:
        return "3";
    }
  }

  RegExp regExp() {
    switch (this) {
      // case MSXWalletsWithdrawAccountType.phone:
      //   return RegExp(r'^[0-9]{4,20}$');
      case MSXWalletsWithdrawAccountType.email:
        return RegExp(r'^[\w-]+(\.[\w-]+)*@([\w-]+\.)+[a-zA-Z]{2,7}$');
      case MSXWalletsWithdrawAccountType.userID:
        return RegExp(r'^[0-9]*$');
    }
  }

  String regularWarning(BuildContext context) {
    switch (this) {
      // case MSXWalletsWithdrawAccountType.phone:
      //   return context.l10n().tfa_input_right_phone;
      case MSXWalletsWithdrawAccountType.email:
        return context.l10n().tfa_input_right_email;
      case MSXWalletsWithdrawAccountType.userID:
        return "";
    }
  }

  String placeHold(BuildContext context) {
    switch (this) {
      // case MSXWalletsWithdrawAccountType.phone:
      //   return context.l10n().wallet_withdraw_account_remind_phone;
      case MSXWalletsWithdrawAccountType.email:
        return context.l10n().wallet_withdraw_account_remind_mail;
      case MSXWalletsWithdrawAccountType.userID:
        return context.l10n().wallet_withdraw_account_remind_user_id;
    }
  }
}

class MSXWalletsWithdrawFee {
  String? chain;
  String? currency;
  String? fee;
  String? feeRate;
  num? precision;
  String? feeConvert;
  String? feeConvertUnit;
  String? feeCurrency;
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MSXWalletsWithdrawFee &&
          runtimeType == other.runtimeType &&
          (fee == other.fee &&
              feeRate == other.feeRate &&
              feeCurrency == other.feeCurrency);
  MSXWalletsWithdrawFee(
      {this.chain,
      this.currency,
      this.fee,
      this.feeRate,
      this.precision,
      this.feeCurrency});

  MSXWalletsWithdrawFee.fromJson(Map<String, dynamic> json) {
    chain = json['chain'];
    currency = json['currency'];
    fee = json['fee'];
    feeRate = json['feeRate'];
    precision = json['precision'];
    feeCurrency = json['feeCurrency'];
  }

  @override
  int get hashCode => feeCurrency?.hashCode ?? 0;
}

class MSXWalletsMatchAddressModel {
  String? address;
  num? chainId;
  bool? isMatch;
  num? weight;

  MSXWalletsMatchAddressModel(
      {this.address, this.chainId, this.isMatch, this.weight});

  MSXWalletsMatchAddressModel.fromJson(Map<String, dynamic> json) {
    address = json['address'];
    chainId = json['chainId'];
    isMatch = json['isMatch'];
    weight = json['weight'];
  }
}

class MSXWalletsAddressList {
  List<MSXWalletsAddressListItem>? items;
  int? totalCount;
  int? pageCount;

  MSXWalletsAddressList({this.items, this.totalCount, this.pageCount});

  MSXWalletsAddressList.fromJson(Map<String, dynamic> json) {
    if (json['items'] != null) {
      items = <MSXWalletsAddressListItem>[];
      json['items'].forEach((v) {
        items!.add(MSXWalletsAddressListItem.fromJson(v));
      });
    }
    totalCount = json['totalCount'];
    pageCount = json['pageCount'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (items != null) {
      data['items'] = items!.map((v) => v.toJson()).toList();
    }
    data['totalCount'] = totalCount;
    data['pageCount'] = pageCount;
    return data;
  }
}

class MSXWalletsAddressListItem {
  String? id;
  String? name;
  String? address;
  String? memo;
  int? currencyId;
  int? chainId;
  String? currency;
  String? fullName;
  String? chain;
  String? createdTime;
  int? createdTimes;
  int? withdrawType;
  int? isWhiteList;
  int? accountType;
  String? countryCode;
  int? need2fa;
  int? withdrawStatus;
  bool? isDisplay;
  String? protocol;

  MSXWalletsAddressListItem(
      {this.id,
      this.name,
      this.address,
      this.memo,
      this.currencyId,
      this.chainId,
      this.currency,
      this.fullName,
      this.chain,
      this.createdTime,
      this.createdTimes,
      this.withdrawType,
      this.isWhiteList,
      this.accountType,
      this.countryCode,
      this.need2fa,
      this.withdrawStatus,
      this.isDisplay,
      this.protocol});

  MSXWalletsAddressListItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    name = json['name'];
    address = json['address'];
    memo = json['memo'];
    currencyId = json['currencyId'];
    chainId = json['chainId'];
    currency = json['currency'];
    fullName = json['fullName'];
    chain = json['chain'];
    createdTime = json['createdTime'];
    createdTimes = json['createdTimes'];
    withdrawType = json['withdrawType'];
    isWhiteList = json['isWhiteList'];
    accountType = json['accountType'];
    countryCode = json['countryCode'];
    need2fa = json['need2fa'];
    withdrawStatus = json['withdrawStatus'];
    isDisplay = json['isDisplay'];
    protocol = json['protocol'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['name'] = name;
    data['address'] = address;
    data['memo'] = memo;
    data['currencyId'] = currencyId;
    data['chainId'] = chainId;
    data['currency'] = currency;
    data['fullName'] = fullName;
    data['chain'] = chain;
    data['createdTime'] = createdTime;
    data['createdTimes'] = createdTimes;
    data['withdrawType'] = withdrawType;
    data['isWhiteList'] = isWhiteList;
    data['accountType'] = accountType;
    data['countryCode'] = countryCode;
    data['need2fa'] = need2fa;
    data['withdrawStatus'] = withdrawStatus;
    data['isDisplay'] = isDisplay;
    data['protocol'] = protocol;
    return data;
  }
}

class MSXWalletsWithdrawLimitModel {
  String? remainAmount;
  String? totalAmount;

  MSXWalletsWithdrawLimitModel({this.remainAmount, this.totalAmount});
  MSXWalletsWithdrawLimitModel.fromJson(Map<String, dynamic> json) {
    remainAmount = json['remainAmount'];
    totalAmount = json['totalAmount'];
  }
}

class MSXCountry {
  num? ipCountryId;
  String? ipCountryCode;
  num? defaultCountryId;
  List<MSXCountryItem>? countryList;

  MSXCountry(
      {this.ipCountryId,
      this.ipCountryCode,
      this.defaultCountryId,
      this.countryList});

  MSXCountry.fromJson(Map<String, dynamic> json) {
    ipCountryId = json['ipCountryId'];
    ipCountryCode = json['ipCountryCode'];
    defaultCountryId = json['defaultCountryId'];
    if (json['countryList'] != null) {
      countryList = <MSXCountryItem>[];
      json['countryList'].forEach((v) {
        countryList!.add(MSXCountryItem.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['ipCountryId'] = ipCountryId;
    data['ipCountryCode'] = ipCountryCode;
    data['defaultCountryId'] = defaultCountryId;
    if (countryList != null) {
      data['countryList'] = countryList!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class MSXCountryItem {
  num? id;
  num? jcId;
  String? name;
  String? des;
  String? code;
  String? shortName;
  String? nationalFlagIcon;
  String? nameEn;
  num? providerCode;
  num? providerIdType;
  int? isKyc;
  String pinYinName = '';
  String firstChar = '';

  MSXCountryItem(
      {this.id,
      this.jcId,
      this.name,
      this.des,
      this.code,
      this.shortName,
      this.nationalFlagIcon,
      this.nameEn,
      this.providerCode,
      this.providerIdType,
      this.isKyc});

  MSXCountryItem.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    jcId = json['jcId'];
    name = json['name'];
    des = json['des'];
    code = json['code'];
    shortName = json['shortName'];
    nationalFlagIcon = json['nationalFlagIcon'];
    nameEn = json['nameEn'];
    providerCode = json['providerCode'];
    providerIdType = json['providerIdType'];
    isKyc = json['isKyc'];
    pinYinName = PinyinHelper.getShortPinyin(name ?? '');
    firstChar = pinYinName.characters.first;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['jcId'] = jcId;
    data['name'] = name;
    data['des'] = des;
    data['code'] = code;
    data['shortName'] = shortName;
    data['nationalFlagIcon'] = nationalFlagIcon;
    data['nameEn'] = nameEn;
    data['providerCode'] = providerCode;
    data['providerIdType'] = providerIdType;
    data['isKyc'] = isKyc;
    return data;
  }
}

class MSXRiskFreezeTotal {
  num? toUsdtTotalAmount;
  String? toUsdtTotalAmountView;
  List<MSXRiskFreezeTotalDetail>? details;

  MSXRiskFreezeTotal(
      {this.toUsdtTotalAmount, this.toUsdtTotalAmountView, this.details});

  MSXRiskFreezeTotal.fromJson(Map<String, dynamic> json) {
    toUsdtTotalAmount = json['toUsdtTotalAmount'];
    toUsdtTotalAmountView = json['toUsdtTotalAmountView'];
    if (json['details'] != null) {
      details = <MSXRiskFreezeTotalDetail>[];
      json['details'].forEach((v) {
        details!.add(MSXRiskFreezeTotalDetail.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['toUsdtTotalAmount'] = toUsdtTotalAmount;
    data['toUsdtTotalAmountView'] = toUsdtTotalAmountView;
    if (details != null) {
      data['details'] = details!.map((v) => v.toJson()).toList();
    }
    return data;
  }
}

class MSXRiskFreezeTotalDetail {
  num? type;
  num? toUsdtTotalAmount;
  String? toUsdtTotalAmountView;
  num? unLockTime;
  List<MSXCurrencyDetailDTOList> dList = [];

  MSXRiskFreezeTotalDetail(
      {this.type, this.toUsdtTotalAmount, this.toUsdtTotalAmountView});

  MSXRiskFreezeTotalDetail.fromJson(Map<String, dynamic> json) {
    type = json['type'];
    toUsdtTotalAmount = json['toUsdtTotalAmount'];
    toUsdtTotalAmountView = json['toUsdtTotalAmountView'];
    unLockTime = json['unLockTime'];
    if (json['currencyDetailDTOList'] != null) {
      json['currencyDetailDTOList'].forEach((v) {
        dList.add(MSXCurrencyDetailDTOList.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['type'] = type;
    data['toUsdtTotalAmount'] = toUsdtTotalAmount;
    data['toUsdtTotalAmountView'] = toUsdtTotalAmountView;
    data['unLockTime'] = unLockTime;
    return data;
  }
}

class MSXCurrencyDetailDTOList {
  String? currency;
  num? amount;
  MSXCurrencyDetailDTOList({this.currency, this.amount});

  MSXCurrencyDetailDTOList.fromJson(Map<String, dynamic> json) {
    currency = json['currency'];
    amount = json['amount'];
  }
}

class MSXRiskLimitModel {
  num? hour;
  num? unLockTime;
  num? safeBusinessType;

  MSXRiskLimitModel({this.hour, this.unLockTime, this.safeBusinessType});

  MSXRiskLimitModel.fromJson(Map<String, dynamic> json) {
    hour = json['hour'];
    unLockTime = json['unLockTime'];
    safeBusinessType = json['safeBusinessType'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['hour'] = hour;
    data['unLockTime'] = unLockTime;
    data['safeBusinessType'] = safeBusinessType;
    return data;
  }
}
