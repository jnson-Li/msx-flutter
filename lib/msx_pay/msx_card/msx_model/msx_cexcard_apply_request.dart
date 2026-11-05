import 'package:dartx/dartx_io.dart';

import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';

class MSXCardApplyReeqeust {
  String? cardType;
  String? firstNameCn;
  String? lastNameCn;
  String? firstName;
  String? lastName;
  String? idType;
  String? idNumber;
  String? birthDate;
  String? countryAlpha3;
  String? city;
  String? areaCode;
  String? phone;
  String? validateCode;
  String? documentFront;
  String? documentBack;
  String? countryName;
  String? liveCountryName;
  String? userId;
  String? line1;
  String? line2;
  String? liveCountryAlpha3;

  MSXCardApplyReeqeust(
      {this.cardType,
      this.firstNameCn,
      this.lastNameCn,
      this.firstName,
      this.lastName,
      this.idType,
      this.idNumber,
      this.birthDate,
      this.countryAlpha3,
      this.city,
      this.areaCode,
      this.phone,
      this.validateCode,
      this.documentFront,
      this.documentBack,
      this.countryName,
      this.userId,
      this.line1,
      this.line2,
      this.liveCountryAlpha3,
      this.liveCountryName});

  bool canRequestNotwork() {
    return cardType.isNotNullOrEmpty &&
        checkNation() &&
        idType.isNotNullOrEmpty &&
        idNumber.isNotNullOrEmpty &&
        birthDate.isNotNullOrEmpty &&
        countryAlpha3.isNotNullOrEmpty &&
        line2.isNotNullOrEmpty &&
        line1.isNotNullOrEmpty &&
        city.isNotNullOrEmpty &&
        areaCode.isNotNullOrEmpty &&
        phone.isNotNullOrEmpty &&
        checkIdType() &&
        liveCountryAlpha3.isNotNullOrEmpty &&
        validateCode.isNotNullOrEmpty &&
        line1.isNotNullOrEmpty &&
        line2.isNotNullOrEmpty;
  }

  ///国籍不为null，中国中文名称必填，其他国家英文名称必填
  bool checkNation() {
    if (countryAlpha3 == null) {
      return false;
    }
    if (countryAlpha3?.toUpperCase() == 'CHN') {
      return firstNameCn.isNotNullOrEmpty && lastNameCn.isNotNullOrEmpty;
    }
    return true;
  }

  ///校验身份 身份证正反面图片 护照正面突破
  bool checkIdType() {
    return (idType == MSX_CARD_TYPE_PASSPORT)
        ? (documentFront.isNotNullOrEmpty)
        : (documentFront.isNotNullOrEmpty && documentBack.isNotNullOrEmpty);
  }

  MSXCardApplyReeqeust.fromJson(dynamic json) {
    cardType = json['cardType'];
    firstNameCn = json['firstNameCn'];
    lastNameCn = json['lastNameCn'];
    firstName = json['firstName'];
    lastName = json['lastName'];
    idType = json['idType'];
    idNumber = json['idNumber'];
    birthDate = json['birthDate'];
    countryAlpha3 = json['countryAlpha3'];
    line1 = json['line1'];
    line2 = json['line2'];
    city = json['city'];
    areaCode = json['areaCode'];
    phone = json['phone'];
    documentFront = json['documentFront'];
    documentBack = json['documentBack'];
    countryName = json['countryName'];
    liveCountryAlpha3 = json['liveCountryAlpha3'];
    liveCountryName = json['liveCountryName'];
  }

  MSXCardApplyReeqeust copyWith({
    String? cardType,
    String? chineseName,
    String? firstName,
    String? lastName,
    String? idType,
    String? idNumber,
    String? birthDate,
    String? address,
    String? city,
    String? areaCode,
    String? validateCode,
    String? phone,
    String? documentFront,
    String? documentBack,
    String? countryName,
    String? countryAlpha3,
    String? liveCountryName,
  }) =>
      MSXCardApplyReeqeust(
        cardType: cardType ?? this.cardType,
        firstNameCn: firstNameCn ?? this.firstNameCn,
        lastNameCn: lastNameCn ?? this.lastNameCn,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        idType: idType ?? this.idType,
        idNumber: idNumber ?? this.idNumber,
        birthDate: birthDate ?? this.birthDate,
        countryAlpha3: countryAlpha3 ?? this.countryAlpha3,
        line1: line1 ?? this.line1,
        line2: line2 ?? this.line2,
        city: city ?? this.city,
        areaCode: areaCode ?? this.areaCode,
        validateCode: validateCode ?? this.validateCode,
        phone: phone ?? this.phone,
        documentFront: documentFront ?? this.documentFront,
        documentBack: documentBack ?? this.documentBack,
        countryName: countryName ?? this.countryName,
        liveCountryName: liveCountryName ?? this.liveCountryName,
        liveCountryAlpha3: liveCountryAlpha3 ?? this.liveCountryAlpha3,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cardType'] = cardType;
    map['firstNameCn'] = firstNameCn;
    map['lastNameCn'] = lastNameCn;
    map['firstName'] = firstName;
    map['lastName'] = lastName;
    map['idType'] = idType;
    map['idNumber'] = idNumber;
    map['birthDate'] = birthDate;
    map['countryAlpha3'] = countryAlpha3;
    map['line1'] = line1;
    map['line2'] = line2;
    map['city'] = city;
    map['areaCode'] = areaCode;
    map['phone'] = phone;
    map['documentFront'] = documentFront;
    map['documentBack'] = documentBack;
    map['countryName'] = countryName;
    map['validateCode'] = validateCode;
    map['liveCountryAlpha3'] = liveCountryAlpha3;
    map['liveCountryName'] = liveCountryName;

    return map;
  }
}

class MSXEncryptPhoneData {
  MSXEncryptPhoneData({
    this.cardId,
    this.encryptPhone,
  });

  MSXEncryptPhoneData.fromJson(dynamic json) {
    cardId = json['cardId'];
    encryptPhone = json['encryptPhone'];
  }

  String? cardId;
  String? encryptPhone;

  MSXEncryptPhoneData copyWith({
    String? cardId,
    String? encryptPhone,
  }) =>
      MSXEncryptPhoneData(
        cardId: cardId ?? this.cardId,
        encryptPhone: encryptPhone ?? this.encryptPhone,
      );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['cardId'] = cardId;
    map['encryptPhone'] = encryptPhone;
    return map;
  }
}
