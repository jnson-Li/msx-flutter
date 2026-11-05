import 'package:flutter/material.dart';

class MSXApplyCardExt {
  MSXApplyCardExt();

  ///城市选择器
  TextEditingController _cityCler = TextEditingController();

  ///街道地址
  TextEditingController _streetAddressCler = TextEditingController();

  ///详细地址选择器
  TextEditingController _addressCler = TextEditingController();

  ///中文名选择器
  TextEditingController _lastNickCler = TextEditingController();

  ///中文姓选择器
  TextEditingController _firstNickCler = TextEditingController();

  ///英文名称选择器
  TextEditingController _enNameClerFirst = TextEditingController();
  TextEditingController _enNameClerLast = TextEditingController();

  ///手机号码选择器
  TextEditingController _phoneCler = TextEditingController();

  ///手机验证码选择器
  TextEditingController _phoneCodeCler = TextEditingController();

  ///证件号选择器
  TextEditingController _IdNumberCler = TextEditingController();

  TextEditingController get streetAddressCler => _streetAddressCler;

  TextEditingController get addressCler => _addressCler;
  TextEditingController get lastNickCler => _lastNickCler;
  TextEditingController get firstNickCler => _firstNickCler;

  TextEditingController get enNameClerFirst => _enNameClerFirst;
  TextEditingController get enNameClerLast => _enNameClerLast;

  TextEditingController get phoneCler => _phoneCler;
  TextEditingController get phoneCodeCler => _phoneCodeCler;

  TextEditingController get IdNumberCler => _IdNumberCler;

  TextEditingController get cityCler => _cityCler;
}
