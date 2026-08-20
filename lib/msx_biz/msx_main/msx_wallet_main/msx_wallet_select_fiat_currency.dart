import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_common/msx_wallet_commons_params.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_financial_tab_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_provider.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:mmkv/mmkv.dart';

class MSXWalletSelectFiatCurrency extends ConsumerStatefulWidget {
  const MSXWalletSelectFiatCurrency({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSXWalletSelectFiatCurrencyState();
  }
}

class MSXWalletSelectFiatCurrencyState
    extends ConsumerState<MSXWalletSelectFiatCurrency>
    with SingleTickerProviderStateMixin {
  // final _localDataStore = LocalDataStore();

  String convertCoin = '';

  //折合汇率
  String convertFiat = '';
  late TabController _tabController;
  int tabIndex = 0;

  @override
  void initState() {
    _getConvert();
    _tabController = TabController(length: 2, vsync: this);
    super.initState();
    _tabController.addListener(() {
      setState(() {
        tabIndex = _tabController.index;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          alignment: Alignment.center,
          child: SizedBox(
            height: 12.0,
            child:SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
            ),
          ),
        ),
        MSXWalletTabWidget(tabs: [
          context.l10n().change_coin_name,
          context.l10n().change_fiat_name
        ], tabController: _tabController,height: MSXUIConstants.px_48,
        unselectedLabelStyle:context.cvColors().textThird.s18W700,
          labelStyle: context.cvColors().textFirst.s18W700,
        ),
        SizedBox(height: MSXUIConstants.commonPageMarginPro,),
        tabIndex == 0
            ?  Expanded(
                child: ListView.builder(
                itemCount: CRYPTOS.length,
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  return getItem(CRYPTOS[index]);
                }),
              ) : Expanded(
                child: ListView.builder(
                itemCount: FIATS.length,
                shrinkWrap: true,
                itemBuilder: (context, index) {
                  return getItem(FIATS[index]);
                }),
              ),
        SizedBox(height: MSXUIConstants.px_36,)
      ],
    );
  }

  Widget getItem(String currency) {
    String imageUrl = IMAGEMAP[currency.toLowerCase()] ?? '';

    bool select = convertFiat.toLowerCase() == currency.toLowerCase() ||
        convertCoin.toLowerCase() == currency.toLowerCase();

    return SizedBox(
      height: MSXUIConstants.px_56,
      child: InkWell(
        onTap: () {
          if (currency.toLowerCase() == "btc" ||
              currency.toLowerCase() == "usdt") {
            ref.read(coinCovertDataProvider.notifier).state = currency;
            // _localDataStore.setString(localSelectCoinKey, currency);
            MSXMMKVUtil.setString(localSelectCoinKey, currency);
          } else if (currency.toLowerCase() == "usd" ||
              currency.toLowerCase() == "inr" ||
              currency.toLowerCase() == "idr" ||
              currency.toLowerCase() == "cny" ||
              currency.toLowerCase() == "hkd" ||
              currency.toLowerCase() == "krw" ||
              currency.toLowerCase() == "jpy" ||
              currency.toLowerCase() == "eur" ||
              currency.toLowerCase() == "thb" ||
              currency.toLowerCase() == "vnd" ||
              currency.toLowerCase() == "try" ||
              currency.toLowerCase() == "php" ||
              currency.toLowerCase() == "khr" ||
              currency.toLowerCase() == "myr") {
            ref.read(fiatConvertProvider.notifier).state = currency;
            MSXConvertRepository().setCurrency(currency);
          }
          context.pop();
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                SvgPicture.asset(
                  context.asset(imageUrl,noDark: true),
                  width: MSXUIConstants.px_24,
                  height: MSXUIConstants.px_24,
                ),
                const SizedBox(
                  width: MSXUIConstants.px_12,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    currency,
                    style: context.cvColors().textFirst.s16W400,
                    strutStyle: StrutStyle(forceStrutHeight: true),
                  ),
                )
              ],
            ),
            select
                ? SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxWalletsWalletCryptoSelect,
                        noDark: true),
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst, BlendMode.srcIn),
                  )
                : const SizedBox()
          ],
        ).intoPadding(
            padding: const EdgeInsets.symmetric(
                horizontal: MSXUIConstants.commonPageMarginPro)),
      ),
    );
  }

  void _getConvert() {
    setState(() {
      convertFiat = MSXConvertRepository().currency;
    });

    // _localDataStore.getString(localSelectCoinKey).then((value) {
    //   setState(() {
    //     convertCoin = value ?? DEFUALTCRYPTOY;
    //   });
    // });

    final value = MSXMMKVUtil.getString(localSelectCoinKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          convertCoin = value ?? DEFUALTCRYPTOY;
        });
      }
    });
  }
}
