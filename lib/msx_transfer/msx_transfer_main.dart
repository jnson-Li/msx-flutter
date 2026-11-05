import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_pay/msx_pay_respository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_contract_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_onchain_list_model.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_stocks/msx_api/msx_stocks_api.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_check_kyc_controller.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:url_launcher/url_launcher.dart' as MSXWebViewController;
import 'package:url_launcher/url_launcher_string.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_repository.dart';
import 'package:msx/msx_apis/msx_transfer/msx_margin_symbol_model.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_amount_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_contract_model.dart';
import 'package:msx/msx_common/msx_throttle_debounce.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
import 'package:msx/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';

class MSXTransferMainPage extends StatefulWidget {
  final String currencyName;
  final String symbolName;
  final String fromAccount;
  final String toAccount;

  const MSXTransferMainPage({Key? key,
    required this.currencyName,
    required this.symbolName,
    required this.fromAccount,
    required this.toAccount})
      : super(key: key);

  @override
  State<MSXTransferMainPage> createState() => MSX_TransferMainPageState();
}

class MSX_TransferMainPageState extends State<MSXTransferMainPage> {
  /// 划转传入数据
  late String? currencyName = "btc";
  late String? symbolName = "";
  late String? fromAccount = MSXTransferAccountTag.Spot.value;
  late String? toAccount = MSXTransferAccountTag.USDTFutures.value;

  /// 币种信息
  late String? currencyLogo = "";
  late int? currencyPrecision = 0;

  /// 转出账号划转币种金额
  late String? transferAmount = "0";

  /// 划转按钮样式
  late bool ifCanTransfer = false;

  /// 账户类型
  late MSXTransferAccountTag fromTransferAccountTag;
  late MSXTransferAccountTag toTransferAccountTag;

  ///是否开通合约
  late bool _futuresIsOpen = false;

  /// RWA 合约是否开通。null 表示查询中或查询失败，此时不展示「未开通」标签和提示。
  bool? _rwaContractOpened;

  final _amountTextFieldController = TextEditingController();

  /// 币种列表
  late List<String?>? spotCurrencyList = [];
  late List<String?>? usdtCurrencyList = [];
  late List<String?>? coinCurrencyList = [];
  late List<String?>? marginCurrencyList = [];

  ///现货币种配置
  late List<MSXCurrencyConfig>? spotConfig = [];

  MSXStockTransferLimit? stockTransferLimit;
  MSXStockAllProperty? stockAllProperty;

  ///页面最终展示数据
  late bool _futuresIsOpenShow = false;
  late String fromTransferAccountStr = "";
  late String toTransferAccountStr = "";

  /// 合约体验金金额，当转出账户是合约时显示
  late String? transferBonus = "0";

  /// 持仓列表
  List<MSXFuturesPositionModel> allPositionList = [];
  bool showOnline = false;
  bool showFunds = false; //资金
  String? errorText;

  @override
  void initState() {
    super.initState();
    _amountTextFieldController.addListener(_amountAndCountChange);

    /// 获取传入数据
    currencyName = widget.currencyName.toLowerCase();
    fromAccount = widget.fromAccount;
    if (widget.toAccount == MSXTransferAccountTag.Stock.value) {
      toAccount = MSXTransferAccountTag.CeDefi.value;//如果是股票，先用onchain显示默认的，不要触发合约的逻辑
    } else {
      toAccount = widget.toAccount;
    }

    ///账户有杠杆时获取市场
    if (fromAccount == MSXTransferAccountTag.Margin.value ||
        toAccount == MSXTransferAccountTag.Margin.value) {
      if (widget.symbolName.isNotNullOrEmpty && widget.symbolName != "null") {
        symbolName = widget.symbolName.toLowerCase();
      }
    }
    getSpotCurrency();
    _getCurrencyList();
    _getRwaContractOpenState();
    if (Global.channelConfigModel?.appConfig?.hideStock == false){
      getStockTransferConfig();
      getStockAllProperty();
    }
    if (Global.channelConfigModel?.appConfig?.hideOnChain == false){
      showOnline = true;
    }
    if (Global.channelConfigModel?.appConfig?.showFunds == true){
      showFunds = true;
    }

  }

  /// 获取现货币种配置，需要通过接口获取，通过获取本地方法获取首页买币进入获取的为空
  Future<void> getSpotCurrency() async {
    spotConfig = await MSXCurrencyConfigRepository().asynGetAllCurrencyConfig();
    if (spotConfig != null && spotConfig!.isNotEmpty) {
      for (var element in spotConfig!) {
        spotCurrencyList?.add(element.currency);
      }
    }
  }

  Future<void> getStockTransferConfig() async {
    stockTransferLimit = await MSXStocksApi.getStockTransferLimit();

    setState(() {
      if (isStockTransferEnable() && widget.toAccount == MSXTransferAccountTag.Stock.value) {
        toAccount = MSXTransferAccountTag.Stock.value;
        toTransferAccountTag = MSXTransferAccountTag.Stock;
        _changeAccount();
      }
    });
  }

  Future<void> getStockAllProperty() async {
    stockAllProperty = await MSXStocksApi.getStockAllProperties();

    setState(() {

    });
  }

  /// 合约开通币种和杠杆币种
  Future _getCurrencyList() async {
    final infoBean = await MSXFuturesPublicRepository()
        .getContractState(futuresTypeApi: "future-u");
    setState(() {
      if (infoBean == null) {
        _futuresIsOpen = false;
      } else {
        _futuresIsOpen = true;
      }
    });
    _changeAccount();
  }

  /// RWA 合约开通状态，用于账户弹框标签和黄条提示。查询失败保持 null，不把失败当成未开通。
  Future<void> _getRwaContractOpenState() async {
    try {
      final account = await MSXWalletRepository().getRwaContractAccountInfo();
      if (!mounted) {
        return;
      }
      setState(() {
        _rwaContractOpened =
            MSXRwaContractBalanceDisplay.isAccountOpened(account);
      });
    } catch (error, stackTrace) {
      debugPrint(
        'MSXTransferMainPage rwa contract open state failed: ${error.runtimeType}\n$stackTrace',
      );
    }
  }

