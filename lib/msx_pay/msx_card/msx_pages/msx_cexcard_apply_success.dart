import 'dart:io';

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
  MSXCardApplyReeqeust? _mMSXCardApplyReeqeust;
  String? nation;
  String? liveCountryName;
  @override
  void initState() {
    super.initState();
    requestMSXCardDetail(widget.applicationId ?? '');
  }

  ///请求jucard详情
  void requestMSXCardDetail(String applicationId) {
    MSXCardRepository().requestMSXCardTable(applicationId).then((value) {
      setState(() {
        _mMSXCardApplyReeqeust = value;
        _setCountryName(_mMSXCardApplyReeqeust?.countryAlpha3 ?? '',
            _mMSXCardApplyReeqeust?.liveCountryAlpha3 ?? '');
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
        title: context.l10n().msx_card_apply_mine,
      ),
      body: _isWaitting
          ? const MSXQuotaShimmerWidget()
          : Column(
              children: [
                _applyDesWidget(context.l10n().msx_card_country,
                    nation ?? _mMSXCardApplyReeqeust?.countryAlpha3 ?? ''),
                _applyDesWidget(context.l10n().msx_card_city,
                    _mMSXCardApplyReeqeust?.city ?? ''),
                _applyDesWidget(context.l10n().msx_card_street_address,
                    _mMSXCardApplyReeqeust?.line1 ?? ''),
                _applyDesWidget(context.l10n().msx_card_address_des,
                    _mMSXCardApplyReeqeust?.line2 ?? ''),
                _applyDesWidget(
                    context.l10n().msx_card_citizenship, liveCountryName ?? ''),
                _applyDesWidget(context.l10n().msx_card_apply_birthday,
                    _mMSXCardApplyReeqeust?.birthDate ?? ''),
                _applyDesWidget(
                    context.l10n().primary_card_name,
                    _mMSXCardApplyReeqeust?.idType == MSX_CARD_TYPE_NATIONALID
                        ? context.l10n().kyc_id_card
                        : context.l10n().kyc_passport_name),
                _applyDesWidget(context.l10n().tfa_card_no,
                    _mMSXCardApplyReeqeust?.idNumber ?? ''),
                _applyDesWidget(context.l10n().msx_card_last_name_cn,
                    _mMSXCardApplyReeqeust?.firstNameCn ?? ''),
                _applyDesWidget(context.l10n().msx_card_first_name_cn,
                    _mMSXCardApplyReeqeust?.lastNameCn ?? ''),
                _applyDesWidget(context.l10n().msx_card_nick_en_last,
                    _mMSXCardApplyReeqeust?.firstName ?? ''),
                _applyDesWidget(context.l10n().msx_card_nick_en_first,
                    _mMSXCardApplyReeqeust?.lastName ?? ''),
                _applyDesWidget(context.l10n().c2c_contact_way,
                    _mMSXCardApplyReeqeust?.phone ?? ''),
                Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: Text(
                        context.l10n().msx_card_card_img,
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
                            _mMSXCardApplyReeqeust?.documentFront ?? '',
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
                        visible: _mMSXCardApplyReeqeust?.idType ==
                            MSX_CARD_TYPE_NATIONALID,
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
                                _mMSXCardApplyReeqeust?.documentBack ?? '',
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
