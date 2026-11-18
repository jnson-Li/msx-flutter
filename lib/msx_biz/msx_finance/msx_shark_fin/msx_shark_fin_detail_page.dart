import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:async';

import 'package:dartx/dartx.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_basic_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_add_balance_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_current_bug_progress_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_finance_general_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_bottom_btn_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_time_axis_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_subscription_amount_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_overview_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_shark_fin_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_countdown_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_extension/msx_shark_fin_product_extension.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_model/msx_shark_fin_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_shark_fin_success_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_auto_purchase_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_income_chart_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_income_rule_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_product_grid_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_widgets/msx_shark_fin_reference_income_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFinanceSharkFinDetailPage extends ConsumerStatefulWidget {
  const MSXFinanceSharkFinDetailPage({
    super.key,
    this.product,
    this.productList,
    this.target,
    this.optionSide,
  });

  // 选中的产品
  final MSXFinancialProduct? product;
  // 产品列表
  final List<MSXFinancialProduct>? productList;
  // 目标币种
  final String? target;
  // 涨跌方向
  final String? optionSide;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceSharkFinDetailPageState();
}

class MSX_FinanceSharkFinDetailPageState extends ConsumerState<MSXFinanceSharkFinDetailPage>
    with LifecycleAware, LifecycleMixin {
  late MSXFinancialProduct _product;
  List<MSXFinancialProduct> _productList = [];

  final RefreshController _refreshController = RefreshController(initialRefresh: false);
  final TextEditingController _textController = TextEditingController();

  /// 底部按钮是否可以点击
  late bool _isEnable = false;
  // 输入框的错误提示
  late String _errorTips = "";

  /// 是否选择了隐私协议
  late bool _isSelected = false;
  // 是否开启自动申购
  bool _isAutoBuy = false;
  // 已持仓数量
  String? _position;
  // 续投数量
  MSXSharkFinReinvestHttp? _reinvestHttp;
  // 剩余可投数量
  Decimal _surplusNum = Decimal.zero;

  int get _precision {
    return _product.currencyPrecision.toInt();
  }

  String get _currency {
    return _product.currency.toUpperCase();
  }

  // 鲨鱼鳍数据
  MSXSharkDetail? _sharkDetail;

  // 可用余额
  MSXWalletSpotViewModel? _spotBalanceList;
  String get _availableBlance {
    return _spotBalanceList?.assets
            ?.firstWhereOrNull(
              (e) => e?.currency == _currency.toLowerCase(),
            )
            ?.availableAmount ??
        "0";
  }

  /// 鲨鱼鳍表格UI数据
  MSXSharkFinIncomeChartUI get _chartUIData {
    final detail = _product;

    final chartData = MSXSharkFinIncomeChartUI(
      coin: _product.target,
      isUp: _product.optionSide == "CALL",
      baseApy: _product.baseApy.toDouble(),
      minApy: detail.minApy,
      maxApy: detail.maxApy,
      minPrice: detail.minPrice,
      maxPrice: detail.maxPrice,
      clearingPrice: _sharkDetail?.clearingPrice,
      duration: detail.duration.toDouble(),
    );
    return chartData;
  }

  // 是否展开收益计算
  bool _isExpandIncomeMathWidget = false;
  // 是否需要刷新
  bool _needFetchData = false;

  /// 鲨鱼鳍数据timer: 1分钟更新一次 (有清算价格, 年化范围)
  Timer? _timer;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.visible:
        // 更新数据
        if (_needFetchData) {
          _refreshAllData();
          _needFetchData = false;
        }
        break;
      case LifecycleEvent.invisible:
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    super.dispose();
    _timer?.cancel();
    _timer = null;
  }

  @override
  void initState() {
    super.initState();

    _textController.addListener(() {
      _checkButtonStatus();
    });

    _timer = Timer.periodic(const Duration(seconds: 1 * 60), (timer) {
      _fetchSharkDetail();
    });

    // 获取现货币种余额
    _fetchBalance();

    // 路由处理,请求接口数据
    if (widget.productList == null || widget.productList?.isEmpty == true) {
      EasyLoading.show();
      _fetchProductList();
      return;
    }
    _productList = widget.productList ?? [];
    if (widget.product == null) {
      _product = _productList.first;
    } else {
      _product = widget.product!;
    }
    _fetchSharkDetail();
    _fetchPosition();
    Future.delayed(const Duration(milliseconds: 500)).then((value) => _checkButtonStatus());
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        appBar: _appBar(),
        body: _productList.isEmpty ? Container() : _getBody(),
      ),
    );
  }

  // 请求下单(申购)接口
  void _fetchAddOrder() async {
    if (_isEnable == false) {
      return;
    }
    Decimal amount = _textController.text.decimal;
    if (amount == 0.decimal) {
      return;
    }
    if (_isSelected == false) {
      return;
    }

    Decimal purchaseAmount = Decimal.parse(amount.toString());

    MSXLoading.show();
    MSXFinanceOverviewRepository()
        .addOrder(
      productId: _product.id,
      amount: amount.toString(),
      currency: _product.currency,
      reInvest: _isAutoBuy,
    )
        .then((value) {
      MSXLoading.dismiss();
      // 返回时需要刷新数据
      _needFetchData = true;
      // 更细新用户状态
      if (_product.isNewbie) {
        ref.read(isNotNewUserProvider.notifier).update((state) => true);
      }
      Navigator.push(
        context,
        MSXPerformancePageRoute(
            builder: (context) => MSXSharkFinSuccessPage(
                  amount: purchaseAmount,
                  product: _product,
                  onTapBuy: () {
                    // _getFinanceProductById();
                  },
                )),
      );
    }).onError((error, stackTrace) {
      if (error is MSXJCBizError && error.code.isEmpty) {
        if (_product.isNewbie && ref.read(isNotNewUserProvider) == true) {
          MSXLoading.dismiss();
          XCMToast.error(context.l10n().newbie_only_tips);
          return;
        }
        MSXLoading.dismiss();
        XCMToast.error(context.l10n().failed);
      } else {
      }
    });
  }

  // 可用余额
  void _fetchBalance() async {
    //获取当前折合币种
    final convertCoin = MSXConvertRepository().currency;
    MSXWalletRepository().getSpotAssetData(convert: convertCoin, currencies: '').then((value) {
      setState(() {
        _spotBalanceList = value;
      });
    });
  }

  // 用户持仓, 续投数量
  void _fetchPosition() {
    MSXFinanceOverviewRepository().productPosition(productId: _product.id).then((value) {
      setState(() {
        _position = value;
      });
    });
    MSXSharkFinAutoReinvest.getSharkFinReinvest(productId: _product.id.toString()).then((value) {
      setState(() {
        _reinvestHttp = value;
      });
    });
  }

  // 获取鲨鱼鳍
  void _fetchSharkDetail() {
    final ids = _product.id.toString();
    MSXFinanceSharkFinRepository().getSharkDetail(ids).then((value) {
      if (value.isNotEmpty) {
        setState(() {
          _sharkDetail = value.first;
        });
      }
    });
  }

  /// 刷新当前页
  Future<void> _fetchProductList() async {
    MSXFinanceSharkFinRepository().getProducts(status: MSXJCNewCoinMineType.PENDING.value).then((value) {
      EasyLoading.dismiss();
      if (value.isEmpty) {
        // 产品未找到（后台隐藏产品或其他原因），跳转到理财总览
        context.replace(MSXFinanceRouters.financeSharkFinPage);
        return;
      }
      final list = value.first.allProducts;
      if (list.isNotEmpty) {
        final p = list.firstOrNullWhere((e) => e.id == _product.id);
        if (p != null) {
          _productList = list;
          _updateProduct(p);
        } else {
          // 产品未找到（后台隐藏产品或其他原因），跳转到鲨鱼鳍首页
          context.replace(MSXFinanceRouters.financeSharkFinPage);
        }
      } else {
        // 产品未找到（后台隐藏产品或其他原因），跳转到鲨鱼鳍首页
        context.replace(MSXFinanceRouters.financeSharkFinPage);
      }
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
    });
  }

  void _updateProduct(MSXFinancialProduct? p) {
    if (p == null) {
      return;
    }
    _product = p;
    _fetchPosition();
    _fetchSharkDetail();
    setState(() {
    });
    Future.delayed(const Duration(milliseconds: 500)).then((value) => _checkButtonStatus());
  }

  /// 下拉刷新/路由请求
  void _refreshAllData() {
    _fetchProductList();
    _fetchBalance();
    _fetchSharkDetail();
  }

  // 点击头部产品
  void _onTapProductItem(int index) async {
    final target = _productList[index];
    if (target != _product) {
      _textController.text = "";
      setState(() {
        _position = null;
      });
    }
    _updateProduct(target);
  }

  // 检查按钮的状态
  void _checkButtonStatus() {
    String error = "";
    bool res = true;
    if (_product.isCanBuy() == false) {
      res = false;
    }

    Decimal amount = _textController.text.decimal;

    Decimal singleMin = _product.singleMin.decimal;
    Decimal singleMax = _product.singleMax.decimal;
    // Decimal surplusInvestment = double.infinity.decimal;

    if (_textController.text.isEmpty) {
      // 没有数量
      error = "";
      res = false;
    } else if (amount > _availableBlance.decimal) {
      // 可用余额不足
      error = context.l10n().insufficient_balance;
      res = false;
    } else if (amount < singleMin) {
      // 最低申购金额 1 USDT
      error = context.l10n().finance_single_min_tips.format(["$singleMin $_currency"]);
      res = false;
    } else if (amount > singleMax) {
      // 最高申购金额 5 ETH
      error = context.l10n().exceed_single_max.format(["$singleMax $_currency"]);
      res = false;
    } else if (amount > _surplusNum) {
      // 剩余可投金额 0 BTC
      error = context.l10n().surplus_investment_format.format(["$_surplusNum $_currency"]);
      res = false;
    }
    // 没有同意协议
    if (_isSelected == false) {
      res = false;
    }
    setState(() {
      _errorTips = error;
      _isEnable = res;
    });
  }

  // 提示弹窗
  void _reminderAlert(String? content) {
    showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: content ?? "--",
      positiveText: context.l10n().i_know,
    );
  }

  MSXJCAppBar _appBar() {
    String title = context.l10n().finance_sharkfin;
    String? logoUrl;
    if (widget.productList == null || widget.productList?.isEmpty == true) {
    } else {
      final name = context.l10n().finance_sharkfin;
      final day = _product.duration;
      final dayIntl = context.l10n().day;
      title = "$_currency-$name ($day$dayIntl)";
      logoUrl = MSXCurrencyConfigRepository().getCurrencyConfig(currency: _product.interestCurrency)?.logo;
    }

    return MSXJCAppBar(
      titleWidget: Container(
        alignment: Alignment.center,
        constraints: BoxConstraints(maxWidth: kJCScreenUtil.screenWidth - (20 * 2 + 16 * 4)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: MSXJCNetWorkImage(
                logoUrl ?? "",
                isCircle: true,
                fit: BoxFit.fill,
                // placeholderWidget:
                //     SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
              ),
            ),
            const SizedBox(
              width: 4,
            ),
            appBarTitle(context: context, title: title)
          ],
        ),
      ),
      actions: [
        InkWell(
          onTap: () {
            Navigator.push(
              context,
              MSXPerformancePageRoute(builder: (context) => const MSXFinanceFAQPage(categoryType: MSXJCFinanceCategoryType.COMBO)),
            );
          },
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsRechargeQuestion),
            width: 20,
            height: 20,
          ),
        ),
      ],
    );
  }

  Widget _getBody() {
    return Stack(
      children: [
        SmartRefresher(
          controller: _refreshController,
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () async {
            _refreshAllData();
            await Future.delayed(const Duration(seconds: 1));
            _refreshController.refreshCompleted();
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: Column(
              children: [
                _productsWidget(),
                if (_product.status == MSXJCNewCoinMineType.WARMING ||
                    _product.status == MSXJCNewCoinMineType.SUBSCRIBING) ...[
                  _inputWidget(),
                  _amountsLimitWidget(),
                  _startEndTimeWidget(),
                  _currentPurchaseWidget(),
                ],
                _countdownWidget(),
                _incomeRuleWidget(),
                _incomeWidget(),
                _autoPurchaseWidget(),
                _timeAxisWidget(),
                // 留一个间距
                SizedBox(
                  height: kJCScreenUtil.screenWidth / 2,
                ),
              ],
            ),
          ),
        ),
        if (_product.status == MSXJCNewCoinMineType.WARMING || _product.status == MSXJCNewCoinMineType.SUBSCRIBING)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MSXJCFinanceBottomBtnWidget(
              isSelected: _isSelected,
              isEnable: _isEnable,
              onTap: () {
                _fetchAddOrder();
              },
              valueChange: (value) {
                setState(() {
                  _isSelected = value;
                });
                _checkButtonStatus();
              },
            ),
          )
      ],
    );
  }

  Widget _productsWidget() {
    List<String> titles = [];
    int selectedIndex = 0;
    _productList.forEachIndexed((index, element) {
      if (element == _product) {
        selectedIndex = index;
      }
      final isUp = element.optionSide == "CALL";
      final sideText = isUp ? context.l10n().finance_sharkNameCall : context.l10n().finance_sharkNamePut;
      final coin = element.target;
      final title = '$sideText $coin';
      titles.add(title);
    });

    return MSXSharkFinProductGridWidget(
      selectedIndex: selectedIndex,
      leftTitle: context.l10n().finance_product,
      rightTitle: context.l10n().earn_coin.format([_currency]),
      listTitles: titles,
      onTapIndex: (p0) {
        _onTapProductItem(p0);
      },
    );
  }

  /// 申购金额输入框
  Widget _inputWidget() {
    final product = _product;
    // 单笔最小
    final singleMin = product.singleMin.toDouble().decimal.toString();

    final balanceText = _availableBlance.decimal.toString();
    // 已持仓
    final positionNum = _position ?? "0";
    final positionNumText = positionNum.decimal.toString();
    /*输入框限制及报错
      1）尝试输入金额小于最低申购金额，则无法完整输入
      2）尝试输入精度大于配置精度，则无法完整输入
      3）输入金额大于可用余额，提示“可用余额不足”
      4）输入金额大于单笔最大，提示“最高申购金额1000000 USDT”
      5）输入金额大于剩余可投，提示“剩余可投金额139.0820 USDT“
      6）点击“最大”后自动输入金额小于最低申购金额，提示“最低申购金额1 USDT”
      */
    return MSXJCSubscriptionAmountWidget(
      textController: _textController,
      digits: _precision,
      title: context.l10n().purchase_amount,
      hintText: context.l10n().single_min.format([singleMin, _currency]),
      unitText: _currency,
      balanceText: "$balanceText $_currency",
      positionText: "$positionNumText $_currency",
      errorTips: _errorTips,
      rightTitle: context.l10n().supplement.format([_currency]),
      rightBtnOnTap: () {
        // 最大=MIN(可用余额,剩余可投,单笔最大)结果向下取到申购精度
        Decimal value = MSXDecimalEx.min(product.singleMax.decimal, _availableBlance.decimal);
        if (product.isInfinitySurplus == false) {
          value = MSXDecimalEx.min(value, _surplusNum);
        }
        _textController.text = value.scaleString(digits: _precision, mode: MSXRoundingMode.floor);
      },
      titleValueOnTap: () {
        if (MSXUserInfoManager().isLogin()) {
          showFinanceAddBalanceDialog(context, context.l10n().supplement.format([_currency]), _currency.toLowerCase(),
              bizType: "SPOT", symbol: null);
        }
      },
      onTapBalanceInfo: () {
        _reminderAlert(context.l10n().spot_account_tips);
      },
    );
  }

  ///数量限制
  Widget _amountsLimitWidget() {
    final product = _product;
    // 单笔最大
    final singleMax = product.singleMax.decimal.toString();
    /*剩余可投
      最大=MIN（可用余额，剩余可投，单笔最大），
      结果向下取到申购精度
      可用余额=现货账户该币种可用余额
      
      剩余可投=MIN（个人剩余可投，产品剩余可投）
      个人剩余可投=个人申购限额-个人已持仓
      产品剩余可投=产品申购限额-产品已持仓
      已持仓=当前持有未赎回的该活期产品总额
      */

    //个人申购限额
    num mineLimit = product.totalQuota;
    if (product.individualCap > 0) {
      mineLimit = product.individualCap;
    }
    // 已持仓
    final positionNum = _position ?? "0";
    // 个人剩余可投
    final mineSurplus = mineLimit.decimal - positionNum.decimal;
    // 续投数量
    final reinvestAmount = _reinvestHttp?.amount?.decimal ?? 0.decimal;

    //产品剩余可投
    final productSurplus = product.totalQuota.decimal - product.subscribed.decimal;
    var surplus = MSXDecimalEx.max(0.decimal, MSXDecimalEx.min(mineSurplus, productSurplus));
    // 减去自动续投数量
    if (_reinvestHttp?.invested == true && surplus >= reinvestAmount) {
      surplus = surplus - reinvestAmount;
    }
    _surplusNum = surplus;

    final surplusFormat = surplus.toString();
    final surplusText = product.isInfinitySurplus ? context.l10n().infinite : "$surplusFormat $_currency";

    List<MSXJCFinanceGeneralModel> limitItems = [
      MSXJCFinanceGeneralModel(title: context.l10n().single_maximum, value: "$singleMax $_currency"),
      MSXJCFinanceGeneralModel(title: context.l10n().surplus_investment, value: surplusText, isShowInfo: true),
    ];

    return MSXJCFinanceGeneralWidget(
      title: context.l10n().count_limt,
      items: limitItems,
      infoTap: (model) {
        _reminderAlert(context.l10n().surplus_investment_tips_shark);
      },
    );
  }

  /// 申购期间
  Widget _startEndTimeWidget() {
    bool isWatch = _product.status == MSXJCNewCoinMineType.SUBSCRIBING;
    final format = DateFormat('yyyy-MM-dd HH:mm');
    final start =
        DateTime.fromMillisecondsSinceEpoch((isWatch ? _product.workStartTime : _product.subscribeStartTime).toInt());
    final end =
        DateTime.fromMillisecondsSinceEpoch((isWatch ? _product.workEndTime : _product.subscribeEndTime).toInt());
    final startText = format.format(start);
    final endText = format.format(end);

    return MSXJCFinanceGeneralWidget(
      title: isWatch ? context.l10n().finance_watchTime : context.l10n().purchase_range,
      items: [
        // 开始时间
        MSXJCFinanceGeneralModel(title: context.l10n().start_time, value: startText),
        // 结束时间
        MSXJCFinanceGeneralModel(title: context.l10n().end_time, value: endText),
      ],
    );
  }

  /// 当前申购
  Widget _currentPurchaseWidget() {
    final product = _product;
    // final left = product.subscribed.decimal.toString();
    // final right = product.totalQuota.decimal.toString();
    final value = product.totalQuota > 0 ? (product.subscribed / product.totalQuota) : 0;
    // final bottomValue = "$left/$right $_currency";
    
    return MSXJCCurrentBugProgressWidget(
      title: context.l10n().current_purchase,
      value: value.toDouble(),
      bottomSubValue: "",
      bottomMainValue: "", // 产品要求先隐藏
    );
  }

  // 距申购开始/结束
  Widget _countdownWidget() {
    String? title;
    String? value;
    Color? valueColor;
    num? countTime;
    switch (_product.status) {
      case MSXJCNewCoinMineType.WARMING:
        title = context.l10n().start_subscription;
        countTime = _product.subscribeStartTime.toInt();
        break;
      case MSXJCNewCoinMineType.SUBSCRIBING:
        title = context.l10n().finance_until_end_subscribe;
        countTime = _product.subscribeEndTime.toInt();
        break;
      case MSXJCNewCoinMineType.ONGOING:
        value = context.l10n().ongoing;
        valueColor = context.cvColors().textIconBrandGreen;
        break;
      case MSXJCNewCoinMineType.CLOSED:
        value = context.l10n().ended;
        valueColor = context.cvColors().textIconBrandRed;
        break;
      default:
        value = _product.status?.title(context);
    }
    if (value != null) {
      return Container(
        margin: const EdgeInsets.only(top: 24),
        child: rowTwoTitleWidget(
          context: context,
          leftTitle: context.l10n().finance_productStatus,
          rightTitle: value,
          rightTitleStyle: context.h3().copyWith(color: valueColor, height: 1),
        ),
      );
    }
    if (countTime != null) {
      return MSXFinanceSavingsCountdownWidget(title: title ?? "", countTime: countTime.toInt());
    }
    return Container();
  }

  // 收益规则
  Widget _incomeRuleWidget() {
    return MSXSharkFinIncomeRuleWidget(
      chartData: _chartUIData,
      infoTips: context.l10n().finance_watchingPriceTip.format([_product.target]),
    );
  }

  /// 参考收益
  Widget _incomeWidget() {
    final product = _product;
    // 收益模式
    final profitTypeText = context.l10n().finance_daoqipaixi; // "到期派息";

    // final apyLevelList = product.apyList?.map((e) => e.level).toList() ?? [];
    // final apyRateList = product.apyList?.map((e) => e.annualized).toList() ?? [];

    final settPriceText = product.settlePrice.toDecimalString();

    List<MSXSharkFinReferenceIncomeModel> incomeItems = [];
    if (product.status == MSXJCNewCoinMineType.CLOSED) {
      if (product.settlePrice.decimal > 0.decimal && product.kickOutFlag != true) {
        incomeItems
            .add(MSXSharkFinReferenceIncomeModel(isOnTapTitle: true, title: context.l10n().finance_clearingPrice, value: "\$$settPriceText"));
      }
      final rate = product.getFinalApyText();
      incomeItems.add(MSXSharkFinReferenceIncomeModel(title: context.l10n().finance_apyIndeed, value: rate));
    } else {
      final rate = product.getSharkFinApyRange();
      incomeItems.add(MSXSharkFinReferenceIncomeModel(title: context.l10n().reference_annualization, value: rate));
    }

    final maxF = MSXCurrencyConfigRepository().getCurrencyConfig(currency: product.interestCurrency)?.maxPrecision ?? 0;

    final dayIncome = product.getEstimateIncomeText(
      inputAmounts: _textController.text.decimal,
      chartData: _chartUIData,
      maxF: maxF,
    );
    final dayIncomeText = "$dayIncome $_currency";
    incomeItems.addAll([
      MSXSharkFinReferenceIncomeModel(
          title: context.l10n().revenue_model,
          value: profitTypeText,
          isOnTapValue: false,
          valueColor: context.cvColors().textFirst),
      MSXSharkFinReferenceIncomeModel(
        title: (product.status == MSXJCNewCoinMineType.WARMING || product.status == MSXJCNewCoinMineType.SUBSCRIBING)
            ? context.l10n().finance_expectProfit
            : context.l10n().finance_income_math,
        value: (product.status == MSXJCNewCoinMineType.WARMING || product.status == MSXJCNewCoinMineType.SUBSCRIBING)
            ? dayIncomeText
            : null,
        isExpandArrow: _isExpandIncomeMathWidget,
      ),
    ]);

    return MSXSharkFinReferenceIncomeWidget(
      chartData: _chartUIData,
      title: product.status == MSXJCNewCoinMineType.CLOSED
          ? context.l10n().finance_profitIndeed
          : context.l10n().reference_income,
      settlePrice: product.status == MSXJCNewCoinMineType.CLOSED ? product.settlePrice : null,
      finalApy: product.status == MSXJCNewCoinMineType.CLOSED ? (product.minYearRate.decimal > 0.decimal ? product.minYearRate : product.baseApy) : null,
      kickOutFlag: product.kickOutFlag,
      items: incomeItems,
      titleOnTap: (model) {
        // 结算价提示
        showBasicDialog(
          context: context,
          title: model.title,
          content: context.l10n().finance_clearingPriceTip,
          positiveText: context.l10n().i_know,
        );
      },
      valueOnTap: (model) {
        if (product.interestReinvest == true) {
          _reminderAlert(context.l10n().finance_daily_compounding);
        } else {
          dailyDividendDistributionTips(context);
        }
      },
      isExpandedOnTap: (p0) {
        setState(() {
          _isExpandIncomeMathWidget = p0;
        });
      },
    );
  }

  /// 自动申购
  Widget _autoPurchaseWidget() {
    if (_product.status == MSXJCNewCoinMineType.ONGOING || _product.status == MSXJCNewCoinMineType.CLOSED) {
      return Container();
    }
    return MSXSharkFinAutoPurchaseWidget(
      isDisable: _product.status == MSXJCNewCoinMineType.WARMING,
      productId: _product.id.toString(),
      coinText: _currency,
      desc: context.l10n().finance_autoContinueDesc.format([_product.duration.toString()]),
      isOnCallback: (p0) {
        _isAutoBuy = p0;
        _fetchPosition();
      },
    );
  }

  /// 时间轴
  Widget _timeAxisWidget() {
    // 获取当前时间
    // DateTime now = DateTime.now();
    // 起息时间：每周五UTC 8点
    final buyStart = DateTime.fromMillisecondsSinceEpoch(_product.subscribeStartTime.toInt());
    final start = DateTime.fromMillisecondsSinceEpoch(_product.workStartTime.toInt());
    final end = DateTime.fromMillisecondsSinceEpoch(_product.workEndTime.toInt());

    final format = DateFormat('yyyy-MM-dd HH:mm:ss');
    final date1 = format.format(start);
    final date2 = format.format(end);
    final date3 = format.format(end.add(const Duration(hours: 4)));

    String? buyTimeText;
    if (_product.status == MSXJCNewCoinMineType.WARMING) {
      buyTimeText = format.format(buyStart);
    } else if (_product.status == MSXJCNewCoinMineType.SUBSCRIBING) {
      buyTimeText = context.l10n().now;
    }

    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      if (buyTimeText != null) MSXJCFinanceTimeAxisModel(title: context.l10n().reference_time, time: buyTimeText),
      MSXJCFinanceTimeAxisModel(title: context.l10n().value_starting_time, time: date1),
      MSXJCFinanceTimeAxisModel(title: context.l10n().expiry_time, time: date2),
      MSXJCFinanceTimeAxisModel(title: context.l10n().futures_ending_time, time: date3),
    ];

    return MSXJCFinanceTimeAxisWidget(title: context.l10n().time_axis, items: timeAxisItems);
  }
}
