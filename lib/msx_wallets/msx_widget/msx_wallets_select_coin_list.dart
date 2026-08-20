import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';

typedef SelectCoinCallback = void Function(String?);

class MSXWalletSelectCoinList extends StatefulWidget {
  const MSXWalletSelectCoinList(
      {super.key, required this.selectCoin, required this.selectCallback});

  final String? selectCoin;
  final SelectCoinCallback? selectCallback;

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletSelectCoinList();
  }
}

class MSX_WalletSelectCoinList extends State<MSXWalletSelectCoinList> {
  String seachText = '';

  List<MSXCurrencyConfig> allCoins = [];
  List<MSXCurrencyConfig> searchCoins = [];

  @override
  void initState() {
    // allCoins.add(CurrencyConfig(currency: '全部币种'));
    allCoins = MSXCurrencyConfigRepository().getAllCurrencyConfig() ?? [];
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> itmes = [];
    if (seachText.isEmpty) {
      allCoins.insert(0, MSXCurrencyConfig(currency: context.l10n().all_coin));
      itmes = allCoins
          .map((e) => getItem(e.currency?.toUpperCase() ?? ''))
          .toList();
    } else {
      searchCoins.insert(0, MSXCurrencyConfig(currency: context.l10n().all_coin));
      itmes = searchCoins
          .map((e) => getItem(e.currency?.toUpperCase() ?? ''))
          .toList();
    }

    return Column(
      children: [
        _buildSearchBox(context),
        const SizedBox(
          height: 10,
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [...itmes],
            ),
          ),
        ),
        const SizedBox(height: 12,),
      ],
    );
  }

  Widget getItem(String coin) {
    return InkWell(
      onTap: () {
        if (coin == context.l10n().all_coin) {
          widget.selectCallback?.call(null);
        } else {
          widget.selectCallback?.call(coin);
        }
      },
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              coin.toUpperCase(),
              style: context.h3().copyWith(
                  color:
                      (widget.selectCoin?.toUpperCase() == coin.toUpperCase() ||
                              (coin == context.l10n().all_coin &&
                                  widget.selectCoin == null))
                          ? context.cvColors().main
                          : context.cvColors().textDisable),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBox(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: SizedBox(
              height: 40,
              child: MSXSearchBoxWidget(
                hintText: context.l10n().search_coin,
                onEditingComplete: (value) {
                  FocusScope.of(context).unfocus();
                },
                onCleanComplete: (value) {
                  setState(() {
                    seachText = '';
                  });
                },
                onChange: (value) {
                  seachText = value;
                  searchCoins = allCoins.filter((element) {
                    return element.currency
                            ?.toUpperCase()
                            .contains(value.toUpperCase()) ??
                        false;
                  }).toList();
                  setState(() {});
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
