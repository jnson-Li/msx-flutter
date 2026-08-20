
import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_smh_era_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_pledge_mine_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_kas_statistic_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_kas_history_data_view.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_smh_bottom_btn_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_smh_introduction_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_smh_latest_data_view.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_smh_mine_machine_info.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_smh_rate_cyclical_header.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFinanceKasLandingPage extends StatefulWidget {
  const MSXJCFinanceKasLandingPage({
    super.key,
    required this.productId,
  });

  ///
  final String productId;

  @override
  State<MSXJCFinanceKasLandingPage> createState() => MSX_JCFinanceKasLandingPageState();
}

class MSX_JCFinanceKasLandingPageState extends State<MSXJCFinanceKasLandingPage> {
  //
  final _refreshController = RefreshController(initialRefresh: false);
  //
  final _repository = MSXFinanceRepository();
  //
  late MSXJCFinancialProductsItem? _productsItem = MSXJCFinancialProductsItem();
  //
  late List<MSXCurrencyConfig?> _coinConfig = [];
  //
  late String _logoUrl = "";
  //
  late String _headerTitle = "";
  //
  late MSXJCFinanceProductType _productType = MSXJCFinanceProductType.RATE_CYCLICAL;
  //
  final List<MSXJCSMHEraModel> _eraModels = [];
  //
  late List<MSXJCKasMonthGroupModel> _monthGroupModels = [];
  // 当前纪元
  late MSXJCSMHEraModel? _currentEpochModel;
  // 持仓的数据
  late Decimal _productPosition = 0.decimal;
  // 产品的收益
  late Decimal _productInterest = 0.decimal;
  // 所有币种折算价格
  late Map? _currencyConvertMap = {};
  // 是否可以购买
  late bool _isCanBug = false;
  //
  late String _productPrice = "0.00";
  //
  late String _officialSite = "";
  //
  late MSXJCKasStatisticModel _kasStatisticModel = MSXJCKasStatisticModel();

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _refreshData();
  }

  void _initBuildData() {
    final productId = _productsItem?.id ?? 0;
    if (productId == 0) {
      return;
    }
    //
    final productType = MSXJCFinanceProductType.fromValue(_productsItem?.productType) ?? MSXJCFinanceProductType.RATE_CYCLICAL;
    //
    final logoUrl = _coinConfig.firstWhereOrNull((element) => element?.currency?.toLowerCase() == _productsItem?.interestCurrency?.toLowerCase())?.logo;
    //
    String lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    String languageName = _productsItem?.productNames?.firstWhereOrNull((element) => element?.language == lang)?.name ?? "";
    if (languageName.isEmpty) {
      languageName = _productsItem?.productNames?.first?.name ?? "";
    }
    bool isCanBug = MSXJCPledgeMineMath.isCanBug(productsItem: _productsItem);
    // 每份日收益
    final productPrice = MSXJCPledgeMineMath.getInterestCurrencyPrice(
      productsItem: _productsItem,
      currencyConvertMap: _currencyConvertMap,
    ).formatString(digits: 3);
    //
    final officialSite = _productsItem?.officialSite;

    setState(() {
      _productType = productType;
      _logoUrl = logoUrl ?? "";
      _headerTitle = languageName;
      _isCanBug = isCanBug;
      _productPrice = productPrice;
      _officialSite = officialSite ?? "";
    });
  }

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    List<Widget> rowChildren = [];
    if (_logoUrl.isNotNullOrEmpty) {
      rowChildren.add(
          SizedBox(
            width: 20,
            height: 20,
            child: MSXJCNetWorkImage(
              _logoUrl,
              isCircle: true,
              fit: BoxFit.fill,
            ),
          )
      );
      rowChildren.add(
          const SizedBox(
            width: 4,
          )
      );
    }
    if (_headerTitle.isNotNullOrEmpty) {
      rowChildren.add(
          appBarTitle(context: context, title: _headerTitle)
      );
    }
    List<Widget>? actions;
    if (_officialSite.isNotNullOrEmpty) {
      actions = [
        InkWell(
          onTap: () {
            pushToWebView(url: _officialSite);
          },
          child: SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWalletsRechargeQuestion),
            width: 20,
            height: 20,
          ),
        ),
      ];
    }
    // SMH 算力挖矿
    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      onPanDown: (_) {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: context.cvColors().bgFirst,
        appBar: MSXJCAppBar(
          titleWidget: Container(
            alignment: Alignment.center,
            constraints: BoxConstraints(
              maxWidth: kJCScreenUtil.screenWidth - (20 * 2 + 16 * 4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: rowChildren,
            ),
          ),
          actions: actions,
        ),
        body: _getBody(),
      ),
    );
  }

  Widget _getBody() {
    if (_productsItem == null ||
        _productsItem?.id == null) {
      return MSXEmptyDataWidget(
        prompt: context.l10n().no_data,
        isCenter: true,
      );
    }

    return Stack(
      children: [
        SmartRefresher(
          controller: _refreshController,
          enablePullUp: false,
          enablePullDown: true,
          onRefresh: () async {
            _refreshData();
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(left: 16, right: 16),
            child: Column(
              children: [
                // 介绍和头图
                MSXJCSmhRateCyclicalHeader(
                  productsItem: _productsItem,
                  productPrice: _productPrice,
                ),
                // 最新数据
                _kasStatisticModel.date.isNullOrEmpty ? const SizedBox() : MSXJCSmhLatestDataView(
                  productsItem: _productsItem,
                  currentEpochModel: _currentEpochModel,
                  currencyConvertMap: _currencyConvertMap,
                  kasStatisticModel: _kasStatisticModel,
                ),
                // 历史数据
                MSXJCKasHistoryDataWidget(
                  monthGroupModels: _monthGroupModels,
                ),
                // 矿机介绍
                MSXJCSMHMineMachineInfoView(
                  productsItem: _productsItem,
                ),
                // 项目介绍
                MSXJCSmhIntroductionWidget(
                  productsItem: _productsItem,
                ),
                //
                const SizedBox(height: 190 + 30,),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: MSXJCSmhBottomBtnWidget(
            productsItem: _productsItem,
            productPosition: _productPosition,
            productInterest: _productInterest,
            isEnable: _isCanBug,
            onTap: () {
              if (MSXUserInfoManager().isLogin() == false) {
                pushToLogin();
              } else {
                final path = MSXFinanceRouters.hashRateDetail(
                  productId: widget.productId,
                  productType: _productType.value,
                );
                context.push(path);
              }
            },
          ),
        )
      ],
    );
  }

  _finishLoad() {
    if (_refreshController.isLoading) {
      _refreshController.loadComplete();
    }
    if (_refreshController.isRefresh) {
      _refreshController.refreshCompleted();
    }
  }

  //MARK: ---------- 网络请求的 ----------
  void _refreshData() {
    List<Future> futures = [
      _spotCoinList(),
      _getFinanceProductById(),
      _getSMHEraModels(),
      _getProductPosition(),
      _getProductInterest(),
      _getCurrencyConvert(),
      _getkasStatisticList(),
    ];

    Future.wait(futures).then((value) => {
      // _refreshController.refreshCompleted()
    });
  }

  /// 刷新当前页
  Future<void> _getFinanceProductById() async {
    MSXLoading.show();
    _repository.getFinanceProductById(
      categories: MSXJCFinanceCategoryType.HASH_RATE,
      productId: widget.productId,
    ).then((value) {
      MSXLoading.dismiss();
      _finishLoad();
      if (value == null) {
        // context.replace(MSXFinanceRouters.financeOverviewPage);
        context.replace(MSXFinanceRouters.financeOverviewPageNew);
        return;
      }
      final productsItem = value.productCollections?.first.financialProducts?.first;
      // 产品未找到（后台隐藏产品或其他原因），跳转到理财总览
      if (productsItem == null) {
        // context.replace(MSXFinanceRouters.financeOverviewPage);
        context.replace(MSXFinanceRouters.financeOverviewPageNew);
        return;
      }
      setState(() {
        _productsItem = productsItem;
      });
    });
  }

  /// 获取币种的配置列表
  Future<void> _spotCoinList() async {
    MSXWalletRepository().getSpotCoinList(null).then((value) {
      if (value != null && value.isNotEmpty) {
        setState(() {
          _coinConfig = value;
        });
      }
    });
  }

  Future<void> _getSMHEraModels() async {
    _eraModels.clear();
    final eraModel = MSXJCPledgeMineMath.currentEpochModel();
    setState(() {
      _currentEpochModel = eraModel;
    });
    _eraModels.add(eraModel);
    MSXJCPledgeMineMath.getSMHEraModels(
        eraModel: eraModel,
        limit: 1
    ).then((value) {
      setState(() {
        _eraModels.addAll(value);
      });
    });
  }

  // 持仓数据
  Future<void> _getProductPosition() async {
    if (MSXUserInfoManager().isLogin() == false) {
      return;
    }
    _repository.getProductPosition(productId: widget.productId.toInt()).then((value) {
      setState(() {
        _productPosition = value;
      });
    });
  }

  // 获取用户某个产品的收益
  Future<void> _getProductInterest() async {
    if (MSXUserInfoManager().isLogin() == false) {
      return;
    }
    _repository.getFinanceProductInterest(productId: widget.productId).then((value) {
      setState(() {
        _productInterest = value;
      });
    });
  }

  // 获取所有币种折算价格
  Future<void> _getCurrencyConvert() async {
    MSXFinanceRepository().getCurrencyConvert().then((value) {
      setState(() {
        _currencyConvertMap = value;
      });
    });
  }

  // 获取KAS的历史数据
  Future<void> _getkasStatisticList() async {
    List<MSXJCKasMonthGroupModel> monthGroupModels = [];
    _repository.getkasStatisticList().then((value) {
      setState(() {
        _kasStatisticModel = value.first;
      });
      for (var element in value) {
        DateTime dateTime = DateTime.parse(element.date ?? "");
        final yyMM = DateFormat('yy/MM').format(dateTime);
        late MSXJCKasMonthGroupModel? monthGroupModel;
        int index = monthGroupModels.lastIndexWhere((element) => element.yyMM == yyMM);
        if (index >=0 && index < monthGroupModels.length) {
          monthGroupModel = monthGroupModels[index];
          final models = monthGroupModel.models ?? [];
          models.add(element);
          monthGroupModel.models = models;
          monthGroupModels[index] = monthGroupModel;
        } else {
          // 每个月的第一天
          monthGroupModel = MSXJCKasMonthGroupModel(
            date: element.date,
            yyMM: yyMM,
            models: [element],
          );
          monthGroupModels.add(monthGroupModel);
        }
      }
      monthGroupModels = monthGroupModels.reversed.toList();
      setState(() {
        _monthGroupModels = monthGroupModels;
      });
    });
  }

}