  /// 需要根据币种判断账户
  /// 1.合约未开通，判断杠杆市场，没有杠杆市场切换为USDT币种
  /// 2.合约已开通，判断优先级 U本位合约》币本位合约》杠杠市场，三个市场都没有，切换为USDT币种
  void _changeAccount() async {
    if (fromAccount == MSXTransferAccountTag.Spot.value) {
      if (toAccount == MSXTransferAccountTag.CoinFutures.value) {
        if (_futuresIsOpen) {
          coinAccount(1);
        } else {
          marginAccount(1);
        }
      } else if (toAccount == MSXTransferAccountTag.Margin.value) {
        marginAccount(1);
      } else if (toAccount == MSXTransferAccountTag.CeDefi.value) {
        setState(() {
          _setToAccountData(MSXTransferAccountTag.CeDefi.value);
        });
      } else if (toAccount == MSXTransferAccountTag.MSXPay.value) {
        //jupay账户
        var existUSDTResult = await _ifExistUSDTList_MSXPay();
        if (existUSDTResult == true) {
          _setToAccountData(MSXTransferAccountTag.MSXPay.value);
        }
      } else if (toAccount == MSXTransferAccountTag.Stock.value) {
        setState(() {
          _setToAccountData(MSXTransferAccountTag.Stock.value);
        });
      } else if (toAccount == MSXTransferAccountTag.Fund.value) {
        // 资金账户不能被后面的合约默认分支改掉。
        _setToAccountData(MSXTransferAccountTag.Fund.value);
      } else if (toAccount == MSXTransferAccountTag.RwaSpot.value ||
          toAccount == MSXTransferAccountTag.RwaContract.value) {
        // 币币现货不能和 RWA 现货、RWA 合约对向，改到资金账户。
        _setToAccountData(MSXTransferAccountTag.Fund.value);
      } else {
        ///合约是否开通，开通判断是否在U本位，未开通判断是否有杠杆市场
        if (_futuresIsOpen) {
          var existUSDTResult = await _ifExistUSDTList();
          if (existUSDTResult == true) {
            _setToAccountData(MSXTransferAccountTag.USDTFutures.value);
          } else {
            coinAccount(1);
          }
        } else {
          marginAccount(1);
        }
      }
    } else if (fromAccount == MSXTransferAccountTag.Margin.value) {
      if (toAccount == MSXTransferAccountTag.Spot.value) {
        marginAccount(2);
      }
    } else if (fromAccount == MSXTransferAccountTag.USDTFutures.value) {
      ///合约之间不能划转
      if (toAccount == MSXTransferAccountTag.CoinFutures.value ||
          toAccount == MSXTransferAccountTag.RwaSpot.value ||
          toAccount == MSXTransferAccountTag.RwaContract.value) {
        setState(() {
          toAccount = MSXTransferAccountTag.Spot.value;
        });
      }
      if (toAccount == MSXTransferAccountTag.Fund.value) {
        currencyName = MSXFundingTransferRule.currency;
        _getAmount();
      } else if (toAccount == MSXTransferAccountTag.Spot.value) {
        if (_futuresIsOpen) {
          usdtAccount(2);
        } else {
          marginAccount(2);
        }
      }
    } else if (fromAccount == MSXTransferAccountTag.CeDefi.value) {
      ///cedefi只能向现货账户划转
      if (toAccount != MSXTransferAccountTag.Spot.value) {
        setState(() {
          toAccount = MSXTransferAccountTag.Spot.value;
        });
      }
    } else if (fromAccount == MSXTransferAccountTag.Fund.value) {
      // 资金账户可到现货、U 本位合约、RWA 现货、RWA 合约。其他方向拉回现货。
      if (!MSXFundingTransferRule.isDirectionAllowed(fromAccount, toAccount)) {
        toAccount = MSXTransferAccountTag.Spot.value;
      }
      currencyName = MSXFundingTransferRule.currency;
      _getAmount();
    } else if (fromAccount == MSXTransferAccountTag.RwaSpot.value ||
        fromAccount == MSXTransferAccountTag.RwaContract.value) {
      // RWA 现货和 RWA 合约可以互转，也可以和资金账户互转。其他目标拉回资金账户。
      if (!MSXFundingTransferRule.isDirectionAllowed(fromAccount, toAccount)) {
        toAccount = MSXTransferAccountTag.Fund.value;
      }
      currencyName = MSXFundingTransferRule.currency;
      _getAmount();
    } else if (fromAccount == MSXTransferAccountTag.MSXPay.value ||
        fromAccount == MSXTransferAccountTag.Stock.value) {
      // JuPay、股票只和现货对向。转入不是现货时改回现货，避免掉进币本位回退把转出账户改掉。
      if (toAccount != MSXTransferAccountTag.Spot.value) {
        toAccount = MSXTransferAccountTag.Spot.value;
      }
      _getAmount();
    } else {
      ///合约之间不能划转
      if (toAccount == MSXTransferAccountTag.USDTFutures.value) {
        setState(() {
          toAccount = MSXTransferAccountTag.Spot.value;
        });
      }
      if (toAccount == MSXTransferAccountTag.Spot.value) {
        if (_futuresIsOpen) {
          coinAccount(2);
        } else {
          marginAccount(2);
        }
      }
    }
  }

  //判断币种是否存在jupay的币种
  Future<bool> _ifExistUSDTList_MSXPay() async {
    if (usdtCurrencyList == null || usdtCurrencyList?.isEmpty == true) {
      usdtCurrencyList =
      await MSXTransferRepository().getMSXPayCoinSupportCoinList();
    }
    return usdtCurrencyList?.contains(currencyName) ?? false;
  }

  /// 币种是否在U本位合约中
  Future<bool> _ifExistUSDTList() async {
    if (usdtCurrencyList == null || usdtCurrencyList?.isEmpty == true) {
      usdtCurrencyList =
      await MSXTransferRepository().getFuturesUsdtSupportCoinList();
    }
    return usdtCurrencyList?.contains(currencyName) ?? false;
  }

  /// 币种是否在币本位合约中
  Future<bool> _ifExistCoinList() async {
    if (coinCurrencyList == null || coinCurrencyList?.isEmpty == true) {
      coinCurrencyList =
      await MSXTransferRepository().getFuturesCoinSupportCoinList();
    }
    return coinCurrencyList?.contains(currencyName) ?? false;
  }

  /// 币种是否在杠杆中
  Future<bool> _ifExistMarginList() async {
    if (marginCurrencyList == null || marginCurrencyList?.isEmpty == true) {
      var list = await MSXTransferRepository().getMarginSymbolList();
      list?.forEach((element) {
        marginCurrencyList?.add(element.sellCurrency);
        marginCurrencyList?.add(element.buyCurrency);
      });
      //去重
      Set<String?>? uniqueSet = marginCurrencyList?.toSet();
      marginCurrencyList = uniqueSet?.toList();
    }
    return marginCurrencyList?.contains(currencyName) ?? false;
  }

  /// 设置U本位账户
  void usdtAccount(int type) async {
    var existCoinResult = await _ifExistUSDTList();
    if (existCoinResult == true) {
      if (type == 1) {
        _setToAccountData(MSXTransferAccountTag.USDTFutures.value);
      } else {
        _setFromAccountData(MSXTransferAccountTag.USDTFutures.value);
      }
    } else {
      coinAccount(type);
    }
  }

  /// 设置币本位账户
  void coinAccount(int type) async {
    var existCoinResult = await _ifExistCoinList();
    if (existCoinResult == true) {
      if (type == 1) {
        _setToAccountData(MSXTransferAccountTag.CoinFutures.value);
      } else {
        _setFromAccountData(MSXTransferAccountTag.CoinFutures.value);
      }
    } else {
      marginAccount(type);
    }
  }

  /// 设置杠杆账户
  void marginAccount(int type) async {
    var existMarginResult = await _ifExistMarginList();
    if (existMarginResult == true) {
      if (type == 1) {
        _setToAccountData(MSXTransferAccountTag.Margin.value);
      } else {
        _setFromAccountData(MSXTransferAccountTag.Margin.value);
      }
    } else {
      //判断是否在u本位和币本位
      var existUSDTResult = await _ifExistUSDTList();
      if (existUSDTResult) {
        if (type == 1) {
          _setToAccountData(MSXTransferAccountTag.USDTFutures.value);
        } else {
          _setFromAccountData(MSXTransferAccountTag.USDTFutures.value);
        }
      } else {
        var existCoinTResult = await _ifExistCoinList();
        if (existCoinTResult) {
          if (type == 1) {
            _setToAccountData(MSXTransferAccountTag.CoinFutures.value);
          } else {
            _setFromAccountData(MSXTransferAccountTag.CoinFutures.value);
          }
        } else {
          ///把币种切换为USDT，账户切换为U本位合约
          XCMToast.warning(context
              .l10n()
              .transfer_to_u_futures_tips);
          setState(() {
            currencyName = "usdt";
          });
          if (type == 1) {
            _setToAccountData(MSXTransferAccountTag.USDTFutures.value);
          } else {
            _setFromAccountData(MSXTransferAccountTag.USDTFutures.value);
          }
        }
      }
    }
  }

  /// 设置转入账户数据
  void _setToAccountData(String changeToAccount) {
    setState(() {
      toAccount = changeToAccount;
    });
    if (toAccount == MSXTransferAccountTag.Margin.value) {
      getMarginSymbolName();
    } else {
      //获取划转金额
      _getAmount();
    }
  }

  /// 设置转出账户数据
  void _setFromAccountData(String changeFromAccount) {
    setState(() {
      fromAccount = changeFromAccount;
    });
    if (fromAccount == MSXTransferAccountTag.Margin.value) {
      getMarginSymbolName();
    } else {
      //获取划转金额
      _getAmount();
    }
  }

  /// 手动切换账户
  void _manualChangeAccount(int type, String account) {
    setState(() {
      errorText = null;
      if (type == 1) {
        setState(() {
          fromAccount = account;
          changeAccountData();
        });
      } else {
        setState(() {
          toAccount = account;
          changeAccountData();
        });
      }
    });
  }

