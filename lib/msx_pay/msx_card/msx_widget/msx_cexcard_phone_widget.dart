import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_2fa/msx_enum/msx_security_authentication_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/generated/jc_assets.dart';

///号码模块
Widget JuCardPhoneWidget(
  BuildContext context,
  String? phoneCodeWidget,
  String? countryCode,
  TextEditingController? phoneController,
  TextEditingController? phoneCodeController,
  ValueChanged<MSXCountry>? onCountryListener,
  ValueChanged<String>? onInputListener,
  ValueChanged<String>? onVerificationCodeCodeListener,
  ValueGetter? sendPhpneCodeListener,
  bool? enable,
) {
  String? _countryCode = countryCode;
  ValueChanged<MSXCountry>? _mCountryListener = onCountryListener;
  ValueChanged<String>? _mPhoneChangedListener = onInputListener;
  ValueChanged<String>? _mVerificationCodeCodeListener =
      onVerificationCodeCodeListener;
  ValueGetter? _mSendPhpneCodeListener = sendPhpneCodeListener;
  bool? _mEnable = enable;
  return Column(
    children: [
      Container(
        padding: EdgeInsets.only(left: 8, right: 8),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            color: context.cvColors().bgInput),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            InkWell(
              onTap: () {
                if (_mEnable ?? true) {
                  pushToCountryCodePage(context,
                          behavior: MSXUserBehavior.all, isOnlyLocation: true)
                      .then((value) {
                    if (value == null) return;
                    if (_mCountryListener != null) {
                      _mCountryListener(value);
                    }
                  });
                }
              },
              child: Text(_countryCode.isNotNullOrEmpty ? '+${_countryCode}' : '--',
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.w500,
                      color: (_mEnable ?? true
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird))),
            ),
            SizedBox(
              width: 4,
            ),
            context.walletDropDownImage(),
            SizedBox(
              width: 8,
            ),
            Expanded(
              child: TextField(
                  enabled: _mEnable,
                  controller: phoneController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (text) {
                    if (_mPhoneChangedListener != null) {
                      _mPhoneChangedListener(text);
                    }
                  },
                  style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.w500,
                      color: (_mEnable ?? true
                          ? context.cvColors().textFirst
                          : context.cvColors().textThird)),
                  decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: context.l10n().please_input_phone_num,
                      hintStyle: context.cvColors().textThird.s14W500)),
            )
          ],
        ),
      ),
      SizedBox(
        height: 16,
      ),
      Container(
        padding: EdgeInsets.only(left: 8, right: 8),
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            color: context.cvColors().bgInput),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                  enabled: _mEnable,
                  controller: phoneCodeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  onChanged: (text) {
                    if (_mVerificationCodeCodeListener != null)
                      _mVerificationCodeCodeListener(text);
                  },
                  style: context.cvColors().textFirst.s14W500,
                  decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: context.l10n().please_input_verification_code,
                      hintStyle: context.cvColors().textThird.s14W500)),
            ),
            InkWell(
              onTap: () {
                if (_mEnable ?? true) {
                  final receiveAddress = phoneController?.text;
                  if (receiveAddress.isNullOrEmpty) {
                    XCMToast.warning(context.l10n().toast_input_phone);
                    return null;
                  } else {
                    if (_mSendPhpneCodeListener != null) {
                      _mSendPhpneCodeListener();
                    }
                  }
                }
              },
              child: Text(
                phoneCodeWidget ?? context.l10n().send_code,
                style:
                context.cvColors().main.s14W500,
              ),
            )
          ],
        ),
      )
    ],
  ).intoPadding(padding: EdgeInsets.only(bottom: 8));
}
