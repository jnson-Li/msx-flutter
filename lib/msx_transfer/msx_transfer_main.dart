import 'dart:async';

import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:dartx/dartx.dart';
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
import 'package:msx/msx_apis/msx_public/msx_futures_public_modal.dart';
import 'package:msx/msx_apis/msx_public/msx_futures_public_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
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
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_transfer/msx_funding_transfer_rule.dart';
import 'package:msx/msx_transfer/msx_transfer_account_sheet.dart';
import 'package:msx/msx_transfer/msx_transfer_amount_poller.dart';

class MSXTransferMainPage extends StatefulWidget {
  final String currencyName;
  final String symbolName;
  final String fromAccount;
  final String toAccount;
  final MSXTransferRepository? transferRepository;
  final MSXWalletRepository? walletRepository;
  final MSXFuturesPublicRepository? futuresRepository;
  final MSXCurrencyConfigRepository? currencyRepository;
  final Future<MSXStockTransferLimit?> Function()? stockTransferLimitLoader;

  const MSXTransferMainPage({Key? key,
    required this.currencyName,
    required this.symbolName,
    required this.fromAccount,
    required this.toAccount,
    this.transferRepository,
    this.walletRepository,
    this.futuresRepository,
    this.currencyRepository,
    this.stockTransferLimitLoader})
      : super(key: key);

  @override
  State<MSXTransferMainPage> createState() => MSX_TransferMainPageState();
}