  /// 更改账户获取账户币种合集后获取币种和市场
  void changeAccountData() async {
    final fundingCurrency =
        MSXFundingTransferRule.fixedCurrency(fromAccount, toAccount);
    if (fundingCurrency != null) {
      // 资金账户本期只转 USDT，不和现货币种列表取交集。
      setState(() {
        symbolName = "";
        currencyName = fundingCurrency;
      });
      _getAmount();
      return;
    }
    if (fromAccount != MSXTransferAccountTag.Margin.value &&
        toAccount != MSXTransferAccountTag.Margin.value) {
      setState(() {
        symbolName = "";
      });
      List<String?>? fromCurrencyList =
      await MSXTransferRepository().getAccountList(fromAccount);
      List<String?>? toCurrencyList =
      await MSXTransferRepository().getAccountList(toAccount);
      List<String?>? currencyList = fromCurrencyList!
          .where((element) => toCurrencyList!.contains(element))
          .toSet()
          .toList();
      if (currencyList.isNotEmpty) {
        currencyName = currencyList[0]?.toLowerCase();
      }
      _getAmount();
    } else {
      getMarginSymbolName();
    }
  }

  /// 获取杠杆账户的市场
  Future<void> getMarginSymbolName() async {
    // 请求市场
    var marketList = await MSXTransferRepository().getMarginSymbolList();
    // 获取账户币种列表
    List<String?>? currencyList = [];
    if (fromAccount != MSXTransferAccountTag.Margin.value) {
      currencyList = await MSXTransferRepository().getAccountList(fromAccount);
    } else {
      currencyList = await MSXTransferRepository().getAccountList(toAccount);
    }
    MSXTransferRepository()
        .getMarginAccountMarketList(marketList, currencyList)
        .then((value) {
      if (value != null && value.isNotEmpty) {
        setState(() {
          var bean = value.firstWhereOrNull((element) =>
          element.symbol?.toLowerCase() == symbolName?.toLowerCase());
          if (symbolName.isNullOrBlank) {
            ///根据币种找市场
            var market = value.firstWhereOrNull((element) =>
            element.sellCurrency?.toLowerCase() ==
                currencyName?.toLowerCase() ||
                element.buyCurrency?.toLowerCase() ==
                    currencyName?.toLowerCase());
            if (market == null) {
              symbolName = value[0].symbol?.toLowerCase();
            } else {
              symbolName = market.symbol;
              _getAmount();
              return;
            }
          } else if (bean == null) {
            symbolName = value[0].symbol?.toLowerCase();
          }
          if (currencyName?.toLowerCase() ==
              value[0].sellCurrency?.toLowerCase()) {
            if (currencyList?.contains(value[0].sellCurrency?.toLowerCase()) ==
                true) {
              currencyName = value[0].sellCurrency?.toLowerCase();
            } else if (currencyList?.contains(value[0].buyCurrency) == true) {
              currencyName = value[0].buyCurrency?.toLowerCase();
            }
          } else if (currencyName?.toLowerCase() ==
              value[0].buyCurrency?.toLowerCase()) {
            if (currencyList?.contains(value[0].buyCurrency) == true) {
              currencyName = value[0].buyCurrency?.toLowerCase();
            } else if (currencyList
                ?.contains(value[0].sellCurrency?.toLowerCase()) ==
                true) {
              currencyName = value[0].sellCurrency?.toLowerCase();
            }
          } else {
            if (currencyList?.contains(value[0].buyCurrency) == true) {
              currencyName = value[0].buyCurrency?.toLowerCase();
            } else if (currencyList
                ?.contains(value[0].sellCurrency?.toLowerCase()) ==
                true) {
              currencyName = value[0].sellCurrency?.toLowerCase();
            }
          }
          _getAmount();
        });
      }
    });
  }

