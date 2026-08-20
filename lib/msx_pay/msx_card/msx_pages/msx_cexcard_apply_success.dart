import 'dart:io';

import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_quota/msx_widgets/msx_quota_shimmer_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_apply_request.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

class MSXCardApplySuccess extends StatefulWidget {
  final String? applicationId;

  const MSXCardApplySuccess({super.key, required this.applicationId});

  @override
  State<StatefulWidget> createState() {
    return MSX_JuCardApplySuccessState();
  }
}

class MSX_JuCardApplySuccessState extends State<MSXCardApplySuccess> {
  bool _isWaitting = true;
  MSXCardApplyReeqeust? _mJuCardApplyReeqeust;
  String? nation;
  String? liveCountryName;
  @override
  void initState() {
    super.initState();
    requestJuCardDetail(widget.applicationId ?? '');
  }

  ///请求jucard详情
  void requestJuCardDetail(String applicationId) {
    MSXCardRepository().requestJucardTable(applicationId).then((value) {
      setState(() {
        _mJuCardApplyReeqeust = value;
        _setCountryName(_mJuCardApplyReeqeust?.countryAlpha3 ?? '',
            _mJuCardApplyReeqeust?.liveCountryAlpha3 ?? '');
        _isWaitting = false;
      });
    }).onError((error, stackTree) {
      setState(() {
        _isWaitting = false;
      });
    });
  }

  void _setCountryName(String shortName, String liveCountryAlpha3) async {
    var countryInfoModel =
        await MSXCountryCacheManager().getCountryInfo(behavior: MSXUserBehavior.all);

    var country = countryInfoModel?.countryList
        ?.firstWhere((e) => e.shortNameAlph3 == shortName);
    var liveCountry = countryInfoModel?.countryList
        ?.firstWhere((e) => e.shortNameAlph3 == liveCountryAlpha3);
    setState(() {
      nation = country?.name;
      liveCountryName = liveCountry?.name;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().jucard_apply_mine,
      ),
      body: _isWaitting
          ? const MSXQuotaShimmerWidget()
          : Column(
              children: [
                _applyDesWidget(context.l10n().jucard_country,
                    nation ?? _mJuCardApplyReeqeust?.countryAlpha3 ?? ''),
                _applyDesWidget(context.l10n().jucard_city,
                    _mJuCardApplyReeqeust?.city ?? ''),
                _applyDesWidget(context.l10n().jucard_street_address,
                    _mJuCardApplyReeqeust?.line1 ?? ''),
                _applyDesWidget(context.l10n().jucard_address_des,
                    _mJuCardApplyReeqeust?.line2 ?? ''),
                _applyDesWidget(
                    context.l10n().jucard_citizenship, liveCountryName ?? ''),
                _applyDesWidget(context.l10n().jucard_apply_birthday,
                    _mJuCardApplyReeqeust?.birthDate ?? ''),
                _applyDesWidget(
                    context.l10n().primary_card_name,
                    _mJuCardApplyReeqeust?.idType == JUCARD_TYPE_NATIONALID
                        ? context.l10n().kyc_id_card
                        : context.l10n().kyc_passport_name),
                _applyDesWidget(context.l10n().tfa_card_no,
                    _mJuCardApplyReeqeust?.idNumber ?? ''),
                _applyDesWidget(context.l10n().jucard_last_name_cn,
                    _mJuCardApplyReeqeust?.firstNameCn ?? ''),
                _applyDesWidget(context.l10n().jucard_first_name_cn,
                    _mJuCardApplyReeqeust?.lastNameCn ?? ''),
                _applyDesWidget(context.l10n().jucard_nick_en_last,
                    _mJuCardApplyReeqeust?.firstName ?? ''),
                _applyDesWidget(context.l10n().jucard_nick_en_first,
                    _mJuCardApplyReeqeust?.lastName ?? ''),
                _applyDesWidget(context.l10n().c2c_contact_way,
                    _mJuCardApplyReeqeust?.phone ?? ''),
                Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: Text(
                        context.l10n().jucard_card_img,
                        style: context.font14(),
                      )),
                      Container(
                        width: 120,
                        height: 120,
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: MSXJCNetWorkImage(
                            _mJuCardApplyReeqeust?.documentFront ?? '',
                            fit: BoxFit.fill,
                            placeholderWidget: Container(
                              width: 120,
                              height: 120,
                              color: context.cvColors().bgFirst,
                              alignment: Alignment.center,
                              child: Text(
                                context.l10n().pic_is_loading,
                                style: context.h3().copyWith(
                                    color: context
                                        .cvColors()
                                        .textThird),
                              ),
                            )),
                      ),
                      Visibility(
                        visible: _mJuCardApplyReeqeust?.idType ==
                            JUCARD_TYPE_NATIONALID,
                        child: Padding(
                          padding: const EdgeInsets.only(left: 20.0),
                          child: Container(
                            width: 120,
                            height: 120,
                            clipBehavior: Clip.hardEdge,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: MSXJCNetWorkImage(
                                _mJuCardApplyReeqeust?.documentBack ?? '',
                                fit: BoxFit.fill,
                                placeholderWidget: Container(
                                  width: 120,
                                  height: 120,
                                  color: context.cvColors().bgFirst,
                                  alignment: Alignment.center,
                                  child: Text(
                                    context.l10n().pic_is_loading,
                                    style: context.h3().copyWith(
                                        color: context
                                            .cvColors()
                                            .textThird),
                                  ),
                                )),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ).intoPadding(
              padding: EdgeInsets.only(
                  top: 12,
                  left: 20,
                  right: 20,
                  bottom: Platform.isIOS ? 36 : 20)),
    );
  }

  Widget _applyDesWidget(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Row(
        children: [
          Expanded(
              child: Text(
            title,
            style: context.font14(),
          )),
          Text(
            value,
            style: context.font14().copyWith(fontWeight: MSXFontWeightXT.w500),
          )
        ],
      ),
    );
  }
}
