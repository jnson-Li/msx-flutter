import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_user_balance_model.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';

///现货交易页面中的资产页面
class MSXSpotTradeAsset extends StatefulWidget {
  const MSXSpotTradeAsset(
      {super.key,
      this.spotBalanceList,
      this.convertCoin,
      this.currentSymbolConfig});

  ///资产列表
  final List<MSXWalletUserBalanceModel?>? spotBalanceList;

  //折合价符号
  final String? convertCoin;

  ///当前市场和当前市场的配置
  final MSXSpotMarketConfig? currentSymbolConfig;

  @override
  State<StatefulWidget> createState() {
    return MSXSpotTradeAssetState();
  }
}

class MSXSpotTradeAssetState extends State<MSXSpotTradeAsset>
    with AutomaticKeepAliveClientMixin {
  var balanceList = <MSXWalletUserBalanceModel?>[];

  //隐藏其他非0资产
  bool hideOther = false;

  @override
  void initState() {
    super.initState();
    MSXSpotTradePrefs.getTradeSelectAssets().then((value) {
      setState(() {
        hideOther = value;
      });
    });
    widget.spotBalanceList?.let((self) {
      balanceList.addAll(dealListData(self));
    });
  }

  @override
  void didUpdateWidget(covariant MSXSpotTradeAsset oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spotBalanceList != null &&
        (widget.spotBalanceList?.length ?? 0) > 0) {
      balanceList.clear();
      setState(() {
        balanceList.addAll(dealListData(widget.spotBalanceList!));
      });
    } else {
      setState(() {
        balanceList = [];
      });
    }
  }

  //处理列表数据：排序，筛选等
  List<MSXWalletUserBalanceModel?> dealListData(
      List<MSXWalletUserBalanceModel?> originList) {
    var quoteBalance = originList.firstWhereOrNull((element) =>
        element?.coinName == widget.currentSymbolConfig?.quoteCurrency);
    var baseBalance = originList.firstWhereOrNull((element) =>
        element?.coinName == widget.currentSymbolConfig?.baseCurrency);

    if (hideOther) {
      return [baseBalance, quoteBalance];
    } else {
      originList.remove(quoteBalance);
      originList.remove(baseBalance);
      originList.sortedByDescending(
          (element) => (element?.coinConvertAmount?.toDouble() ?? 0));
      baseBalance?.let((self) => originList.insert(0, self));
      quoteBalance?.let((self) => originList.insert(1, self));
      return originList;
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index == 0) {
          return _hideLayout();
        }
        if (balanceList.isEmpty) {
          return MSXEmptyDataWidget(
            prompt: context.l10n().no_data,
            icon: context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
            top: 40,
            bottom: 40,
            drawablePadding: 10,
          );
        }
        return _itemBuilder(context, balanceList[index - 1]);
      },
          childCount: !MSXUserInfoManager().isLogin()
              ? 2
              : balanceList.isEmpty
                  ? 2
                  : (balanceList.length + 1)),
    );
  }

  Widget _hideLayout() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.center,
      child: Row(
        children: [
          Expanded(
            child: MSXCheckboxView(
              value: hideOther,
              title: context.l10n().spot_hidden_other_assets,
              size: 12,
              paddingTop: 0,
              titleFlexible: true,
              textStyle: context.cvColors().textFirst.s12W400,
              onChanged: (value) {
                setState(() {
                  hideOther = !hideOther;
                  if (widget.spotBalanceList?.isNotEmpty == true) {
                    balanceList.clear();
                    widget.spotBalanceList?.let((self) {
                      balanceList.addAll(dealListData(self));
                    });
                  }
                });
                MSXSpotTradePrefs.setTradeSelectAssets(select: hideOther);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget getAssetsTitle({required String title}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Text(
        title,
        style: context.font12().copyWith(
              fontWeight: MSXFontWeightXT.regular,
              color: context.cvColors().textSecond,
            ),
      ),
    );
  }

  Widget? _itemBuilder(
      BuildContext context, MSXWalletUserBalanceModel? bean) {
    var coinBean = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: bean?.coinName ?? '');

    int maxPrecision = coinBean?.maxPrecision ?? 6;

    return GestureDetector(
      onTap: () {
        String currencyName = bean?.coinName ?? '';
        context.push(MSXWalletMainRouters.spotBillPage(currency: currencyName));
      },
      child: Container(
        padding: const EdgeInsets.only(left: 16, top: 16, right: 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: context.cvColors().blackWhiteA8,
                          shape: BoxShape.circle,
                        ),
                        child: bean?.coinLogo.isNullOrEmpty == true
                            ? Container()
                            : Image.network(
                                bean?.coinLogo ?? '',
                                fit: BoxFit.cover,
                              ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              coinBean?.displayName ?? '--',
                              style: context.cvColors().textFirst.s14W600,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: MSXUIConstants.px_8),
                  child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn)),
                )
              ],
            ),
            const SizedBox(
              height: 12,
            ),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(
                    context.l10n().wallet_total_asset,
                    textAlign: TextAlign.start,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    context.l10n().not_available,
                    textAlign: TextAlign.start,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    context.l10n().wallets_avaliable,
                    textAlign: TextAlign.end,
                    style: context.cvColors().textThird.s12W400,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 2,
            ),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: AutoSizeText(
                    bean?.coinTotal?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.start,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: AutoSizeText(
                    bean?.frozenAmount?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.start,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
                const SizedBox(
                  width: 20,
                ),
                Expanded(
                  flex: 2,
                  child: AutoSizeText(
                    bean?.coinAvailableAmount
                            ?.toDecimalString(scale: maxPrecision) ??
                        '--',
                    textAlign: TextAlign.end,
                    style: context.cvColors().textFirst.s14W400,
                    maxLines: 1,
                    minFontSize: 8,
                    maxFontSize: 14,
                  ),
                ),
              ],
            ),
            const SizedBox(
              height: 16,
            ),
            Divider(
              height: 0.5,
              color: context.cvColors().borderSubtle,
            ),
          ],
        ),
      ),
    );
  }


  @override
  bool get wantKeepAlive => true;
}