  ///输入框
  void _amountAndCountChange() {
    // 输入金额
    final amountInput = _amountTextFieldController.text.doubleSubmit();
    if (amountInput.isNullOrBlank) {
      setState(() {
        ifCanTransfer = false;
      });
      return;
    }
    double input = amountInput.toDouble();
    if (toAccount == MSXTransferAccountTag.Stock.value) {
      if (input < (stockTransferLimit?.minAmount ?? 0)) {
        setState(() {
          ifCanTransfer = false;
          errorText = context
              .l10n()
              .transfer_stock_min_limit
              .format([
            '${stockTransferLimit?.minAmount?.toDecimalString()} ${currencyName
                ?.toUpperCase() ?? ''}'
          ]);
        });
        return;
      }
    }
    errorText = null;
    if (transferAmount != null &&
        transferAmount!.isNotEmpty &&
        msxMoneyCovers(transferAmount!, amountInput) &&
        (msxMoneyDecimal(amountInput) ?? Decimal.zero) > Decimal.zero) {
      setState(() {
        ifCanTransfer = true;
      });
    } else {
      setState(() {
        ifCanTransfer = false;
      });
    }
  }

  void setFromAccountTag() {
    if (fromAccount == MSXTransferAccountTag.Spot.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.Spot;
      });
    } else if (fromAccount == MSXTransferAccountTag.Margin.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.Margin;
      });
    } else if (fromAccount == MSXTransferAccountTag.USDTFutures.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.USDTFutures;
      });
    } else if (fromAccount == MSXTransferAccountTag.CeDefi.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.CeDefi;
      });
    } else if (fromAccount == MSXTransferAccountTag.MSXPay.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.MSXPay;
      });
    } else if (fromAccount == MSXTransferAccountTag.Stock.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.Stock;
      });
    } else if (fromAccount == MSXTransferAccountTag.Fund.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.Fund;
      });
    } else if (fromAccount == MSXTransferAccountTag.RwaSpot.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.RwaSpot;
      });
    } else if (fromAccount == MSXTransferAccountTag.RwaContract.value) {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.RwaContract;
      });
    } else {
      setState(() {
        fromTransferAccountTag = MSXTransferAccountTag.CoinFutures;
      });
    }
    setState(() {
      fromTransferAccountStr = fromTransferAccountTag.name(context);
    });
  }

  void setToAccountTag() async {
    if (toAccount == MSXTransferAccountTag.Spot.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.Spot;
      });
    } else if (toAccount == MSXTransferAccountTag.Margin.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.Margin;
      });
    } else if (toAccount == MSXTransferAccountTag.USDTFutures.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.USDTFutures;
      });
    } else if (toAccount == MSXTransferAccountTag.CeDefi.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.CeDefi;
      });
    } else if (toAccount == MSXTransferAccountTag.MSXPay.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.MSXPay;
      });
    } else if (toAccount == MSXTransferAccountTag.Stock.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.Stock;
      });
    } else if (toAccount == MSXTransferAccountTag.Fund.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.Fund;
      });
    } else if (toAccount == MSXTransferAccountTag.RwaSpot.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.RwaSpot;
      });
    } else if (toAccount == MSXTransferAccountTag.RwaContract.value) {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.RwaContract;
      });
    } else {
      setState(() {
        toTransferAccountTag = MSXTransferAccountTag.CoinFutures;
      });
    }
    setState(() {
      toTransferAccountStr = toTransferAccountTag.name(context);
    });
  }

  /// 获取币种资产
  void _getAmount({bool? delayed = false}) async {
    final fundingCurrency =
        MSXFundingTransferRule.fixedCurrency(fromAccount, toAccount);
    if (fundingCurrency != null) {
      currencyName = fundingCurrency;
    }
    _setCurrencyData();
    setFromAccountTag();
    setToAccountTag();
    _amountTextFieldController.text = "";
    if (fromAccount == MSXTransferAccountTag.USDTFutures.value ||
        toAccount == MSXTransferAccountTag.USDTFutures.value ||
        fromAccount == MSXTransferAccountTag.CoinFutures.value ||
        toAccount == MSXTransferAccountTag.CoinFutures.value) {
      if (!_futuresIsOpen) {
        setState(() {
          _futuresIsOpenShow = true;
        });
      } else {
        setState(() {
          _futuresIsOpenShow = false;
        });
      }
    } else {
      setState(() {
        _futuresIsOpenShow = false;
      });
    }
    if (fromAccount == MSXTransferAccountTag.Spot.value) {
      MSXTransferRepository().getSpotSingleAmount(currencyName).then((value) {
        if (value != null &&
            value.assets != null &&
            value.assets?.isNotEmpty == true) {
          setState(() {
            transferAmount = value.assets![0]?.availableAmount;
          });
        } else {
          setState(() {
            transferAmount = "0";
          });
        }
      }).onError((error, stackTrace) => null);
    } else if (fromAccount == MSXTransferAccountTag.Margin.value) {
      MSXTransferRepository()
          .getMarginAssetDataList(ifDelayed: delayed)
          .then((value) {
        if (value != null &&
            value.assets != null &&
            value.assets?.isNotEmpty == true) {
          var bean = value.assets
              ?.firstOrNullWhere((element) => element?.symbol == symbolName);
          if (bean == null) {
            setState(() {
              transferAmount = "0";
            });
          } else {
            if (bean.base?.currency == currencyName) {
              setState(() {
                transferAmount = bean.base?.availableAmount;
              });
            } else if (bean.quote?.currency == currencyName) {
              setState(() {
                transferAmount = bean.quote?.availableAmount;
              });
            }
          }
        } else {
          setState(() {
            transferAmount = "0";
          });
        }
      }).onError((error, stackTrace) {
        setState(() {
          transferAmount = "0";
        });
      });
    } else if (fromAccount == MSXTransferAccountTag.USDTFutures.value) {
      MSXTransferRepository().getUSDTFuturesAssetDataList().then((value) {
        _dealFuturesAssetData(value);
      }).onError((error, stackTrace) {
        setState(() {
          transferAmount = "0";
          transferBonus = "0";
        });
      });
    } else if (fromAccount == MSXTransferAccountTag.CeDefi.value) {
      transferAmount = "0";
      MSXWalletRepository().getOnChainTotalList().then((value) {
        for (MSXWalletOnchainListModel listModel in value ?? []) {
          if (listModel.symbol!.toLowerCase() == currencyName!.toLowerCase()) {
            setState(() {
              transferAmount = listModel.balance;
            });
            break;
          }
        }
      }).onError((error, stackTrace) {
        setState(() {
          transferAmount = "0";
          transferBonus = "0";
        });
      });
    } else if (fromAccount == MSXTransferAccountTag.MSXPay.value) {
      MSXPayRepository().requestAccountBalance().then((value) {
        if (value != null &&
            value.assets != null &&
            value.assets?.isNotEmpty == true) {
          var bean = value.assets
              ?.firstOrNullWhere((element) => element.currency == currencyName);
          if (bean == null) {
            setState(() {
              transferAmount = "0";
            });
          } else {
            if (bean.currency == currencyName) {
              setState(() {
                transferAmount = bean.availableAmount;
              });
            }
          }
        } else {
          setState(() {
            transferAmount = "0";
          });
        }
      }).onError((error, stackTree) {
        setState(() {
          transferAmount = "0";
          transferBonus = "0";
        });
      });
    } else if (fromAccount == MSXTransferAccountTag.Fund.value) {
      MSXWalletRepository().getFundAccountAvailableAmount().then((value) {
        setState(() {
          transferAmount = value ?? "0";
        });
      }).onError((error, stackTrace) {
        setState(() {
          transferAmount = "0";
        });
      });
    } else if (fromAccount == MSXTransferAccountTag.RwaSpot.value) {
      MSXWalletRepository().getRwaSpotAvailableAmount().then((value) {
        setState(() {
          transferAmount = value ?? "0";
        });
      }).onError((error, stackTrace) {
        setState(() {
          transferAmount = "0";
        });
      });
    } else if (fromAccount == MSXTransferAccountTag.RwaContract.value) {
      // 可划金额取 RWA 合约 USDT 可用余额。列表失败时按 0，避免把钱包余额划出去。
      MSXWalletRepository().getRwaContractAvailableAmount().then((value) {
        setState(() {
          transferAmount = value ?? "0";
        });
      }).onError((error, stackTrace) {
        setState(() {
          transferAmount = "0";
        });
      });
    } else if (fromAccount == MSXTransferAccountTag.Stock.value) {
      MSXStocksApi.getStockAssetData().then((value) {
        if (value != null &&
            value.isNotEmpty == true) {
          var bean = value.firstOrNullWhere((element) =>
          element.currency == currencyName);
          if (bean == null) {
            setState(() {
              transferAmount = "0";
            });
          } else {
            if (bean.currency == currencyName) {
              setState(() {
                transferAmount = bean.transferAmount;
              });
            }
          }
        } else {
          setState(() {
            transferAmount = "0";
          });
        }
      }).onError((error, stackTree) {
        setState(() {
          transferAmount = "0";
          transferBonus = "0";
        });
      });
    } else {
      MSXTransferRepository().getCoinFuturesAssetDataList().then((value) {
        _dealFuturesAssetData(value);
      }).onError((error, stackTrace) {
        setState(() {
          transferAmount = "0";
          transferBonus = "0";
        });
      });
    }
  }

  /// 处理合约资产数据
  void _dealFuturesAssetData(List<MSXWalletContractModel?>? value) {
    if (value != null) {
      var currencyBean =
      value.firstOrNullWhere((element) => element?.coin == currencyName);
      if (currencyBean != null) {
        setState(() {
          transferAmount = currencyBean.amount;
          transferBonus = currencyBean.bonus.toString();
        });
      } else {
        setState(() {
          transferAmount = "0";
          transferBonus = "0";
        });
      }
    } else {
      setState(() {
        transferAmount = "0";
        transferBonus = "0";
      });
    }
    // 请求合约持仓接口
    fetchPositionList();
  }

  /// 持仓列表
  void fetchPositionList() {
    MSXFuturesRepository(
        type: fromAccount == MSXTransferAccountTag.USDTFutures.value
            ? MSXKlineMarketType.uType
            : MSXKlineMarketType.cType)
        .allPositionList()
        .then((value) {
      /// 过滤持仓数据
      final p = value.firstWhereOrNull((e) {
        bool res =
            e.welfareAccount == false && e.positionSize.decimal > 0.decimal;
        return res;
      });
      if (p != null) {
        setState(() {
          allPositionList = value;
        });
      }
    });
  }

  /// 设置币种logo和币种精度
  void _setCurrencyData() async {
    if (toAccount == MSXTransferAccountTag.Stock.value) {
      setState(() {
        currencyPrecision = stockTransferLimit?.maxPrecision ?? 4;
      });
    } else {
      if (spotConfig == null || spotConfig?.isEmpty == true) {
        spotConfig =
        await MSXCurrencyConfigRepository().asynGetAllCurrencyConfig();
      }
      var bean = spotConfig?.firstWhereOrNull((element) =>
      element.currency?.toLowerCase() == currencyName?.toLowerCase());
      if (bean != null) {
        setState(() {
          currencyLogo = bean.logo;
          currencyPrecision = bean.maxPrecision;
        });
      }
    }
  }

  void _goHistory(BuildContext context) {
    context.push(
        MSXRouterManifest.spotFundsHistoryMain(MSXSpotFundsHistoryTag.MSXTransfer));
  }

  void _goCurrencySelect(BuildContext context) async {
    final result = await context.push(MSXRouterManifest.transferCurrencyMain(
        fromAccount ?? MSXTransferAccountTag.Spot.value,
        toAccount ?? MSXTransferAccountTag.USDTFutures.value,
        symbolName?.replaceAll("/", "_") ?? ""));
    if (!mounted) return;
    if (result is String) {
      /// 选中币种返回，更新币种数据
      setState(() {
        currencyName = result.toLowerCase();
        _getAmount();
      });
    }
  }

  void _goMarketSelect(BuildContext context) async {
    final result = await context.push(MSXRouterManifest.transferMarketMain(
        fromAccount ?? MSXTransferAccountTag.Spot.value,
        toAccount ?? MSXTransferAccountTag.USDTFutures.value));
    if (!mounted) return;
    if (result != null && result is MSXMarginSymbolModel) {
      /// 选中市场返回，更新币种数据
      /// 判断币种是否另外一个账户中
      List<String?>? currencyList = [];
      if (fromAccount != MSXTransferAccountTag.Margin.value) {
        currencyList = await MSXTransferRepository().getAccountList(fromAccount);
      } else {
        currencyList = await MSXTransferRepository().getAccountList(toAccount);
      }
      setState(() {
        symbolName = result.symbol?.toLowerCase();
        if (currencyList?.contains(result.sellCurrency) == true) {
          if (currencyName == result.sellCurrency) {
            currencyName = result.sellCurrency;
          } else if (currencyList?.contains(result.buyCurrency) == true) {
            currencyName = result.buyCurrency;
          } else {
            currencyName = result.sellCurrency;
          }
        } else {
          if (currencyList?.contains(result.buyCurrency) == true) {
            currencyName = result.buyCurrency;
          } else {
            currencyName = result.sellCurrency;
          }
        }
        _getAmount();
      });
    }
  }

  /// 请求划转
  void doTransfer() {
    final amountInput = _amountTextFieldController.text.doubleSubmit();
    var bean = MSXTransferReq(
      bizId: DateTime
          .now()
          .millisecondsSinceEpoch
          .toString(),
      from: fromAccount ?? MSXTransferAccountTag.Spot.value,
      to: toAccount ?? MSXTransferAccountTag.USDTFutures.value,
      currency: currencyName ?? "usdt",
      symbol: symbolName?.replaceAll("/", "_"),
      amount: amountInput,
    );
    EasyLoading.show();
    MSXTransferRepository().doTransfer(bean).then((value) {
      EasyLoading.dismiss();
      XCMToast.success(context
          .l10n()
          .wallet_trans_ok);

      /// 划转成功后杠杆资金后台更新不及时，需要延迟获取资金
      _getAmount(delayed: true);
      setState(() {
        ifCanTransfer = false;
        _amountTextFieldController.text = "";
      });
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
    });
  }

  /// 账户弹框里合约选项后的「未开通」标签，币币合约和 RWA 合约共用。
  Widget _notActivatedTag(BuildContext context) {
    return Container(
      height: 20,
      alignment: Alignment.center,
      padding: const EdgeInsets.only(left: 3, right: 3),
      decoration: BoxDecoration(
          color: context.cvColors().mainA10,
          borderRadius: const BorderRadius.all(Radius.circular(3))),
      child: Text(
        context.l10n().wallet_no_activated,
        style: context.font12().copyWith(
            color: context.cvColors().main,
            fontWeight: MSXFontWeightXT.medium),
      ),
    );
  }

  /// 账户弹框
  void showAccountSheet(BuildContext context, int type) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(8.0),
              topRight: Radius.circular(8.0),
            ),
            color: context
                .cvColors()
                .bgFirst,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (((type == 1 &&
                        toAccount != MSXTransferAccountTag.Spot.value) ||
                    (type == 2 &&
                        fromAccount != MSXTransferAccountTag.Spot.value)) &&
                !((type == 1 &&
                        (toAccount == MSXTransferAccountTag.RwaSpot.value ||
                            toAccount ==
                                MSXTransferAccountTag.RwaContract.value)) ||
                    (type == 2 &&
                        (fromAccount == MSXTransferAccountTag.RwaSpot.value ||
                            fromAccount ==
                                MSXTransferAccountTag.RwaContract.value))))
              InkWell(
                onTap: () {
                  _manualChangeAccount(type, MSXTransferAccountTag.Spot.value);
                  Navigator.pop(context, 'closed');
                },
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: Text(
                      context
                          .l10n()
                          .wallet_crypto_spot_account,
                      style: context.font16().copyWith(
                          color: ((type == 1 &&
                              fromAccount ==
                                  MSXTransferAccountTag.Spot.value) ||
                              (type == 2 &&
                                  toAccount ==
                                      MSXTransferAccountTag.Spot.value))
                              ? context
                              .cvColors()
                              .main
                              : context
                              .cvColors()
                              .textFirst),
                    ),
                  ),
                ),
              ),
            if ((type == 1 &&
                    (toAccount == MSXTransferAccountTag.Spot.value ||
                        toAccount == MSXTransferAccountTag.USDTFutures.value ||
                        toAccount == MSXTransferAccountTag.RwaSpot.value ||
                        toAccount == MSXTransferAccountTag.RwaContract.value)) ||
                (type == 2 &&
                    (fromAccount == MSXTransferAccountTag.Spot.value ||
                        fromAccount ==
                            MSXTransferAccountTag.USDTFutures.value ||
                        fromAccount == MSXTransferAccountTag.RwaSpot.value ||
                        fromAccount == MSXTransferAccountTag.RwaContract.value)))
              InkWell(
                onTap: () {
                  _manualChangeAccount(type, MSXTransferAccountTag.Fund.value);
                  Navigator.pop(context, 'closed');
                },
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: Text(
                      context.l10n().wallet_new_funding_account,
                      style: context.font16().copyWith(
                          color: ((type == 1 &&
                                      fromAccount ==
                                          MSXTransferAccountTag.Fund.value) ||
                                  (type == 2 &&
                                      toAccount ==
                                          MSXTransferAccountTag.Fund.value))
                              ? context.cvColors().main
                              : context.cvColors().textFirst),
                    ),
                  ),
                ),
              ),
            if (MSXFundingTransferRule.showsRwaSpotChoice(
              pickingFrom: type == 1,
              from: fromAccount,
              to: toAccount,
            ))
              InkWell(
                onTap: () {
                  _manualChangeAccount(
                      type, MSXTransferAccountTag.RwaSpot.value);
                  Navigator.pop(context, 'closed');
                },
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: Text(
                      context.l10n().wallet_rwa_spot_tab,
                      style: context.font16().copyWith(
                          color: ((type == 1 &&
                                      fromAccount ==
                                          MSXTransferAccountTag
                                              .RwaSpot.value) ||
                                  (type == 2 &&
                                      toAccount ==
                                          MSXTransferAccountTag.RwaSpot.value))
                              ? context.cvColors().main
                              : context.cvColors().textFirst),
                    ),
                  ),
                ),
              ),
            if (MSXFundingTransferRule.showsRwaContractChoice(
              pickingFrom: type == 1,
              from: fromAccount,
              to: toAccount,
            ))
              InkWell(
                onTap: () {
                  _manualChangeAccount(
                      type, MSXTransferAccountTag.RwaContract.value);
                  Navigator.pop(context, 'closed');
                },
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          context.l10n().wallet_rwa_contract_tab,
                          style: context.font16().copyWith(
                              color: ((type == 1 &&
                                          fromAccount ==
                                              MSXTransferAccountTag
                                                  .RwaContract.value) ||
                                      (type == 2 &&
                                          toAccount ==
                                              MSXTransferAccountTag
                                                  .RwaContract.value))
                                  ? context.cvColors().main
                                  : context.cvColors().textFirst),
                        ),
                        if (_rwaContractOpened == false)
                          _notActivatedTag(context),
                      ],
                    ),
                  ),
                ),
              ),
            // if ((type == 1 && toAccount != MSXTransferAccountTag.Spot.value) ||
            //     ((type == 2 && fromAccount != MSXTransferAccountTag.Spot.value)))
            //   Container(
            //     height: 0.5,
            //     decoration: BoxDecoration(
            //       color: context.cvColors().divideSecondLine,
            //     ),
            //   ),
            // if ((type == 1 && toAccount != MSXTransferAccountTag.Margin.value) ||
            //     ((type == 2 && fromAccount != MSXTransferAccountTag.Margin.value)))
            //   InkWell(
            //       onTap: () {
            //         _manualChangeAccount(type, MSXTransferAccountTag.Margin.value);
            //         Navigator.pop(context, 'closed');
            //       },
            //       child: Container(
            //         height: 60,
            //         child: Center(
            //           child: Text(
            //             context.l10n().wallet_lever_account_f,
            //             style: context.font16().copyWith(
            //                 color: ((type == 1 &&
            //                             fromAccount ==
            //                                 MSXTransferAccountTag.Margin.value) ||
            //                         (type == 2 &&
            //                             toAccount ==
            //                                 MSXTransferAccountTag.Margin.value))
            //                     ? context.cvColors().main
            //                     : context.cvColors().textFirst),
            //           ),
            //         ),
            //       )),
            // if ((type == 1 && toAccount != MSXTransferAccountTag.Margin.value) ||
            //     ((type == 2 && fromAccount != MSXTransferAccountTag.Margin.value)))
            //   Container(
            //     height: 0.5,
            //     decoration: BoxDecoration(
            //       color: context.cvColors().divideSecondLine,
            //     ),
            //   ),
            if (!((type == 1 &&
                    (toAccount == MSXTransferAccountTag.RwaSpot.value ||
                        toAccount == MSXTransferAccountTag.RwaContract.value)) ||
                (type == 2 &&
                    (fromAccount == MSXTransferAccountTag.RwaSpot.value ||
                        fromAccount ==
                            MSXTransferAccountTag.RwaContract.value))) &&
                ((type == 1 &&
                toAccount != MSXTransferAccountTag.USDTFutures.value &&
                toAccount != MSXTransferAccountTag.CoinFutures.value &&
                toAccount != MSXTransferAccountTag.CeDefi.value &&
                toAccount != MSXTransferAccountTag.Stock.value &&
                toAccount != MSXTransferAccountTag.MSXPay.value) ||
                ((type == 2 &&
                    fromAccount != MSXTransferAccountTag.USDTFutures.value &&
                    fromAccount != MSXTransferAccountTag.CoinFutures.value &&
                    fromAccount != MSXTransferAccountTag.CeDefi.value &&
                    fromAccount != MSXTransferAccountTag.Stock.value &&
                    fromAccount != MSXTransferAccountTag.MSXPay.value))))
              InkWell(
                  onTap: () {
                    _manualChangeAccount(
                        type, MSXTransferAccountTag.USDTFutures.value);
                    Navigator.pop(context, 'closed');
                  },
                  child: SizedBox(
                    height: 60,
                    child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              context
                                  .l10n()
                                  .wallet_crypto_contract_account,
                              style: context.font16().copyWith(
                                  color: ((type == 1 &&
                                      fromAccount ==
                                          MSXTransferAccountTag
                                              .USDTFutures.value) ||
                                      (type == 2 &&
                                          toAccount ==
                                              MSXTransferAccountTag
                                                  .USDTFutures.value))
                                      ? context
                                      .cvColors()
                                      .main
                                      : context
                                      .cvColors()
                                      .textFirst),
                            ),
                            if (!_futuresIsOpen) _notActivatedTag(context),
                          ],
                        )),
                  )),

            // if ((type == 1 &&
            //         toAccount != MSXTransferAccountTag.USDTFutures.value &&
            //         toAccount != MSXTransferAccountTag.CoinFutures.value) ||
            //     ((type == 2 &&
            //         fromAccount != MSXTransferAccountTag.USDTFutures.value &&
            //         fromAccount != MSXTransferAccountTag.CoinFutures.value)))
            //   Container(
            //     height: 0.5,
            //     decoration: BoxDecoration(
            //       color: context.cvColors().divideSecondLine,
            //     ),
            //   ),

            // if ((type == 1 &&
            //         toAccount != MSXTransferAccountTag.USDTFutures.value &&
            //         toAccount != MSXTransferAccountTag.CoinFutures.value) ||
            //     ((type == 2 &&
            //         fromAccount != MSXTransferAccountTag.USDTFutures.value &&
            //         fromAccount != MSXTransferAccountTag.CoinFutures.value)))
            //   InkWell(
            //       onTap: () {
            //         _manualChangeAccount(
            //             type, MSXTransferAccountTag.CoinFutures.value);
            //         Navigator.pop(context, 'closed');
            //       },
            //       child: Container(
            //         height: 60,
            //         child: Row(
            //           mainAxisAlignment: MainAxisAlignment.center,
            //           children: [
            //             Text(
            //               context.l10n().wallet_b_contract_account_f,
            //               style: context.font16().copyWith(
            //                   color: ((type == 1 &&
            //                               fromAccount ==
            //                                   MSXTransferAccountTag
            //                                       .CoinFutures.value) ||
            //                           (type == 2 &&
            //                               toAccount ==
            //                                   MSXTransferAccountTag
            //                                       .CoinFutures.value))
            //                       ? context.cvColors().main
            //                       : context.cvColors().textFirst),
            //             ),
            //             if (!_futuresIsOpen)
            //               Container(
            //                 alignment: Alignment.center,
            //                 height: 20,
            //                 padding: const EdgeInsets.only(left: 3, right: 3),
            //                 decoration: BoxDecoration(
            //                     color: context.cvColors().mainA10,
            //                     borderRadius:
            //                         const BorderRadius.all(Radius.circular(3))),
            //                 child: Text(
            //                   context.l10n().wallet_no_activated,
            //                   style: context.font12().copyWith(
            //                       color: context.cvColors().main,
            //                       fontWeight: MSXFontWeightXT.medium),
            //                 ),
            //               ),
            //           ],
            //         ),
            //       )),

            if (((type == 1 && toAccount == MSXTransferAccountTag.Spot.value) || (type == 2 && fromAccount == MSXTransferAccountTag.Spot.value)) && showOnline)
              InkWell(
                onTap: () {
                  _manualChangeAccount(type, MSXTransferAccountTag.CeDefi.value);
                  Navigator.pop(context, 'closed');
                },
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: Text(
                      context
                          .l10n()
                          .wallet_b_chain_account_f,
                      style: context.font16().copyWith(
                          color: ((type == 1 &&
                              fromAccount ==
                                  MSXTransferAccountTag.CeDefi.value) ||
                              (type == 2 &&
                                  toAccount ==
                                      MSXTransferAccountTag.CeDefi.value))
                              ? context
                              .cvColors()
                              .main
                              : context
                              .cvColors()
                              .textFirst),
                    ),
                  ),
                ),
              ),
            if (((type == 1 && toAccount == MSXTransferAccountTag.Spot.value) ||
                (type == 2 && fromAccount == MSXTransferAccountTag.Spot.value)) && showFunds)
              InkWell(
                onTap: () {
                  _manualChangeAccount(type, MSXTransferAccountTag.MSXPay.value);
                  Navigator.pop(context, 'closed');
                },
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: Text(
                      context
                          .l10n()
                          .wallet_b_jupay_account_f,
                      style: context.font16().copyWith(
                          color: ((type == 1 &&
                              fromAccount ==
                                  MSXTransferAccountTag.MSXPay.value) ||
                              (type == 2 &&
                                  toAccount ==
                                      MSXTransferAccountTag.MSXPay.value))
                              ? context
                              .cvColors()
                              .main
                              : context
                              .cvColors()
                              .textFirst),
                    ),
                  ),
                ),
              ),
            if (((type == 1 && toAccount == MSXTransferAccountTag.Spot.value && stockTransferLimit?.transferOutEnabled == true) ||
                ((type == 2 && fromAccount == MSXTransferAccountTag.Spot.value)))
                && isStockTransferEnable())
              InkWell(
                onTap: () {
                  _manualChangeAccount(type, MSXTransferAccountTag.Stock.value);
                  Navigator.pop(context, 'closed');
                },
                child: SizedBox(
                  height: 60,
                  child: Center(
                    child: Text(
                      context
                          .l10n()
                          .wallet_b_stock_account_f,
                      style: context.font16().copyWith(
                          color: ((type == 1 &&
                              fromAccount ==
                                  MSXTransferAccountTag.Stock.value) ||
                              (type == 2 &&
                                  toAccount ==
                                      MSXTransferAccountTag.Stock.value))
                              ? context
                              .cvColors()
                              .main
                              : context
                              .cvColors()
                              .textFirst),
                    ),
                  ),
                ),
              ),
            Container(
              height: 6,
              decoration: BoxDecoration(
                color: context
                    .cvColors()
                    .bgCommonQuaternary,
              ),
            ),
            InkWell(
              onTap: () {
                Navigator.pop(context, 'closed');
              },
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(0.0, 16.0, 0, 36.0),
                  child: Container(
                    width: double.infinity,
                    alignment: Alignment.center,
                    child: Text(context
                        .l10n()
                        .cancel,
                        textAlign: TextAlign.center,
                        style: context.font15().copyWith(
                            color: context
                                .cvColors()
                                .textFirst,
                            fontWeight: MSXFontWeightXT.regular)),
                  )),
            ),
          ]),
        );
      },
      backgroundColor: Colors.transparent,
    );
  }

  bool isStockTransferEnable() {
    if (stockTransferLimit == null) {
      return false;
    }
    if ((stockTransferLimit!.whiteEnabled ?? false) &&
        stockTransferLimit!.isWhite == 1) {
      return stockTransferLimit!.transferEnabled ?? false;
    } else if (stockTransferLimit!.whiteEnabled == false) {
      return stockTransferLimit!.transferEnabled ?? false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        FocusScope.of(context).requestFocus(FocusNode());
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        appBar: MSXJCAppBar(
          title: context
              .l10n()
              .wallet_transfer_f,
          titleWidget: null,
          actions: [
            InkWell(
                onTap: () => _goHistory(context),
                child: context.walletOrderHistoryImage()
            )
          ],
        ),
        body: _transferWidget(),
        bottomNavigationBar: Padding(
         padding:  const EdgeInsets.only(left: 20, right: 20, bottom: 36),
         child: MSXCommonButton(
              context.l10n().wallet_transfer_f,
              enable: ifCanTransfer,
              enableBackgroundColor: context.cvColors().btnPrimary,
              enableTextColor: context.cvColors().btnTextPrimary,
              borderRadius: 9999,
              onTap: (){
                _transferBtnClick();
              },
          ),
        )
      ),
    );
  }

  Future<void> _transferBtnClick() async {
    if (ifCanTransfer) {
      ///转出账户为合约需要二次提示
      if (fromAccount == MSXTransferAccountTag.USDTFutures.value ||
          fromAccount == MSXTransferAccountTag.CoinFutures.value) {
        /// 默认提示
        String remindContent = "";
        if ((msxMoneyDecimal(transferBonus) ?? Decimal.zero) > Decimal.zero) {
          /// 有体验金提示
          remindContent = context
              .l10n()
              .transfer_bonus_remind
              .format([
            "$transferBonus",
            "${currencyName?.toUpperCase()}"
          ]);
        } else if (allPositionList.isNotEmpty) {
          /// 有持仓提示
          remindContent =
              context
                  .l10n()
                  .transfer_remind_have_position;
        }
        if (remindContent.isNotEmpty) {
          showBasicDialog(
            context: context,
            title: context
                .l10n()
                .jc_reminder,
            content: remindContent,
            positiveText: context
                .l10n()
                .confirm,
            negativeText: context
                .l10n()
                .cancel,
            positiveOnPressed:
            MSXEventFilter.throttle('dialogPositivePress', () {
              Navigator.of(context).pop();
              doTransfer();
            }),
          );
        } else {
          doTransfer();
        }
      } else {
        if (toAccount == MSXTransferAccountTag.Stock.value) {
          bool result = await MSXStockCheckKYCController().checkKYC(context);
          if (result) {
            doTransfer();
          }
        } else {
          doTransfer();
        }
      }
    }
  }

  Widget _transferWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _accountWidget(),
              // 合约未开通提示：warning 黄条，不展示右侧关闭按钮
              if ((fromAccount == MSXTransferAccountTag.USDTFutures.value ||
                      toAccount == MSXTransferAccountTag.USDTFutures.value ||
                      fromAccount == MSXTransferAccountTag.CoinFutures.value ||
                      toAccount == MSXTransferAccountTag.CoinFutures.value) &&
                  _futuresIsOpenShow)
                Padding(
                  padding: const EdgeInsets.only(top: 12, left: 20, right: 20),
                  child: MSXReminder(
                    style: MSXReminderStyle.warning,
                    itemIcon: MSXReminderItemIcon.none,
                    width: double.infinity,
                    message: context.l10n().transfer_futures_error,
                  ),
                ),
              // RWA 合约未开通提示：样式与合约未开通黄条一致，开通状态未知时不展示
              if (MSXFundingTransferRule.showsRwaContractNotOpened(
                from: fromAccount,
                to: toAccount,
                rwaContractOpened: _rwaContractOpened,
              ))
                Padding(
                  padding: const EdgeInsets.only(top: 12, left: 20, right: 20),
                  child: MSXReminder(
                    style: MSXReminderStyle.warning,
                    itemIcon: MSXReminderItemIcon.none,
                    width: double.infinity,
                    message: context.l10n().transfer_rwa_futures_error,
                  ),
                ),
              _stockTips(),
              if (symbolName.isNotNullOrEmpty) _marketWidget(),
              _currencyWidget(),
              _assetWidget()
            ],
          ),
        ),
        Align(
            alignment: AlignmentDirectional.bottomStart,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const MSXCommonDividerLine(),
                const SizedBox(height: 12),
                Visibility(
                  visible:
                  (fromAccount == MSXTransferAccountTag.USDTFutures.value ||
                      fromAccount ==
                          MSXTransferAccountTag.CoinFutures.value) &&
                      (msxMoneyDecimal(transferBonus) ?? Decimal.zero) > Decimal.zero,
                  child: Padding(
                    padding:
                    const EdgeInsets.only(left: 20, right: 20, bottom: 12),
                    child: Text(
                      context
                          .l10n()
                          .transferred_trial_fund_tips
                          .format(
                          ["$transferBonus ${currencyName?.toUpperCase()}"]),
                      style: context.font12().copyWith(
                          fontWeight: MSXFontWeightXT.medium,
                          color: context
                              .cvColors()
                              .red),
                      textAlign: TextAlign.start,
                    ),
                  ),
                ),
              ],
            )),
      ],
    );
  }

  Widget _stockTips() {
    String tips = '';
    String url = '';
    String lang = MSXAppInfoManager().appInfo?.lang ?? '';
    if (lang.contains('zh_CN')) {
      tips = stockAllProperty?.copywritingTransfer?.zhCN ?? '';
      url = stockAllProperty?.securitiesDownload?.zhCN ?? '';
    } else if (lang.contains('zh_TW') || lang.contains('zh_HK')) {
      tips = stockAllProperty?.copywritingTransfer?.zhHK ?? '';
      url = stockAllProperty?.securitiesDownload?.zhHK ?? '';
    } else {
      tips = stockAllProperty?.copywritingTransfer?.en ?? '';
      url = stockAllProperty?.securitiesDownload?.en ?? '';
    }

    return Visibility(
      visible: stockTransferLimit?.transferOutEnabled == false &&
          stockAllProperty != null && toAccount == MSXTransferAccountTag.Stock.value,
      child: Container(
        decoration: BoxDecoration(
          color: context
              .cvColors()
              .bgOrange,
          borderRadius: const BorderRadius.all(Radius.circular(6),),
        ),
        margin: const EdgeInsets.only(left: 20, right: 20, top: 12),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SvgPicture.asset(MsximageAsset.assetSvgMsxIconsDialogInfoIcon,
              width: 20, height: 20,),
            const SizedBox(width: 8,),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(tips, style: context
                        .cvColors()
                        .textFirst
                        .s12W400, softWrap: true,
                    ),
                  ),
                  const SizedBox(height: 8,),
                  InkWell(
                    onTap: () {
                      MSXWebViewController.launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
                    },
                    child: Row(
                      children: [
                        Text(context
                            .l10n()
                            .stock_download_app, style: context
                            .cvColors()
                            .textFirst
                            .s14W500,),
                        const SizedBox(width: 4,),
                        context.walletArrowRightImage()
                      ],
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 划转账户
  Widget _accountWidget() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 15, left: 20, right: 20),
          padding:
          const EdgeInsets.only(left: 16, right: 20, top: 18, bottom: 18),
          decoration: BoxDecoration(
              color: context
                  .cvColors()
                  .bgGray,
              borderRadius: const BorderRadius.all(Radius.circular(8))),
          child: Column(
            children: [
              InkWell(
                onTap: () {
                  showAccountSheet(context, 1);
                },
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        context
                            .l10n()
                            .wallet_transfer_from,
                        style: context
                            .font12()
                            .copyWith(color: context
                            .cvColors()
                            .textSecond),
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: Text(
                        fromTransferAccountStr,
                        style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.w500,
                            color: context
                                .cvColors()
                                .textFirst),
                      ),
                    ),
                    const SizedBox(width: 8),
                    context.walletArrowRightImage()
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () {
                      if (toAccount != MSXTransferAccountTag.Stock.value) {
                        var from = fromAccount;
                        setState(() {
                          fromAccount = toAccount;
                          toAccount = from;
                          _getAmount();
                        });
                      }
                    },
                    child: context.walletTransferImage(isEnable:  toAccount != MSXTransferAccountTag.Stock.value)
                  )
                ],
              ),
              const SizedBox(height: 4),
              InkWell(
                onTap: () {
                  showAccountSheet(context, 2);
                },
                child: Row(
                  children: [
                    SizedBox(
                      width: 52,
                      child: Text(
                        context
                            .l10n()
                            .wallet_transfer_to,
                        style: context
                            .font12()
                            .copyWith(color: context
                            .cvColors()
                            .textSecond),
                      ),
                    ),
                    SizedBox(
                      width: 200,
                      child: Text(
                        toTransferAccountStr,
                        style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.w500,
                            color: context
                                .cvColors()
                                .textFirst),
                      ),
                    ),
                    const SizedBox(width: 8),
                    context.walletArrowRightImage()
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 市场
  Widget _marketWidget() {
    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20, top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context
                .l10n()
                .wallet_transfer_market_choice,
            style: context
                .font14()
                .copyWith(color: context
                .cvColors()
                .textFirst),
          ),
          InkWell(
            onTap: () {
              if (toAccount != MSXTransferAccountTag.Stock.value) {
                _goMarketSelect(context);
              }
            },
            child: Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                  color: context
                      .cvColors()
                      .bgThird,
                  borderRadius: const BorderRadius.all(Radius.circular(8))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    symbolName?.isEmpty == true
                        ? context
                        .l10n()
                        .wallet_transfer_market_choice
                        : symbolName?.replaceAll("_", "/").toUpperCase() ??
                        "--",
                    style: context.font16().copyWith(
                        color: symbolName?.isEmpty == true
                            ? context
                            .cvColors()
                            .textDisable
                            : context
                            .cvColors()
                            .textFirst,
                        fontWeight: MSXFontWeightXT.w500),
                  ),
                  Visibility(
                    visible: toAccount != MSXTransferAccountTag.Stock.value,
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsIconArrowDown,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context
                              .cvColors()
                              .iconFillColor, BlendMode.srcIn),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  /// 币种
  Widget _currencyWidget() {
    return Container(
      margin: symbolName.isNotNullOrEmpty == true
          ? const EdgeInsets.only(left: 20, right: 20, top: 10)
          : const EdgeInsets.only(left: 20, right: 20, top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context
                .l10n()
                .recharge_fast_coin_name,
            style: context
                .font14()
                .copyWith(color: context
                .cvColors()
                .textFirst),
          ),
          InkWell(
            onTap: () {
              // if (fromAccount != MSXTransferAccountTag.CeDefi.value &&
              //     toAccount != MSXTransferAccountTag.CeDefi.value) {
              //
              // }
              if (toAccount != MSXTransferAccountTag.Stock.value
                  && fromAccount != MSXTransferAccountTag.Stock.value
                  && !MSXFundingTransferRule.locksCurrency(
                      fromAccount, toAccount)) {
                _goCurrencySelect(context);
              }
            },
            child: Container(
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                  color: context
                      .cvColors()
                      .bgGray,
                  borderRadius: const BorderRadius.all(Radius.circular(8))),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    currencyName?.toUpperCase() ?? "--",
                    style: context.font16().copyWith(
                        color: context
                            .cvColors()
                            .textFirst,
                        fontWeight: MSXFontWeightXT.w500),
                  ),
                  Visibility(
                    visible: toAccount != MSXTransferAccountTag.Stock.value
                        && fromAccount != MSXTransferAccountTag.Stock.value
                        && !MSXFundingTransferRule.locksCurrency(
                            fromAccount, toAccount),
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsIconArrowDown,
                          noDark: true),
                      colorFilter: ColorFilter.mode(
                          context
                              .cvColors()
                              .iconFillColor, BlendMode.srcIn),
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  /// 资金
  Widget _assetWidget() {
    return Container(
      margin: const EdgeInsets.only(left: 20, right: 20, top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context
                .l10n()
                .wallet_transfer_amount,
            style: context
                .font14()
                .copyWith(color: context
                .cvColors()
                .textFirst),
          ),
          Container(
            margin: const EdgeInsets.only(top: 6),
            padding: const EdgeInsets.only(left: 16, right: 16),
            decoration: BoxDecoration(
              color: context
                  .cvColors()
                  .bgGray,
              borderRadius: const BorderRadius.all(
                Radius.circular(8),
              ),
              border: showStockLimitTips()
                  ? Border.all(color: context
                  .cvColors()
                  .red, width: 1)
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [

                ///金额输入框
                Expanded(
                    child: TextField(
                      controller: _amountTextFieldController,
                      keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                      maxLines: 1,
                      textInputAction: TextInputAction.next,
                      textAlign: TextAlign.start,
                      style: context.font16().copyWith(
                          color: context
                              .cvColors()
                              .textFirst,
                          fontWeight: MSXFontWeightXT.w500),
                      inputFormatters: [
                        MSXNumberTextInputFormatter(
                          decimalSeparator: MSXAppInfoManager().decimalSeparator(),
                          groupSeparator: MSXAppInfoManager().groupSeparator(),
                          decimalDigits: currencyPrecision,
                        ),
                      ],
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintStyle: context.font16().copyWith(
                            color: context
                                .cvColors()
                                .textThird,
                            fontWeight: FontWeight.w500),
                        hintText: context
                            .l10n()
                            .input_wallet_number_of_transfers,
                      ),
                    )),
                Row(
                  children: [
                    Text(
                      currencyName?.toUpperCase() ?? "BTC",
                      style: context.font16().copyWith(
                          color: context
                              .cvColors()
                              .textFirst,
                          fontWeight: MSXFontWeightXT.w500),
                    ),
                    Container(
                      width: 1,
                      height: 14,
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      color: context.cvColors().textDisable,
                    ),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _amountTextFieldController.text =
                              transferAmount ?? "0";
                        });
                        if ((msxMoneyDecimal(_amountTextFieldController.text.doubleSubmit()) ?? Decimal.zero) > Decimal.zero) {
                          setState(() {
                            ifCanTransfer = true;
                          });
                        } else {
                          setState(() {
                            ifCanTransfer = false;
                          });
                        }
                      },
                      child: Text(
                        context
                            .l10n()
                            .all,
                        style: context.cvColors().textBrand.s16W500,
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),
          const SizedBox(height: 8),
          Visibility(
            visible: showStockLimitTips(),
            child: Container(
              margin: const EdgeInsets.only(bottom: 4),
              child: Text(
                errorText ?? '',
                style: context
                    .cvColors()
                    .textError
                    .s14W400,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                context
                    .l10n()
                    .wallet_number_of_transfers,
                style: context
                    .font14()
                    .copyWith(color: context
                    .cvColors()
                    .textSecond),
              ),
              Text(
                "${transferAmount?.toDecimalString(
                    minDigits: currencyPrecision ?? 18,
                    scale: currencyPrecision ?? 18) ?? ''} ${currencyName
                    ?.toUpperCase()}",
                style: context.font14().copyWith(
                    color: context
                        .cvColors()
                        .textFirst,
                    fontWeight: FontWeight.w400),
              ),
            ],
          )
        ],
      ),
    );
  }

  bool showStockLimitTips() {
    return toAccount == MSXTransferAccountTag.Stock.value && (errorText?.isNotEmpty ?? false);
  }
}
