import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

// ignore: must_be_immutable
class MSXPartnerBottomWidget extends StatefulWidget {
  bool isLogin;
  bool isPartner;
  final Function() toPartner;
  MSXPartnerBottomWidget(
      {super.key, required this.isLogin, required this.isPartner,required this.toPartner});

  @override
  State<StatefulWidget> createState() {
    return MSX_PartnerBottomWidget();
  }
}

class MSX_PartnerBottomWidget extends State<MSXPartnerBottomWidget>
    with WidgetsBindingObserver {
  @override
  Widget build(BuildContext context) {
    return _bottomWidget(context);
  }

  Widget _bottomWidget(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: [
          const SizedBox(
            height: 20,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 32, right: 32),
            child: Text(
              context.l10n().partner_jc_apply,
              style: TextStyle(
                  color: context.cvColors().textFirst,
                  fontSize: Platform.isAndroid ? 16 : 17,
                  fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(
            height: 4,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 32, right: 32),
            child: Text(
              context.l10n().partner_jc_apply_desc,
              style: TextStyle(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w400,
                  fontSize: Platform.isAndroid ? 12 : 13),
            ),
          ),
          const SizedBox(
            height: 16,
          ),
          InkWell(
            onTap: () {
              // if (widget.isPartner) {
              //   MSXInvitationUtils.getPartnerAdmin();
              // } else if (!widget.isLogin) {
              //   pushToLogin();
              // } else if (!widget.isPartner) {
              //   MSXInvitationUtils.getApplyH5Url();
              // }
              widget.toPartner();
            },
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(vertical: 9),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: context.cvColors().main),
              child: Center(
                child: Text(
                  _getButtonTitle(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: Platform.isAndroid ? 14 : 15,
                      color: context.cvColors().textBlack,
                      fontWeight: MSXFontWeightXT.medium),
                ),
              ),
            ),
          ).intoSizedBox(width: 144),
          const SizedBox(height: 40)
        ],
      ),
    );
  }

  String _getButtonTitle() {
    if (widget.isLogin && widget.isPartner) {
      return context.l10n().partner_jc_manage_admin;
    } else if (widget.isLogin && !widget.isPartner) {
      return context.l10n().partner_jc_apply_now;
    } else {
      return context.l10n().partner_jc_login;
    }
  }
}
