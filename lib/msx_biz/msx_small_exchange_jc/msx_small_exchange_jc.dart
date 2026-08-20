import 'package:dartx/dartx.dart';
import 'package:easy_rich_text/easy_rich_text.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_widgets/msx_checkbox_with_text.dart';
import 'package:msx/msx_starter/msx_model/msx_starter_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_limit_amount_config_model.dart';
import 'package:msx/msx_biz/msx_small_exchange_jc/msx_exchange_shimmer_widget.dart';
import 'package:msx/msx_biz/msx_small_exchange_jc/msx_exchange_jc_alert.dart';
import 'package:msx/msx_biz/msx_small_exchange_jc/msx_model/msx_small_exchange_model.dart';
import 'package:msx/generated/jc_assets.dart';

///小额资产兑换JC
class MSXSmallExchangeXT extends StatefulWidget {
  const MSXSmallExchangeXT({super.key});

  @override
  State<StatefulWidget> createState() {
    return MSXSmallExchangeJCState();
  }
}

class MSXSmallExchangeJCState extends State<MSXSmallExchangeXT> {
  int _selectCount = 0;

  late MSXSpotTradeRepository _spotTradeRepository;
  late MSXWalletRepository _walletRepository;
  late MSXFinanceRepository _financeRepository;

  MSXSpotCoinAmountModel? _spotCoinAmountModel;
  MSXLimitAmountConfigModel? _limitAmountConfigModel; //小额资产相关配置
  Map _currencyConvertMap = {}; //获取折合汇率

  List<MSXSmallExchangeItem>? _data;

  //是否全部选中
  bool _isAllSelect = false;

  //预计兑换jc
  String? _forecastValue;

  @override
  void initState() {
    super.initState();
    _spotTradeRepository = MSXSpotTradeRepository();
    _walletRepository = MSXWalletRepository();
    _financeRepository = MSXFinanceRepository();
    _getData();
  }

  void _getData() {
    _getRetch().then((value) {
      if (_limitAmountConfigModel != null &&
          _limitAmountConfigModel?.limitAmount.isNotNullOrEmpty == true) {
        var limitAmount = _limitAmountConfigModel?.limitAmount ?? "0.0001";
        if (_spotCoinAmountModel != null &&
            _spotCoinAmountModel?.assets?.isNotEmpty == true) {
          var list = <MSXSmallExchangeItem>[];
          _spotCoinAmountModel?.assets?.forEach((element) {
            if (element.availableAmount != null &&
                MSXCurrencyConfigRepository()
                        .getCurrencyConfigById(
                            currencyId: element.currencyId?.toInt() ?? 0)
                        ?.convertEnabled ==
                    1) {
              if (element.availableAmount!.toDouble() > 0 &&
                  _getCoinValue(
                          actCoin: element.currency ?? '',
                          price: element.availableAmount!) <
                      Decimal.parse(limitAmount)) {
                list.add(MSXSmallExchangeItem(
                    amount: element.availableAmount,
                    coinName: element.currency,
                    coinId: element.currencyId));
              }
            }
          });
          if (list.isNotEmpty) {
            _spotTradeRepository.doEvaluate(reqList: list).then((value) {
              setState(() {
                _data = value?.coinParams?.sortedByDescending(
                    (element) => element.jcAmount?.toDouble() ?? 0);
              });
            });
          } else {
            setState(() {
              _data = [];
            });
          }
        } else {
          setState(() {
            _data = [];
          });
        }
      } else {
        setState(() {
          _data = [];
        });
      }
    });
  }

  Future _getRetch() async {
    _spotCoinAmountModel = await _spotTradeRepository.getCoinAmount();
    _limitAmountConfigModel = await _walletRepository.getLimitAmountConfig();
    _currencyConvertMap = await _financeRepository.getCurrencyConvert() ?? {};
  }

