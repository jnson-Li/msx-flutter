import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_cache_manager.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_router/msx_country_code_router.dart';
import 'package:msx/generated/jc_assets.dart';

/// 跳转到设置国家页面
class MSXToSetCountryPage extends StatefulWidget {
  const MSXToSetCountryPage({super.key});

  @override
  State<MSXToSetCountryPage> createState() => MSX_ToSetCountryPageState();
}

class MSX_ToSetCountryPageState extends State<MSXToSetCountryPage> {
  MSXCountry? _userCountry;

  final _homeRepository = MSXHomeRepository();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().tfa_set_country_area),
      body: SafeArea(
        child: _getBody(),
        bottom: false,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    MSXCountryCacheManager()
        .getCountryInfo(behavior: MSXUserBehavior.reg)
        .then((value) {
      _onCountryChanged(value?.ipCountry ?? value?.defaultCountry);
    });
  }

  /// 国家变更
  void _onCountryChanged(MSXCountry? country) {
    if (country != null) {
      setState(() {
        _userCountry = country;
      });
    }
  }

  Widget _getBody() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n().tfa_confirm_country_area,
                    style: context.h3().copyWith(
                        color: context.cvColors().textSecond)),
                const SizedBox(height: 24),
                InkWell(
                  onTap: () {
                    pushToCountryCodePage(context, behavior: MSXUserBehavior.reg)
                        .then((value) {
                      _onCountryChanged(value);
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: context.cvColors().bgInputBoxBg,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              SizedBox(
                                width: 24,
                                height: 24,
                                child: MSXJCNetWorkImage(
                                  _userCountry?.nationalFlagIcon ?? '',
                                  fit: BoxFit.contain,
                                  placeholderWidget: SvgPicture.asset(
                                      MsximageAsset.assetSvgMsxIconsCoinDefault),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _userCountry?.code != null
                                    ? _userCountry?.name ?? '--'
                                    : '--',
                                style: context.h3(),
                              ),
                            ],
                          ),
                          SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
                            width: 8,
                            height: 12,
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textIconCommonQuaternary,
                                BlendMode.srcATop),
                          )
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
              onTap: () {
                if (_userCountry != null) {
                  MSXLoading.show();
                  _homeRepository
                      .completeUserCountry(countryId: _userCountry?.id)
                      .then((value) {
                    MSXLoading.dismiss();
                    XCMToast.success(context.l10n().set_success);
                    context.popHybrid();
                  }).onError((error, stackTrace) {
                    MSXLoading.dismiss();
                  });
                }
              },
              child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: _userCountry != null
                        ? context.cvColors().main
                        : context.cvColors().mainA40,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Text(
                    context.l10n().confirm,
                    style: context.h3().copyWith(
                        fontWeight: MSXFontWeightXT.medium2,
                        color: _userCountry != null
                            ? context.cvColors().textWhite
                            : context.cvColors().textBlackA40),
                  )))
        ],
      ),
    );
  }
}
