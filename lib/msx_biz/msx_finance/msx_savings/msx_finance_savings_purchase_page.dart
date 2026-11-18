import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_current_bug_progress_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_finance_general_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_time_axis_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_reference_income_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_subscription_amount_widget.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_date_ext.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_FAQ/msx_finance_FAQ_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_basic_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_system_maintain_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_add_balance_dialog.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_enjoy_condition_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_bottom_btn_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_finance_prize_pool_top_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_overview_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_auto_purchase_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_countdown_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_success_page.dart';
import 'package:msx/generated/jc_assets.dart';

// final purchaseProductsProvider = StateProvider<List<MSXFinancialProduct>>((ref) => []);

/// 理财宝申购页面
class MSXFinanceSavingsPurchasePage extends ConsumerStatefulWidget {
  const MSXFinanceSavingsPurchasePage({
    super.key,
    required this.currency,
    this.productId,
    this.product,
    this.productList,
  });

  // 选中的产品
  final MSXFinancialProduct? product;

  // 产品列表
  final List<MSXFinancialProduct>? productList;

  // 产品ID
  final String? productId;
  final String currency;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FinanceSavingsPurchasePageState();
}

class MSX_FinanceSavingsPurchasePageState
    extends ConsumerState<MSXFinanceSavingsPurchasePage>
    with LifecycleAware, LifecycleMixin {
  // late int _productId = 0;
  late MSXFinancialProduct _product;
  late List<MSXFinancialProduct> _productList = [];
  int _selectIndex =
      0; // 选中的item以前是不可选中条目点击的时候会做一个弹窗，现在是都可以点击，只不过状态要跟着改变，比如需倒计时的，需要把按钮换成倒计时
  /// 底部按钮是否可以点击
  late bool _isEnable = false;

  // 输入框的错误提示
  late String _errorTips = "";

  /// 是否选择了隐私协议
  late bool _isSelected = false;

  // 是否为路由打开
  bool get _isRouteOpen {
    return widget.productList == null || widget.productList?.isEmpty == true;
  }

  //
  bool get isDark {
    return MSXAppInfoManager().appInfo?.themeMode == "dark";
  }

  String get _currency {
    return widget.currency.toUpperCase();
  }

  int get _precision {
    return _product.currencyPrecision.toInt();
  }

  // 已持仓数量
  String? _position;

  // 剩余可投数量
  Decimal _surplusNum = Decimal.zero;

  //
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);
  final TextEditingController _textController = TextEditingController();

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

  // 尊享条件验证: 如果当前尊享产品条件不满足，点击申购时再次弹出条件弹窗
  bool? _isCheckEnjoy;

  // 是否需要刷新
  bool _needFetchData = false;

  // 可用余额
  void _fetchBalance() async {
    //获取当前折合币种
    final convertCoin = MSXConvertRepository().currency;
    MSXWalletRepository()
        .getSpotAssetData(convert: convertCoin, currencies: '')
        .then((value) {
      setState(() {
        _spotBalanceList = value;
      });
    });
  }

  // 用户持仓
  void _fetchPosition() {
    // setState(() {
    //   _position = null;
    // });
    MSXFinanceOverviewRepository()
        .productPosition(productId: _product.id)
        .then((value) {
      setState(() {
        _position = value;
      });
    });
  }

  /// 刷新当前页
  Future<void> _fetchProductList() async {
    MSXFinanceOverviewRepository()
        .getProductGroupByCurrency(
            category: MSXJCFinanceCategoryType.SAVING.name,
            currency: _currency.toLowerCase())
        .then((value) {
      EasyLoading.dismiss();
      final list = value?.allProducts ?? [];
      if (list.isNotEmpty) {
        // 处理路由打开且未传 productId, 取所有产品
        if (_isRouteOpen && widget.productId.isNullOrEmpty) {
          int? currentId; //不能直接取 _product.id， 路由打开时_product还未初始化
          if (_productList.isNotEmpty) {
            currentId = _product.id;
          }
          _productList = list;
          var p = list.firstOrNullWhere((e) => e.id == currentId);
          p ??= _getDefaultSelectProduct() ?? list.first;
          _updateProduct(p);
          return;
        }
        Decimal? currentId = _productList.isEmpty
            ? widget.productId?.decimal
            : _product.id.decimal;
        final p = list.firstOrNullWhere((e) => e.id.decimal == currentId);
        if (p != null) {
          if (widget.productList?.isNotEmpty == true) {
            // 更新非路由数据
            _productList = _productList.map((e) {
              return (e.id == _product.id) ? p : e;
            }).toList();
          } else {
            // 路由跳转进来的只显示1个产品
            _productList = [p];
          }
          _updateProduct(p);
        } else {
          // 产品未找到（后台隐藏产品或其他原因），跳转到理财总览
          // context.replace(MSXFinanceRouters.financeOverviewPage);
          context.replace(MSXFinanceRouters.financeOverviewPageNew);
        }
      }
    }).onError((error, stackTrace) {
      EasyLoading.dismiss();
    });
  }

  // 点击头部产品
  void _onTapProductItem(String pid) async {
    final target =
        _productList.firstWhereOrNull((e) => e.id.decimal == pid.decimal);
    _selectIndex = _productList.indexWhere((e) => e.id.decimal == pid.decimal);

    if (target == null) {
      return;
    }
    if (target != _product) {
      _textController.text = "";
      setState(() {
        _position = null;
      });
    }
    if (target.isEnjoy || target.isVipEnjoy) {
      _fetchValidEnjoyProduct(target);
      return;
    }
    _updateProduct(target);
  }

  void _updateProduct(MSXFinancialProduct? p) {
    if (p == null) {
      return;
    }
    setState(() {
      _product = p;
    });
    _fetchPosition();
    Future.delayed(const Duration(milliseconds: 500))
        .then((value) => _checkButtonStatus());
  }

  // 请求接口判断尊享产品是否满足所有条件
  void _fetchValidEnjoyProduct(MSXFinancialProduct p) async {
    _updateProduct(p);
    _isCheckEnjoy = null; //重置
    if (p.isCanBuy() != true) {
      return;
    }
    final validJson =
        await MSXFinanceOverviewRepository().checkEligibility(productId: p.id);
    if (validJson == null) {
      return;
    }
    if (MSXEnjoyConditionType.isValidAll(validJson) == false) {
      _isCheckEnjoy = false;
      // ignore: use_build_context_synchronously
      MSXFinanceEnjoyConditionDialog.showDialog(context,
          product: p, validJson: validJson, onTap: (isBuy) {
        if (isBuy == true) {
          return;
        }
        // 注释代码：关闭自动切换逻辑
        // if (_productList.length == 1) {
        //   if (Navigator.of(context).canPop()) {
        //     Navigator.of(context).pop();
        //   }
        //   return;
        // }
        // _updateProduct(_getDefaultSelectProduct(isContainEnjoy: false));
      });
    }
  }

  /// 获取默认选中产品：可申购且年化最高的产品
  /// isContainEnjoy 是否包含尊享产品
  MSXFinancialProduct? _getDefaultSelectProduct({bool isContainEnjoy = true}) {
    MSXFinancialProduct? res;
    for (var p in _productList) {
      if (p.isCanBuy()) {
        if (isContainEnjoy == false) {
          if (p.isEnjoy || p.isVipEnjoy) {
            continue;
          }
        }
        if (p.maxYearRate > (res?.maxYearRate ?? 0)) {
          res = p;
        }
      }
    }
    return res;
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
      error = context
          .l10n()
          .finance_single_min_tips
          .format(["$singleMin $_currency"]);
      res = false;
    } else if (amount > singleMax) {
      // 最高申购金额 5 ETH
      error =
          context.l10n().exceed_single_max.format(["$singleMax $_currency"]);
      res = false;
    } else if (amount > _surplusNum) {
      // 剩余可投金额 0 BTC
      error = context
          .l10n()
          .surplus_investment_format
          .format(["$_surplusNum $_currency"]);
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

  void _onTapConfirm() async {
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

    // 在用户申购的时候前端通过接口判断是否需要KYC，如果需要且该用户未通过KYC1级，则弹窗提示必须先通过KYC1级才能申购，然后有按键可以直接点击跳转到KYC页面
    // 产品要求KYC等级
    final productKyc = _product.kycType;
    if (productKyc > 0) {
      // 获取用户当前KYC等级
      final userInfo = await MSXUserInfoManager().getUserInfoFromApi();
      final userKyc = userInfo?.authLevel ?? 0;
      // 是否弹窗KYC提示
      final isShowKyc = productKyc > 0 && userKyc < productKyc;
      if (isShowKyc && mounted) {
        _showKycAlert();
        return;
      }
    }
    // 尊享产品申购点击确认后加一个说明弹窗，用户需点击确认后才能成功申购
    if (_product.isEnjoy || _product.isVipEnjoy) {
      _showEnjoySubscribeNotice();
      return;
    }
    _addOrder();
  }

  // 弹窗尊享产品申购须知
  void _showEnjoySubscribeNotice() {
    showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        enableDrag: true,
        useSafeArea: false,
        context: context,
        barrierColor: context.cvColors().toastBackground,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(
              color: context.cvColors().bgFirst,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(10)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                        child: Text(
                      context.l10n().finance_enjoy_subscribe_notice,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: context.cvColors().textFirst),
                    )),
                    InkWell(
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                      child: Image.asset(
                          width: 20,
                          height: 20,
                          context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  context.l10n().finance_enjoy_subscribe_notice_desc1,
                  style: context.h3().copyWith(height: 22.0 / 14),
                ),
                const SizedBox(height: 20),
                Text(
                  context.l10n().finance_enjoy_subscribe_notice_desc2,
                  style: context.h4().copyWith(height: 14.0 / 12),
                ),
                InkWell(
                  onTap: () {
                    context.pop();
                    _addOrder();
                  },
                  child: Container(
                    height: 40,
                    margin: const EdgeInsets.only(top: 16, bottom: 16),
                    decoration: BoxDecoration(
                        color: context.cvColors().main,
                        borderRadius: BorderRadius.circular(5)),
                    child: Center(
                      child: Text(
                        context.l10n().finance_iknown_confirm_subscribe,
                        style: context
                            .h2()
                            .copyWith(color: context.cvColors().black),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        });

    // showBasicDialog(
    //   context: context,
    //   title: context.l10n().finance_enjoy_subscribe_notice,
    //   customContent: Column(
    //     children: [
    //       Text(
    //         context.l10n().finance_enjoy_subscribe_notice_desc1,
    //         style: context.h3(),
    //       ),
    //       const SizedBox(height: 20),
    //       Text(
    //         context.l10n().finance_enjoy_subscribe_notice_desc2,
    //         style: context.h4(),
    //       ),
    //     ],
    //   ),
    //   positiveText: context.l10n().finance_iknown_confirm_subscribe,
    //   positiveOnPressed: () {
    //     context.pop();
    //     _addOrder();
    //   },
    // );
  }

  void _addOrder() {
    // 尊享产品最终下单时再次判断条件是否满足
    if (_product.isEnjoy || _product.isVipEnjoy) {
      if (_isCheckEnjoy == false) {
        // 条件不满足时弹窗，并提示接口错误
        _fetchValidEnjoyProduct(_product);
      }
    }

    Decimal amount = _textController.text.decimal;
    final rateRange = _product.getYearRateRange();

    MSXLoading.show();
    MSXFinanceOverviewRepository()
        .addOrder(
            productId: _product.id,
            amount: amount.toString(),
            currency: _product.currency)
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
            builder: (context) => MSXFinanceSavingsSuccessPage(
                  amount: amount,
                  product: _product,
                  yearRateRange: rateRange,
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
        if (kDebugMode) {
        }
      }
    });
  }

  // 提示弹窗
  void _reminderAlert(String? content) {
    showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: content ?? "--",
      positiveText: context.l10n().ok,
      positiveOnPressed: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
    );
  }

  // kyc弹窗
  void _showKycAlert() {
    showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: context.l10n().finance_kyc_tips,
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().wallet_fiat_deposit_verify,
      positiveOnPressed: () {
        // 跳转实名认证页面
        pushToVerification(context);
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      },
    );
  }

  // 补充coin弹窗
  void _addCoinAlert() {
    if (MSXUserInfoManager().isLogin()) {
      showFinanceAddBalanceDialog(
          context,
          context.l10n().supplement.format([_currency]),
          _currency.toLowerCase(),
          bizType: "SPOT",
          symbol: null);
    }
  }

  void _refreshAllData() {
    _fetchProductList();
    _fetchBalance();
  }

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
  void initState() {
    super.initState();
    _fetchBalance();
    _textController.addListener(() {
      _checkButtonStatus();
    });

    // 路由处理,请求接口数据
    if (widget.productList == null || widget.productList?.isEmpty == true) {
      EasyLoading.show();
      _refreshAllData();
      return;
    }
    _productList = widget.productList ?? [];
    if (widget.product == null) {
      _product = _getDefaultSelectProduct() ?? _productList.first;
    } else {
      _product = widget.product!;
    }

    if (_product.isEnjoy || _product.isVipEnjoy) {
      _fetchValidEnjoyProduct(_product);
      return;
    }
    _updateProduct(_product);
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

  MSXJCAppBar _appBar() {
    // icon和title 换成 固定文案
    String title = _currency;
    String? logoUrl;
    if (_productList.isNotEmpty) {
      final type = MSXJCFinanceProductType.fromValue(_product.productType)
              ?.title(context) ??
          "--";
      title = "$_currency-$type";
      logoUrl = MSXCurrencyConfigRepository()
          .getCurrencyConfig(currency: _product.currency)
          ?.logo;
    }
    return MSXJCAppBar(
      titleWidget: Container(
        alignment: Alignment.center,
        constraints: BoxConstraints(
            maxWidth: kJCScreenUtil.screenWidth - (20 * 2 + 16 * 4)),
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
            appBarTitle(
                context: context,
                title: "${_currency}-${context.l10n().finance_saving_product}")
          ],
        ),
      ),
      actions: [
        InkWell(
          onTap: () {
            const categoryType = MSXJCFinanceCategoryType.SAVING;
            Navigator.push(
                context,
                MSXPerformancePageRoute(
                  builder: (context) =>
                      const MSXFinanceFAQPage(categoryType: categoryType),
                ));
          },
          child: SvgPicture.asset(
            MsximageAsset.assetSvgMsxFinanceQuestionMarkNew,
            colorFilter: ColorFilter.mode(
                context.cvColors().iconFillColor, BlendMode.srcATop),
            width: 20,
            height: 20,
          ),
          // SvgPicture.asset(
          //   MsximageAsset.assetSvgMsxFinanceHotNew,
          //   width: 12,
          //   height: 12,
          // )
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
                _durationWidget(),
                // 奖池卡片
                // MSXJCFinancePrizePoolCardWidget(),
                _inputWidget(),
                _amountsLimitWidget(),
                _startEndTimeWidget(),

                _autoPurchaseWidget(),
                // 当前申购
                _currentPurchaseWidget(),

                // 距挖矿开始
                _countdownWidget(),
                _incomeWidget(),
                _timeAxisWidget(),
                _enjoyIncomeTipsWidget(),
                // 留一个间距
                SizedBox(
                  height: kJCScreenUtil.screenWidth / 2,
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Consumer(
            builder: (context, ref, child) {
              final isSystemMaintain = ref.watch(isSystemMaintainProvider);
              return MSXJCFinanceBottomBtnWidget(
                  isSelected: _isSelected,
                  item: _productList[_selectIndex],
                  isEnable: isSystemMaintain == true ? false : _isEnable,
                  hasRemainder: hadRemainderAmount,
                  onTap: () {
                    // 判断是否为系统维护时间
                    if (ref.read(isSystemMaintainProvider) == true) {
                      systemMaintainTips(context);
                      return;
                    }
                    _onTapConfirm();
                  },
                  valueChange: (value) {
                    setState(() {
                      _isSelected = value;
                    });
                    _checkButtonStatus();
                  },
                  countDownFinish: () {
                    _checkButtonStatus();
                  });
            },
          ),
        )
      ],
    );
  }

  Widget _durationWidget() {
    /// 期限
    List<MSXJCFinancePrizePoolTopModel> items = [];
    List.generate(_productList.length, (index) {
      final p = _productList[index];
      String? title = "${p.duration.toInt()}${context.l10n().day}";
      if (p.type == MSXJCFinanceProductType.DEMAND_SAVING) {
        title = p.type?.title(context);
      }

      final item = MSXJCFinancePrizePoolTopModel(
        id: p.id,
        title: title,
        value: "${p.yearRate()}%",
        isHot: p.isHot,
        isEnjoy: p.isEnjoy,
        isVipEnjoy: p.isVipEnjoy,
        // isSelected: p.isCanBuy() && p.id == _product.id,//以前逻辑
        isSelected: p.id == _product.id,
        //现在改为状态可以选中，在是否可买的逻辑用于按钮做为倒计时
        isDisabled: !p.isCanBuy(),
        disabledTips: p.getValidTips(context),
      );
      items.add(item);
    });
    return MSXJCFinancePrizePoolTopWidget(
      leftTitle: context.l10n().duration,
      rightTitle: context.l10n().earn_coin.format([_currency]),
      items: items,
      onTap: (p0) {
        _onTapProductItem(p0.id.toString());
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

    // 个人总额
    num totalLimit = 0;
    if (product.individualCap > 0) {
      totalLimit = product.individualCap;
    }
    // 个人剩余可投
    var mineSurplus = Decimal.zero;
    if (totalLimit == 0) {
      mineSurplus = double.maxFinite.decimal;
    } else {
      mineSurplus = totalLimit.decimal - positionNum.decimal;
    }

    //取得个人剩余可投与余额的最小值
    Decimal surplus = Decimal.zero;
    if (product.totalQuota.decimal > Decimal.zero) {
      //产品剩余可投
      final productSurplus =
          product.totalQuota.decimal - product.subscribed.decimal;
      hadRemainderAmount = productSurplus.toDouble() <= 0;
      surplus =
          MSXDecimalEx.max(0.decimal, MSXDecimalEx.min(productSurplus, mineSurplus));
    } else {
      surplus = MSXDecimalEx.max(0.decimal, mineSurplus);
    }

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
        // 最大=MIN(可用余额,个人剩余可投,单笔最大)结果向下取到申购精度
        Decimal value = MSXDecimalEx.min(product.singleMax.decimal, surplus);
        if (product.isInfinitySurplus == false) {
          value = MSXDecimalEx.min(value, _surplusNum);
        }
        _textController.text =
            value.scaleString(digits: _precision, mode: MSXRoundingMode.floor);
      },
      titleValueOnTap: () {
        _addCoinAlert();
      },
      onTapBalanceInfo: () {
        _reminderAlert(context.l10n().spot_account_tips);
      },
    );
  }

  bool hadRemainderAmount = true; //是否有剩余可投

  ///数量限制
  Widget _amountsLimitWidget() {
    final product = _product;
    // 单笔最大
    final singleMax = product.singleMax.decimal.toString();
    /*剩余可投
      可用余额=现货账户该币种可用余额
      个人剩余可投=个人申购限额-个人已持仓
      产品剩余可投=产品申购限额-产品已持仓
      已持仓=当前持有未赎回的该活期产品总额
      剩余可投=MIN（可用余额，个人剩余可投，产品剩余可投，个人单笔可投）
      */

    // 已持仓
    final positionNum = _position ?? "0";

    // 个人剩余可投
    var mineSurplus = Decimal.zero;
    if (product.individualCap > 0) {
      mineSurplus = product.individualCap.decimal - positionNum.decimal;
    } else {
      mineSurplus = double.maxFinite.decimal;
    }

    //取得个人剩余可投与余额的最小值
    final mineAvailSurplus =
        MSXDecimalEx.min(mineSurplus, _availableBlance.decimal);

    Decimal surplus = Decimal.zero;
    if (product.totalQuota.decimal > Decimal.zero) {
      //产品剩余可投
      final productSurplus =
          product.totalQuota.decimal - product.subscribed.decimal;
      surplus =
          MSXDecimalEx.max(0.decimal, MSXDecimalEx.min(productSurplus, mineSurplus));
    } else {
      surplus = MSXDecimalEx.max(0.decimal, mineSurplus);
    }

    _surplusNum = MSXDecimalEx.min(surplus, mineAvailSurplus);

    final surplusFormat = surplus.toString();
    final surplusText = product.isInfinitySurplus
        ? context.l10n().infinite
        : "$surplusFormat $_currency";

    List<MSXJCFinanceGeneralModel> limitItems = [
      MSXJCFinanceGeneralModel(
          title: context.l10n().single_maximum, value: "$singleMax $_currency"),
      MSXJCFinanceGeneralModel(
          title: context.l10n().surplus_investment,
          value: surplusText,
          isShowInfo: true),
    ];

    return MSXJCFinanceGeneralWidget(
      title: context.l10n().count_limt,
      items: limitItems,
      infoTap: (model) {
        _reminderAlert(context.l10n().surplus_investment_tips);
      },
    );
  }

  /// 申购期间
  Widget _startEndTimeWidget() {
    // 抢购产品才有申购期间
    if (MSXJCFinanceProductType.RUSH != _product.type) {
      return Container();
    }
    final format = DateFormat('yyyy-MM-dd HH:mm');
    final start = DateTime.fromMillisecondsSinceEpoch(
        _product.subscribeStartTime.toInt());
    final end =
        DateTime.fromMillisecondsSinceEpoch(_product.subscribeEndTime.toInt());
    final startText = format.format(start);
    final endText = format.format(end);
    // 挖矿期间
    return MSXJCFinanceGeneralWidget(
      title: context.l10n().purchase_range,
      items: [
        // 开始时间
        MSXJCFinanceGeneralModel(
            title: context.l10n().start_time, value: startText),
        // 结束时间
        MSXJCFinanceGeneralModel(title: context.l10n().end_time, value: endText),
      ],
    );
  }

  /// 参考收益
  Widget _incomeWidget() {
    final product = _product;

    // final apyLevelList = product.apyList?.map((e) => e.level).toList() ?? [];
    // final apyRateList = product.apyList?.map((e) => e.annualized).toList() ?? [];
    final apyList = product.apyList ?? [];

    List<MSXJCReferenceIncomeModel> incomeItems = [];

    if (product.isGrading) {
      final min = product.minYearRate.decimal.scaleString(digits: 2);
      final max = product.maxYearRate.decimal.scaleString(digits: 2);
      incomeItems.add(MSXJCReferenceIncomeModel(
          title: context.l10n().level_income, value: "$min%～$max%"));
      final levelText = context.l10n().finance_level;
      for (var i = 0; i < apyList.length; i++) {
        MSXApyList apy = apyList[i];
        final rate = apy.annualized.decimal.scaleString(digits: 2);
        final start = i == 0 ? "0" : apyList[i - 1].level.decimal.toString();
        final end = apy.level.decimal.toString();

        String title;
        String value = "$rate%";
        if (i == 0) {
          title = "$levelText ${i + 1}: 0 - $end $_currency";
        } else if (apy.level == -1) {
          title = "$levelText ${i + 1}: > $start $_currency";
        } else {
          title = "$levelText ${i + 1}: $start - $end $_currency";
        }

        // 是否满足分级收益
        final levelAmounts = _textController.text.decimal;
        bool isEnable = levelAmounts > start.decimal;
        if (i == 0 && levelAmounts == 0.decimal) {
          isEnable = true;
        }
        if (apy.level == -1 && levelAmounts > start.decimal) {
          isEnable = true;
        }

        incomeItems.add(MSXJCReferenceIncomeModel(
            isEnableIcon: isEnable, title: title, value: value));
      }
    } else {
      final rate = _product.yearRate();
      incomeItems.add(MSXJCReferenceIncomeModel(
          isTitleColor: true,
          title: context.l10n().reference_annualization,
          value: "$rate%"));
    }

    final maxF = MSXCurrencyConfigRepository()
            .getCurrencyConfig(currency: product.interestCurrency)
            ?.maxPrecision ??
        0;

    final dayIncome = product.sumLevelDayIncome(
      inputAmounts: _textController.text.decimal,
      positionAmounts: (_position ?? "0").decimal,
    );

    // 收益模式(每日派息，到期派息，每日复利等)
    final profitTypeText = product.getInterestType(context);

    final dayIncomeText =
        dayIncome.formatString(digits: maxF, mode: MSXRoundingMode.floor);

    var newDayIncomeTxt = "0.0"; //新预计总收益
    var inputAmount = _textController.text;
    if (inputAmount.isNotEmpty) {
      //每日派息&到期派息：申购金额*期限*参考年化/365，精度按照现货币种精度，向下取整
      // 0-每日派息， 1-复投，2 到期派息
      if (product.getInterestTypeInt() == 0 ||
          product.getInterestTypeInt() == 2) {
        if (product.isGrading) {
          final apyList = product.apyList ?? [];
          var newDayIncomeAmount = 0.0;
          // 当前持仓总数
          final levelAmounts = _textController.text.decimal;
          for (var i = 0; i < apyList.length; i++) {
            MSXApyList apy = apyList[i];
            final rate = apy.annualized.decimal.scaleString(digits: 2);
            final start =
                i == 0 ? "0" : apyList[i - 1].level.decimal.toString();
            final end = apy.level.decimal.toString();

            ///当level为-1的时候，最终档是无限大
            if (end == "-1") {
              newDayIncomeAmount += (levelAmounts - start.decimal).toDouble() *
                  _product.duration.toDouble() *
                  rate.decimal.toDouble() /
                  365 /
                  100;
            } else if (levelAmounts >= end.decimal) {
              newDayIncomeAmount += (end.decimal - start.decimal).toDouble() *
                  rate.decimal.toDouble() *
                  _product.duration.toDouble() /
                  365 /
                  100;
            } else if (levelAmounts >= start.decimal &&
                levelAmounts < end.decimal) {
              newDayIncomeAmount += (levelAmounts - start.decimal).toDouble() *
                  _product.duration.toDouble() *
                  rate.decimal.toDouble() /
                  365 /
                  100;
            } else {
              break;
            }
          }

          ///到期派息
          newDayIncomeTxt = newDayIncomeAmount.decimal
              .scaleString(digits: maxF, mode: MSXRoundingMode.floor);
        } else {
          ///每日派息
          var newDayIncomeAmount = inputAmount.toDouble() *
              (_product.duration / 100).toDouble() *
              _product.yearRateSaving() /
              365;
          newDayIncomeTxt = newDayIncomeAmount.decimal
              .scaleString(digits: maxF, mode: MSXRoundingMode.floor);
        }
      }
    } else {
      ///1-复投
      newDayIncomeTxt = dayIncomeText;
    }

    incomeItems.add(MSXJCReferenceIncomeModel(
        isTitleColor: true,
        title: context.l10n().revenue_model,
        value: profitTypeText,
        isOnTapValue: true,
        valueColor: context.cvColors().textFirst));
    if (product.interestType != 1) {
      incomeItems.add(MSXJCReferenceIncomeModel(
        isTitleColor: true,
        title: product.type == MSXJCFinanceProductType.DEMAND_SAVING
            ? context.l10n().estimated_day_income
            : context.l10n().estimated_total_revenue,
        value: "$newDayIncomeTxt $_currency",
      ));
    }
    return MSXJCReferenceIncomeWidget(
      title: context.l10n().reference_income,
      items: incomeItems,
      titleOnTap: (model) {},
      valueOnTap: (model) {
        _reminderAlert(product.getInterestTypeDesc(context));
      },
    );
  }

  /// 自动申购
  Widget _autoPurchaseWidget() {
    if (_product.type != MSXJCFinanceProductType.DEMAND_SAVING) {
      return Container();
    }
    return MSXFinanceAutoPurchaseWidget(
      isOn: _product.autoEnable,
      coinText: _currency,
      isOnCallback: (p0) {
        MSXFinanceOverviewRepository()
            .autoPurchase(enabled: p0, productId: _product.id)
            .then((value) {
          if (value == true && widget.product != null) {
            widget.product?.autoEnable = p0;
          }
        });
      },
    );
  }

  /// 当前申购
  Widget _currentPurchaseWidget() {
    if (_product.type != MSXJCFinanceProductType.RUSH) {
      return Container();
    }
    final product = _product;
    final left = product.subscribed.decimal.toString();
    final right = product.totalQuota.decimal.toString();
    return MSXJCCurrentBugProgressWidget(
      title: context.l10n().current_purchase,
      value: product.subscribed / product.totalQuota,
      bottomMainValue: "$left",
      bottomSubValue: "$right $_currency",
    );
  }

  // 距申购结束
  Widget _countdownWidget() {
    if (_product.type != MSXJCFinanceProductType.RUSH) {
      return Container();
    }
    final isWarming = _product.status == MSXJCNewCoinMineType.WARMING;
    final title = isWarming
        ? context.l10n().start_subscription
        : context.l10n().finance_until_end_subscribe;
    final countTime = isWarming
        ? _product.subscribeStartTime.toInt()
        : _product.subscribeEndTime.toInt();
    return MSXFinanceSavingsCountdownWidget(title: title, countTime: countTime);
  }

  /// 时间轴
  Widget _timeAxisWidget() {
    final duration = _product.duration;
    // 设置时间为第二天UTC 0点
    DateTime tomorrowAt0AM = MSXDateTimeExt.utcTomorrowAt0AM().toLocal();
    // 抢购产品起息时间=开始时间
    if (MSXJCFinanceProductType.RUSH == _product.type) {
      tomorrowAt0AM =
          DateTime.fromMillisecondsSinceEpoch(_product.workStartTime.toInt());
    }

    final format = DateFormat('yyyy-MM-dd HH:mm:ss');
    final date1 = format.format(tomorrowAt0AM);
    final date2 = format.format(tomorrowAt0AM.add(const Duration(days: 1)));
    final date3 =
        format.format(tomorrowAt0AM.add(Duration(days: duration.toInt())));
    final date4 = format
        .format(tomorrowAt0AM.add(Duration(days: duration.toInt(), hours: 4)));

    List<MSXJCFinanceTimeAxisModel> timeAxisItems = [
      //不显示现在
      // MSXJCFinanceTimeAxisModel(title: context.l10n().reference_time, time: context.l10n().now),
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().value_starting_time, time: date1),
      // 到期派息，时间轴的派息时间=到期时间
      MSXJCFinanceTimeAxisModel(
          title: context.l10n().dividend_payout_time,
          time: _product.interestType == 2 ? date3 : date2),
    ];
    if (MSXJCFinanceProductType.DEMAND_SAVING != _product.type) {
      timeAxisItems.addAll([
        MSXJCFinanceTimeAxisModel(title: context.l10n().expiry_time, time: date3),
        MSXJCFinanceTimeAxisModel(
            title: context.l10n().finance_got_time, time: date4),
      ]);
    }

    return MSXJCFinanceTimeAxisWidget(
        title: context.l10n().time_axis, items: timeAxisItems);
  }

  /// 尊享收益说明
  Widget _enjoyIncomeTipsWidget() {
    bool flag = _product.isEnjoy || _product.isVipEnjoy;
    if (flag != true) {
      return Container();
    }
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 12),
      decoration: BoxDecoration(
        color: context.cvColors().mainA10,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxIconsMainAlert,
            height: 16,
            width: 16,
          ),
          const SizedBox(
            width: 7,
          ),
          Expanded(
              child: Text(context.l10n().finance_enjoy_income_explain,
                  style: context.h4().copyWith(
                        color: context.cvColors().main,
                        fontWeight: FontWeight.w400,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  ))),
        ],
      ),
    );
  }
}