  Decimal _getCoinValue(
      {String convertCoin = 'btc',
      required String actCoin,
      required String price}) {
    Decimal btcDecimal =
        (_currencyConvertMap[actCoin][convertCoin] as String).decimal;
    return Decimal.parse(price) * btcDecimal;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().flutter_wallet_small_asset_exchange_jc,
        actions: [
          InkWell(
              onTap: () {
                pushFundingRecords(context,
                    index: MSXSpotFundsHistoryTag.ExchangeXT);
              },
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxWalletsOrderHistory),
                  width: 22,
                  height: 22,
                ),
              ))
        ],
      ),
      body: _getBody(),
    );
  }

  Widget _getBody() {
    return SafeArea(
      child: Column(
        children: [
          Container(
            color: context.cvColors().bgStrokePrimaryLine,
            height: 10,
            width: double.infinity,
          ),
          Container(
            color: context.cvColors().bgStrokePrimaryLine,
            height: 1,
            margin: const EdgeInsets.only(left: 16),
            width: double.infinity,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                    flex: 1,
                    child: Row(
                      children: [
                        Visibility(
                          visible: false,
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          child: MSXCheckboxWithText(
                            isChecked: false,
                            onChange: (value) {},
                          ),
                        ),
                        Text(
                          context.l10n().wallets_coin,
                          style: context.h4(),
                        ),
                      ],
                    )),
                Expanded(
                    flex: 2,
                    child: Text(
                      context.l10n().jc_available_balance,
                      style: context.h4(),
                    )),
                Expanded(
                    flex: 1,
                    child: Text(
                      context.l10n().jc_valuation,
                      textAlign: TextAlign.end,
                      style: context.h4(),
                    ))
              ],
            ),
          ),
          const SizedBox(
            height: 8,
          ),
          Expanded(
              child: _data == null
                  ? const MSXExchangeShimmerWidget()
                  : _data?.isEmpty == true
                      ? const MSXEmptyDataWidget()
                      : ListView.builder(
                          itemBuilder: _itemBuilder,
                          shrinkWrap: true,
                          itemCount: _data?.length,
                        )),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 17),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                MSXCheckboxWithText(
                  isChecked: _isAllSelect,
                  cbAfter: Text(context.l10n().all_select,
                      style: context.h4().copyWith(
                          height: 1,
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium)), //全选
                  onChange: (value) {
                    if (_data != null && _data?.isNotEmpty == true) {
                      for (var element in _data!) {
                        if (element.isConvert == true) {
                          element.selected = value;
                        }
                      }
                    }
                    setState(() {
                      _isAllSelect = value;
                      _selectCount = _data
                              ?.where((element) => element.selected == true)
                              .length ??
                          0;
                    });
                    allForecastValue();
                  },
                ),
                EasyRichText(
                    context.l10n().have_select_coin.format(['$_selectCount']),
                    defaultStyle: context.h4().copyWith(
                        fontWeight: MSXFontWeightXT.medium,
                        color: context.cvColors().textFirst),
                    patternList: [
                      EasyRichTextPattern(
                          targetString: '$_selectCount',
                          style: context.h3().copyWith(
                              fontWeight: MSXFontWeightXT.medium,
                              color: context.cvColors().main))
                    ])
              ],
            ),
          ),
          Container(
            width: double.infinity,
            height: 1,
            color: context.cvColors().bgStrokePrimaryLine,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 17, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n().expect_exchange,
                      style: context
                          .h4()
                          .copyWith(fontWeight: MSXFontWeightXT.medium2),
                    ),
                    const SizedBox(
                      height: 7,
                    ),
                    EasyRichText(
                        '${_forecastValue == null || _forecastValue == '0' ? '--' : _forecastValue} JC',
                        defaultStyle: context
                            .h1()
                            .copyWith(fontWeight: MSXFontWeightXT.medium2),
                        patternList: [
                          EasyRichTextPattern(
                              targetString: 'JC',
                              style: context
                                  .h3()
                                  .copyWith(fontWeight: MSXFontWeightXT.medium))
                        ])
                  ],
                ),
                InkWell(
                  onTap: () {
                    if (_selectCount > 0) {
                      var list = _data
                              ?.filter((element) => element.selected == true)
                              .toList() ??
                          [];
                      MSXLoading.show();
                      _spotTradeRepository
                          .doEvaluate(reqList: list)
                          .then((value) {
                        MSXLoading.dismiss();
                        exchangeJCAlert(context, smallExchange: value,
                            onTap: () {
                          MSXLoading.show();
                          _spotTradeRepository
                              .doConvert(reqList: list)
                              .then((value) {
                            MSXLoading.dismiss();
                            XCMToast.success(context.l10n().success);
                            context.popHybrid();
                            context.popHybrid();
                          }).onError((error, stackTrace) {
                            MSXLoading.dismiss();
                          });
                        });
                      }).onError((error, stackTrace) {
                        MSXLoading.dismiss();
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 39),
                    decoration: BoxDecoration(
                        color: _selectCount > 0
                            ? context.cvColors().main
                            : context.cvColors().mainA20,
                        borderRadius: BorderRadius.circular(5)),
                    child: Text(context.l10n().exchange,
                        style: context.h2().copyWith(
                            color: context.cvColors().textBlack,
                            fontWeight: MSXFontWeightXT.medium2)),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  void refreshCb() {
    setState(() {
      _isAllSelect = _isAllCbSelect();
      _selectCount =
          _data?.where((element) => element.selected == true).length ?? 0;
    });
  }

  //判断是否全部选中
  bool _isAllCbSelect() {
    return _data?.all((element) => element.selected == true) ?? false;
  }

  //预计兑换
  void allForecastValue() {
    var selectList = _data?.filter((element) => element.selected == true);
    var total = Decimal.zero;
    if (selectList != null && selectList.isNotEmpty == true) {
      for (var element in selectList) {
        total += (Decimal.parse(element.jcAmount ?? '0') -
            Decimal.parse(element.jcFee ?? '0'));
      }
    }
    setState(() {
      _forecastValue = total.toString();
    });
  }

  Widget _itemBuilder(BuildContext context, int index) {
    MSXSmallExchangeItem? item = _data?[index];
    return InkWell(
      onTap: () {
        if (item?.isConvert == true) {
          setState(() {
            item?.selected = !item.selected;
          });
          refreshCb();
          allForecastValue();
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                    flex: 1,
                    child: Row(
                      children: [
                        MSXCheckboxWithText(
                          isChecked: item?.selected == true,
                          onChange: (value) {
                            if (item?.isConvert == true) {
                              setState(() {
                                item?.selected = !item.selected;
                              });
                              refreshCb();
                              allForecastValue();
                            }
                          },
                        ),
                        Text(
                          MSXCurrencyConfigRepository()
                                  .getCurrencyConfigById(
                                      currencyId: item?.coinId?.toInt() ?? 0)
                                  ?.displayName ??
                              '',
                          style: context.h3().copyWith(
                              color: item?.isConvert == true
                                  ? context.cvColors().textFirst
                                  : context.cvColors().textDisable),
                        )
                      ],
                    )),
                Expanded(
                  flex: 2,
                  child: Text(
                    item?.amount ?? '',
                    style: context.h3().copyWith(
                        color: item?.isConvert == true
                            ? context.cvColors().textFirst
                            : context.cvColors().textDisable),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    '≈${item?.jcAmount ?? ''}',
                    textAlign: TextAlign.end,
                    style: context.h3().copyWith(
                        color: item?.isConvert == true
                            ? context.cvColors().textFirst
                            : context.cvColors().textDisable),
                  ),
                )
              ],
            ),
            const SizedBox(
              height: 8,
            ),
            Container(
              color: context.cvColors().bgStrokePrimaryLine,
              height: 1,
              width: double.infinity,
            )
          ],
        ),
      ),
    );
  }
}