class MSX_TransferMainPageState extends State<MSXTransferMainPage>
    with WidgetsBindingObserver {
  MSXTransferRepository get _transferRepository =>
      widget.transferRepository ?? MSXTransferRepository();
  MSXWalletRepository get _walletRepository =>
      widget.walletRepository ?? MSXWalletRepository();
  MSXFuturesPublicRepository get _futuresRepository =>
      widget.futuresRepository ?? MSXFuturesPublicRepository();
  MSXCurrencyConfigRepository get _currencyRepository =>
      widget.currencyRepository ?? MSXCurrencyConfigRepository();

  /// 可转数量请求序号。账户、币种切换或新请求发出后，旧请求的返回结果会被丢弃。
  int _amountRequestId = 0;

  /// App 是否在前台。切到后台时暂停轮询，回到前台后恢复。
  bool _appResumed = true;

  /// 可转数量 3 秒轮询。页面销毁时在 dispose 中停止。
  late final MSXTransferAmountPoller _amountPoller = MSXTransferAmountPoller(
    refresh: _refreshTransferAmountByPolling,
    shouldRefresh: _canPollTransferAmount,
  );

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
  String? errorText;

  @override
  void initState() {
    super.initState();
    // 监听 App 前后台，后台时暂停可转数量轮询。
    WidgetsBinding.instance.addObserver(this);
    _amountPoller.start();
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

  }

  /// 获取现货币种配置，需要通过接口获取，通过获取本地方法获取首页买币进入获取的为空
  Future<void> getSpotCurrency() async {
    spotConfig = await _currencyRepository.asynGetAllCurrencyConfig();
    if (spotConfig != null && spotConfig!.isNotEmpty) {
      for (var element in spotConfig!) {
        spotCurrencyList?.add(element.currency);
      }
    }
  }

  Future<void> getStockTransferConfig() async {
    stockTransferLimit = await (widget.stockTransferLimitLoader ??
        MSXStocksApi.getStockTransferLimit)();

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

  /// 是否是「合约未开通」业务错误。作为错误处理器返回 true 表示已处理，不弹全局提示。
  static bool _isContractNotOpenError(MSXJCBizError error) {
    return error.code == 'contract_not_open' ||
        error.message == 'contract_not_open' ||
        error.mc == 'contract_not_open';
  }

  /// 是否为币币 U/币本位合约账户（不含 RWA 合约）。
  static bool _isClassicFuturesAccount(String? account) {
    return account == MSXTransferAccountTag.USDTFutures.value ||
        account == MSXTransferAccountTag.CoinFutures.value;
  }

  /// 转出账户是币币合约且未开通时，不再请求余额/持仓。
  /// 页面黄条已承接未开通状态；继续请求只会反复触发全局 toast。
  bool get _shouldSkipClassicFuturesAmountRequest =>
      _isClassicFuturesAccount(fromAccount) && !_futuresIsOpen;

  /// 转出账户是 RWA 合约且尚未确认已开通时，不再请求余额。
  /// null（查询中/失败）与 false 都短路，避免状态落地前打出失败接口弹 toast；
  /// 开通状态查询完成后会再刷新一次可转数量。
  bool get _shouldSkipRwaContractAmountRequest =>
      fromAccount == MSXTransferAccountTag.RwaContract.value &&
      _rwaContractOpened != true;

  /// 合约开通币种和杠杆币种
  Future _getCurrencyList() async {
    bool? isOpen;
    try {
      final infoBean = await _futuresRepository.getContractState(
        futuresTypeApi: "future-u",
        // 未开通可能直接返回 contract_not_open，页面用「未开通」标签承接，不弹全局 toast。
        apiErrorHandler: _isContractNotOpenError,
      );
      // 只认 open 字段；rwaOpen 属于 RWA 合约，不能用来判断币币合约。
      isOpen = MSXContractAccountInfo.openStatusOf(infoBean);
    } catch (error, stackTrace) {
      if (error is MSXJCBizError && _isContractNotOpenError(error)) {
        isOpen = false;
      } else {
        debugPrint(
          'MSXTransferMainPage contract open state failed: ${error.runtimeType}\n$stackTrace',
        );
      }
    }
    if (!mounted) {
      return;
    }
    // 状态未知（查询失败或 open 字段异常）按未开通处理：划转页宁可不放行合约账户，
    // 也不能把未知当成已开通，让用户进入未开通账户的划转流程。
    setState(() {
      _futuresIsOpen = isOpen ?? false;
    });
    _changeAccount();
  }

  /// App 切后台时暂停轮询，回到前台后立即补刷新一次并恢复。
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _appResumed) {
      return;
    }
    _appResumed = resumed;
    if (resumed) {
      _amountPoller.start(refreshImmediately: true);
    } else {
      _amountPoller.stop();
    }
  }

  @override
  void dispose() {
    // 页面销毁：停止轮询、移除前后台监听、释放输入框控制器，并让在途请求结果失效。
    _amountRequestId++;
    _amountPoller.stop();
    WidgetsBinding.instance.removeObserver(this);
    _amountTextFieldController.removeListener(_amountAndCountChange);
    _amountTextFieldController.dispose();
    super.dispose();
  }

  /// RWA 合约开通状态，用于账户弹框标签和黄条提示。查询失败保持 null，不把失败当成未开通。
  /// 状态落地后若转出是 RWA 合约，再刷新可转数量：未开通短路，已开通才请求余额。
  Future<void> _getRwaContractOpenState() async {
    try {
      final account = await _walletRepository.getRwaContractAccountInfo();
      if (!mounted) {
        return;
      }
      setState(() {
        _rwaContractOpened =
            MSXRwaContractBalanceDisplay.isAccountOpened(account);
      });
      if (fromAccount == MSXTransferAccountTag.RwaContract.value) {
        // 只刷新数量，不清输入框；避免开通状态晚于账户初始化时冲掉用户输入。
        unawaited(_loadTransferAmount(delayed: false, polling: false));
      }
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
      } else if (toAccount == MSXTransferAccountTag.Stock.value) {
        setState(() {
          _setToAccountData(MSXTransferAccountTag.Stock.value);
        });
      } else if (toAccount == MSXTransferAccountTag.Fund.value) {
        // 资金账户不能被后面的合约默认分支改掉。
        _setToAccountData(MSXTransferAccountTag.Fund.value);
      } else if (toAccount == MSXTransferAccountTag.RwaSpot.value ||
          toAccount == MSXTransferAccountTag.RwaContract.value) {
        // 币币现货可直接划转到 RWA 现货、RWA 合约，保留目标账户，币种固定 USDT。
        currencyName = MSXFundingTransferRule.currency;
        _setToAccountData(toAccount!);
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
      ///合约之间不能划转（RWA 账户除外）
      if (toAccount == MSXTransferAccountTag.CoinFutures.value) {
        setState(() {
          toAccount = MSXTransferAccountTag.Spot.value;
        });
      }
      if (toAccount == MSXTransferAccountTag.Fund.value ||
          toAccount == MSXTransferAccountTag.RwaSpot.value ||
          toAccount == MSXTransferAccountTag.RwaContract.value) {
        // 资金账户、RWA 现货、RWA 合约只划转 USDT。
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
    } else if (fromAccount == MSXTransferAccountTag.Stock.value) {
      // 股票只和现货对向。转入不是现货时改回现货，避免掉进币本位回退把转出账户改掉。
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

  /// 币种是否在U本位合约中
  Future<bool> _ifExistUSDTList() async {
    if (usdtCurrencyList == null || usdtCurrencyList?.isEmpty == true) {
      usdtCurrencyList =
      await _transferRepository.getFuturesUsdtSupportCoinList();
    }
    return usdtCurrencyList?.contains(currencyName) ?? false;
  }

  /// 币种是否在币本位合约中
  Future<bool> _ifExistCoinList() async {
    if (coinCurrencyList == null || coinCurrencyList?.isEmpty == true) {
      coinCurrencyList =
      await _transferRepository.getFuturesCoinSupportCoinList();
    }
    return coinCurrencyList?.contains(currencyName) ?? false;
  }

  /// 币种是否在杠杆中
  Future<bool> _ifExistMarginList() async {
    if (marginCurrencyList == null || marginCurrencyList?.isEmpty == true) {
      var list = await _transferRepository.getMarginSymbolList();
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
      await _transferRepository.getAccountList(fromAccount);
      List<String?>? toCurrencyList =
      await _transferRepository.getAccountList(toAccount);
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
    var marketList = await _transferRepository.getMarginSymbolList();
    // 获取账户币种列表
    List<String?>? currencyList = [];
    if (fromAccount != MSXTransferAccountTag.Margin.value) {
      currencyList = await _transferRepository.getAccountList(fromAccount);
    } else {
      currencyList = await _transferRepository.getAccountList(toAccount);
    }
    _transferRepository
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
    final input = msxMoneyDecimal(amountInput);
    if (toAccount == MSXTransferAccountTag.Stock.value) {
      final minimum = msxMoneyDecimal(stockTransferLimit?.minAmount);
      if (input != null && minimum != null && input < minimum) {
        setState(() {
          ifCanTransfer = false;
          errorText = context
              .l10n()
              .transfer_stock_min_limit
              .format([
            '${minimum.toString().toDecimalString()} ${currencyName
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
        input != null && input > Decimal.zero) {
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
    // 首次加载：失败时可转数量置 0，避免沿用上一个账户的余额。
    _loadTransferAmount(delayed: delayed ?? false, polling: false);
  }

  /// 轮询刷新可转数量：只更新数值，不清输入框、不改账户标签、不拉持仓。
  /// 失败时保留上一次余额，等待下个周期重试。
  Future<void> _refreshTransferAmountByPolling() {
    return _loadTransferAmount(delayed: false, polling: true);
  }

  /// 判断当前页面是否在最上层且 App 在前台。
  /// 被币种选择页、历史记录页、账户弹层盖住或 App 切后台时不刷新。
  bool _canPollTransferAmount() {
    if (!mounted || !_appResumed) {
      return false;
    }
    return ModalRoute.of(context)?.isCurrent ?? false;
  }

  /// 请求转出账户的可转数量。
  /// [polling] 为 true 时来自 3 秒轮询：失败保留旧值，且不拉取持仓列表。
  /// 每次请求带序号，账户或币种切换后返回的旧请求结果会被丢弃，避免覆盖新结果。
  Future<void> _loadTransferAmount({
    required bool delayed,
    required bool polling,
  }) async {
    final requestId = ++_amountRequestId;
    // 请求发出时的账户和币种，返回后用来确认页面状态没有变化。
    final requestFrom = fromAccount;
    final requestCurrency = currencyName;
    final requestSymbol = symbolName;

    bool isStale() =>
        !mounted ||
        requestId != _amountRequestId ||
        requestFrom != fromAccount ||
        requestCurrency != currencyName ||
        requestSymbol != symbolName;

    /// 更新可转数量并按需重新校验已输入的金额。
    void applyAmount(String? amount, {String? bonus}) {
      if (isStale()) {
        return;
      }
      setState(() {
        transferAmount = amount;
        if (bonus != null) {
          transferBonus = bonus;
        }
      });
      if (polling) {
        // 余额变化后重新判断“能否划转”，输入为空时该方法直接返回。
        _amountAndCountChange();
      }
    }

    /// 请求失败：首次加载置 0，轮询保留上一次余额。
    void applyFailure({bool resetBonus = false}) {
      if (polling || isStale()) {
        return;
      }
      setState(() {
        transferAmount = "0";
        if (resetBonus) {
          transferBonus = "0";
        }
      });
    }

    // 币币合约未开通：可转数量按 0，跳过 balance/position，避免全局 toast。
    // 轮询同样跳过，防止每 3 秒重复打失败接口。
    if (_shouldSkipClassicFuturesAmountRequest) {
      if (!polling) {
        applyAmount("0", bonus: "0");
      }
      return;
    }

    // RWA 合约尚未确认已开通：可转数量按 0，跳过余额请求，避免「RWA合约未开通」toast。
    if (_shouldSkipRwaContractAmountRequest) {
      if (!polling) {
        applyAmount("0");
      }
      return;
    }

    if (fromAccount == MSXTransferAccountTag.Spot.value) {
      try {
        final value =
            await _transferRepository.getSpotSingleAmount(currencyName);
        if (value != null &&
            value.assets != null &&
            value.assets?.isNotEmpty == true) {
          applyAmount(value.assets![0]?.availableAmount);
        } else if (value == null) {
          applyFailure();
        } else {
          applyAmount("0");
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage spot amount failed: ${error.runtimeType}\n$stackTrace',
        );
      }
    } else if (fromAccount == MSXTransferAccountTag.Margin.value) {
      try {
        final value = await _transferRepository
            .getMarginAssetDataList(ifDelayed: delayed);
        if (value != null &&
            value.assets != null &&
            value.assets?.isNotEmpty == true) {
          var bean = value.assets
              ?.firstOrNullWhere((element) => element?.symbol == symbolName);
          if (bean == null) {
            applyAmount("0");
          } else {
            if (bean.base?.currency == currencyName) {
              applyAmount(bean.base?.availableAmount);
            } else if (bean.quote?.currency == currencyName) {
              applyAmount(bean.quote?.availableAmount);
            }
          }
        } else if (value == null) {
          applyFailure();
        } else {
          applyAmount("0");
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage margin amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure();
      }
    } else if (fromAccount == MSXTransferAccountTag.USDTFutures.value) {
      try {
        final value = await _transferRepository.getUSDTFuturesAssetDataList();
        _dealFuturesAssetData(value, applyAmount, isStale, polling);
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage usdt futures amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure(resetBonus: true);
      }
    } else if (fromAccount == MSXTransferAccountTag.CeDefi.value) {
      if (!polling) {
        transferAmount = "0";
      }
      try {
        final value = await _walletRepository.getOnChainTotalList();
        for (MSXWalletOnchainListModel listModel in value ?? []) {
          if (listModel.symbol!.toLowerCase() == currencyName!.toLowerCase()) {
            applyAmount(listModel.balance);
            break;
          }
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage onchain amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure(resetBonus: true);
      }
    } else if (fromAccount == MSXTransferAccountTag.Fund.value) {
      try {
        final value = await _walletRepository.getFundAccountAvailableAmount();
        if (value == null) {
          // 接口没有返回余额：首次加载按 0，轮询保留上一次余额。
          applyFailure();
        } else {
          applyAmount(value);
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage fund amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure();
      }
    } else if (fromAccount == MSXTransferAccountTag.RwaSpot.value) {
      try {
        final value = await _walletRepository.getRwaSpotAvailableAmount();
        if (value == null) {
          // 接口没有返回余额：首次加载按 0，轮询保留上一次余额。
          applyFailure();
        } else {
          applyAmount(value);
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage rwa spot amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure();
      }
    } else if (fromAccount == MSXTransferAccountTag.RwaContract.value) {
      // 可划金额取 RWA 合约 USDT 的 transferBalance，缺失时退回 availableBalance。
      // 列表失败时首次按 0，避免把钱包余额划出去；轮询失败保留上一次余额。
      try {
        final value =
            await _walletRepository.getRwaContractAvailableAmount();
        if (value == null) {
          // 接口没有返回余额：首次加载按 0，轮询保留上一次余额。
          applyFailure();
        } else {
          applyAmount(value);
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage rwa contract amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure();
      }
    } else if (fromAccount == MSXTransferAccountTag.Stock.value) {
      try {
        final value = await MSXStocksApi.getStockAssetData();
        if (value != null && value.isNotEmpty == true) {
          var bean = value
              .firstOrNullWhere((element) => element.currency == currencyName);
          if (bean == null) {
            applyAmount("0");
          } else {
            applyAmount(bean.transferAmount);
          }
        } else if (value == null) {
          applyFailure(resetBonus: true);
        } else {
          applyAmount("0");
        }
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage stock amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure(resetBonus: true);
      }
    } else {
      try {
        final value = await _transferRepository.getCoinFuturesAssetDataList();
        _dealFuturesAssetData(value, applyAmount, isStale, polling);
      } catch (error, stackTrace) {
        debugPrint(
          'MSXTransferMainPage coin futures amount failed: ${error.runtimeType}\n$stackTrace',
        );
        applyFailure(resetBonus: true);
      }
    }
  }

  /// 处理合约资产数据。
  /// 可转数量优先取 transferBalance，缺失时退回 amount；轮询时不重复拉取持仓列表。
  void _dealFuturesAssetData(
    List<MSXWalletContractModel?>? value,
    void Function(String? amount, {String? bonus}) applyAmount,
    bool Function() isStale,
    bool polling,
  ) {
    if (value != null) {
      var currencyBean =
          value.firstOrNullWhere((element) => element?.coin == currencyName);
      if (currencyBean != null) {
        applyAmount(
          currencyBean.transferableAmount,
          bonus: currencyBean.bonus.toString(),
        );
      } else {
        applyAmount("0", bonus: "0");
      }
    } else if (!polling) {
      // 接口无数据：首次加载置 0；轮询保留上一次余额。
      applyAmount("0", bonus: "0");
    }
    // 请求合约持仓接口，仅首次加载拉取；结果已过期时不再请求。
    if (!polling && !isStale()) {
      fetchPositionList();
    }
  }

  /// 持仓列表。未开通时不请求，页面黄条已提示开通。
  void fetchPositionList() {
    if (_shouldSkipClassicFuturesAmountRequest) {
      return;
    }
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
        await _currencyRepository.asynGetAllCurrencyConfig();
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

  /// 右上角记录入口：进入新版资金记录页并直接定位到「划转」Tab。
  void _goHistory(BuildContext context) {
    pushNewFundingHistory(context, initialTab: MSXFundingHistoryTab.transfer);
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
        currencyList = await _transferRepository.getAccountList(fromAccount);
      } else {
        currencyList = await _transferRepository.getAccountList(toAccount);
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
    _transferRepository.doTransfer(bean).then((value) {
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

  /// 账户弹框选中项文字色，与划转页「全部」一致，避免 main 荧光绿在白底难辨。
  Color _accountSheetSelectedColor(BuildContext context) =>
      context.cvColors().textBrand;

  /// 账户弹框里合约选项后的「未开通」标签，币币合约和 RWA 合约共用。
  /// 背景用 mainA40，避免 mainA10 在白底几乎看不见；左侧留 6pt 与账户名分开。
  Widget _notActivatedTag(BuildContext context) {
    return Container(
      height: 20,
      alignment: Alignment.center,
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
          color: context.cvColors().mainA40,
          borderRadius: const BorderRadius.all(Radius.circular(3))),
      child: Text(
        context.l10n().wallet_no_activated,
        style: context.font12().copyWith(
            color: _accountSheetSelectedColor(context),
            fontWeight: MSXFontWeightXT.medium),
      ),
    );
  }

  /// 新版选择账户浮层：左对齐列表 + 灰标签「未开通」+ 选中对勾，对齐 Figma。
  /// 旧 [showAccountSheet] 保留不改，供对照或回退。
  void showNewTransferAccountSheet(BuildContext context, int type) {
    final current =
        type == 1 ? fromAccount : toAccount;
    final options = <MSXTransferAccountOption>[];

    void addOption(
      String accountValue,
      String label, {
      bool showNotActivatedTag = false,
    }) {
      options.add(MSXTransferAccountOption(
        accountValue: accountValue,
        label: label,
        showNotActivatedTag: showNotActivatedTag,
        selected: current == accountValue,
      ));
    }

    // 可见项规则与旧 showAccountSheet 保持一致，仅换展示样式。
    if ((type == 1 && toAccount != MSXTransferAccountTag.Spot.value) ||
        (type == 2 && fromAccount != MSXTransferAccountTag.Spot.value)) {
      addOption(
        MSXTransferAccountTag.Spot.value,
        context.l10n().wallet_crypto_spot_account,
      );
    }
    if ((type == 1 &&
            (toAccount == MSXTransferAccountTag.Spot.value ||
                toAccount == MSXTransferAccountTag.USDTFutures.value ||
                toAccount == MSXTransferAccountTag.RwaSpot.value ||
                toAccount == MSXTransferAccountTag.RwaContract.value)) ||
        (type == 2 &&
            (fromAccount == MSXTransferAccountTag.Spot.value ||
                fromAccount == MSXTransferAccountTag.USDTFutures.value ||
                fromAccount == MSXTransferAccountTag.RwaSpot.value ||
                fromAccount == MSXTransferAccountTag.RwaContract.value))) {
      addOption(
        MSXTransferAccountTag.Fund.value,
        context.l10n().wallet_new_funding_account,
      );
    }
    if (MSXFundingTransferRule.showsRwaSpotChoice(
      pickingFrom: type == 1,
      from: fromAccount,
      to: toAccount,
    )) {
      addOption(
        MSXTransferAccountTag.RwaSpot.value,
        context.l10n().wallet_rwa_spot_tab,
      );
    }
    if (MSXFundingTransferRule.showsRwaContractChoice(
      pickingFrom: type == 1,
      from: fromAccount,
      to: toAccount,
    )) {
      addOption(
        MSXTransferAccountTag.RwaContract.value,
        context.l10n().wallet_rwa_contract_tab,
        showNotActivatedTag: _rwaContractOpened == false,
      );
    }
    if ((type == 1 &&
            toAccount != MSXTransferAccountTag.USDTFutures.value &&
            toAccount != MSXTransferAccountTag.CoinFutures.value &&
            toAccount != MSXTransferAccountTag.CeDefi.value &&
            toAccount != MSXTransferAccountTag.Stock.value) ||
        (type == 2 &&
            fromAccount != MSXTransferAccountTag.USDTFutures.value &&
            fromAccount != MSXTransferAccountTag.CoinFutures.value &&
            fromAccount != MSXTransferAccountTag.CeDefi.value &&
            fromAccount != MSXTransferAccountTag.Stock.value)) {
      addOption(
        MSXTransferAccountTag.USDTFutures.value,
        context.l10n().wallet_crypto_contract_account,
        showNotActivatedTag: !_futuresIsOpen,
      );
    }
    if (((type == 1 && toAccount == MSXTransferAccountTag.Spot.value) ||
            (type == 2 && fromAccount == MSXTransferAccountTag.Spot.value)) &&
        showOnline) {
      addOption(
        MSXTransferAccountTag.CeDefi.value,
        context.l10n().wallet_b_chain_account_f,
      );
    }
    if (((type == 1 &&
                toAccount == MSXTransferAccountTag.Spot.value &&
                stockTransferLimit?.transferOutEnabled == true) ||
            (type == 2 && fromAccount == MSXTransferAccountTag.Spot.value)) &&
        isStockTransferEnable()) {
      addOption(
        MSXTransferAccountTag.Stock.value,
        context.l10n().wallet_b_stock_account_f,
      );
    }

    showMSXTransferAccountSheet(
      context,
      options: options,
      onSelected: (account) => _manualChangeAccount(type, account),
    );
  }

  /// 账户弹框（旧版居中选项样式，保留不改）。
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
            // 币币现货选项：对侧不是币币现货时展示（对侧为 RWA 现货、RWA 合约时同样可选）。
            if ((type == 1 &&
                    toAccount != MSXTransferAccountTag.Spot.value) ||
                (type == 2 &&
                    fromAccount != MSXTransferAccountTag.Spot.value))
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
                              ? _accountSheetSelectedColor(context)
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
                              ? _accountSheetSelectedColor(context)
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
                              ? _accountSheetSelectedColor(context)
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
                                  ? _accountSheetSelectedColor(context)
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
            // U 本位合约选项：对侧是 RWA 现货、RWA 合约时同样可选；对侧是合约、链上、股票时隐藏。
            if ((type == 1 &&
                toAccount != MSXTransferAccountTag.USDTFutures.value &&
                toAccount != MSXTransferAccountTag.CoinFutures.value &&
                toAccount != MSXTransferAccountTag.CeDefi.value &&
                toAccount != MSXTransferAccountTag.Stock.value) ||
                ((type == 2 &&
                    fromAccount != MSXTransferAccountTag.USDTFutures.value &&
                    fromAccount != MSXTransferAccountTag.CoinFutures.value &&
                    fromAccount != MSXTransferAccountTag.CeDefi.value &&
                    fromAccount != MSXTransferAccountTag.Stock.value)))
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
                                      ? _accountSheetSelectedColor(context)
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
                              ? _accountSheetSelectedColor(context)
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
                              ? _accountSheetSelectedColor(context)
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
                  showNewTransferAccountSheet(context, 1);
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
                  showNewTransferAccountSheet(context, 2);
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
