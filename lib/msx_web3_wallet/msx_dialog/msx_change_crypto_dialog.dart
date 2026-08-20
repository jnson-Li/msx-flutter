import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_controller/msx_recever_send_crypto_controller.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_crypto_item_widget.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_web3_search_box_widget.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/generated/jc_assets.dart';

typedef CallBack = Function(String tokenAddress, String? tokenPrice);

Future showChangeCryptoist(BuildContext context, CallBack callBack,
    {required List<TokenModel> tokenList, required ChainInfo? chainInfo, required String walletAddress}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return MSXCryptoListSearch(
          title: context.l10n().change_coin,
          callBack: callBack,
          tokenList: tokenList,
          chainInfo: chainInfo,
          walletAddress: walletAddress,
        );
      });
}

// ignore: must_be_immutable
class MSXCryptoListSearch extends StatefulWidget {
  CallBack callBack;
  String title;
  final List<TokenModel> tokenList;
  final ChainInfo? chainInfo;
  final String walletAddress;

  MSXCryptoListSearch(
      {super.key,
      required this.title,
      required this.callBack,
      required this.tokenList,
      required this.chainInfo,
      required this.walletAddress});

  @override
  State<StatefulWidget> createState() {
    return MSX_CryptoListSearchState();
  }
}

class MSX_CryptoListSearchState extends State<MSXCryptoListSearch> {
  List<TokenModel> _filteredTokens = [];

  @override
  void initState() {
    super.initState();
    _filteredTokens = widget.tokenList;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.9,
      child: Padding(
        padding: const EdgeInsets.only(left: 20.0, right: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: SizedBox(
                height: 16.0,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: Center(
                child: Text(
                  widget.title,
                  style: context
                      .font16()
                      .copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w500),
                ),
              ),
            ),
            SizedBox(
              height: 6,
            ),
            Container(
              height: 36,
              child: MSXWeb3SearchBoxWidget(
                hintText: context.l10n().search_coin,
                inputBgColor: context.cvColors().bgSecond,
                onChange: (value) {
                  // var list = [];

                  // if (widget.list is List<MSXPayFiatModel>) {
                  //   list = widget.list.filter((element) {
                  //     return element.fiat
                  //             ?.toLowerCase()
                  //             .contains(value.toLowerCase()) ??
                  //         false;
                  //   }).toList();
                  // }

                  _filterTokens(value);
                  // setState(() {
                  //   searchCrypto = list;
                  // });
                },
                onCleanComplete: (value) {
                  setState(() {
                    _filteredTokens = widget.tokenList;
                  });
                },
              ),
            ),
            SizedBox(
              height: 20,
            ),
            Text(
              context.l10n().coin_list,
              style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w500),
            ),
            SizedBox(
              height: 12,
            ),
            Expanded(
              child: ListView(
                children: getCryptoList(),
              ),
            )
          ],
        ),
      ),
    );
  }

  List<Widget> getCryptoList() {
    List<Widget> widgets = [];
    for (var item in _filteredTokens) {
      widgets.add(getWidget(true, item, walletAddress: widget.walletAddress));
    }
    return widgets;
  }

  Widget getWidget(dynamic select, TokenModel model, {required String walletAddress}) {
    return InkWell(
      onTap: () {
        // widget.callBack("0x55d398326f99059fF775485246999027B3197955");
        widget.callBack(model.tokenAddress, model.tokenPrice);
        context.pop();
      },
      child: MSXCryptoItemWidget(
        model: model,
        walletAddress: walletAddress,
        chainInfo: widget.chainInfo,
      ),
    );
  }

  void _filterTokens(String keyword) {
    setState(() {
      _filteredTokens = widget.tokenList.where((token) {
        final query = keyword.toLowerCase();
        return token.tokenName.toLowerCase().contains(query) || token.symbol.toLowerCase().contains(query);
      }).toList();
    });
  }
}
