import 'dart:async';

import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_header.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_cloud_power_header_widget.dart';

/// 进度条的宽度
double kProgressBarWidth = 130;

/// 进度条的高度
double kProgressBarHeight = 6;

class MSXJCCloudPowerCell extends ConsumerStatefulWidget {
  const MSXJCCloudPowerCell({
    super.key,
    required this.index,
    required this.coinConfig,
    this.productItem,
    this.top = 0,
  });

  //
  final int index;
  //
  final double top;
  //
  final MSXJCFinanceProductItem? productItem;
  //
  final List<MSXCurrencyConfig?> coinConfig;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCCloudPowerCellState();
  }
}

class MSX_JCCloudPowerCellState extends ConsumerState<MSXJCCloudPowerCell> {
  MSXJCFinancialProductsItem? get _productsItem {
    List<MSXJCFinancialProductsItem>? financialProducts =
        widget.productItem?.productCollections?.first.financialProducts;
    MSXJCFinancialProductsItem? item = financialProducts?.first;
    return item;
  }
  /// 币的图标
  late String? _iconPath = "";
  /// 多币种收益
  late List<String>? _iconPaths = [];
  /// 产品名称
  late String _headerTitle = "--";
  ///
  late List<MSXJCNewCoinMineHeaderModel> _headerItems = [];
  ///
  late MSXJCNewCoinMineType _financeProductStatus = MSXJCNewCoinMineType.NONE;
  /// 每份算力
  late String _hashRatePerShare = "";
  /// 挖矿期限
  late String _minePeriod = "";
  // 申购时间
  late String _referenceTime = "";
  // 挖矿开始时间
  late String _workStartTime = "";
  // 挖矿结束时间
  late String _workEndTime = "";
  // 每份价格
  late String _productPrice = "";
  /// 定时器
  Timer? _timer;
  /// 倒计时的总时间
  late int _seconds;
  /// 每份日收益
  late String _singleMinMaxValue = "";
  /// 倒计时的title
  late String _countDownTitle = "";
  ///
  late String _progressTitle = "0/0 ${context.l10n().piece}";
  late double _progressValue = 0;
  // 是否可以申购
  late bool _isCanBug = false;
  // 是否可以申购
  late bool _isHot = false;
  //
  late MSXJCFinanceProductType _productType = MSXJCFinanceProductType.HASH_RATE;
  //
  // late String _currentEraStart = "--";
  //
  late String _currentEraEnd = "--";
  //
  final _defaultDft = DateFormat('yyyy-MM-dd HH:mm');
  //
  late String _subscribeBtnTitle = "";

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    super.dispose();
    _cancelTimer();
  }

  /// 开始倒计时
  void _startTimer() {
    _cancelTimer();
    const period = Duration(seconds: 1);
    _timer = Timer.periodic(period, (timer) {
      setState(() {
        _seconds--;
      });
      if (_seconds <= 0) {
        _cancelTimer();
      }
    });
  }

  /// 结束倒计时
  void _cancelTimer() {
    if (_timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    return _buildContextWidget();
  }

  void _initBuildData() {
    List<MSXJCFinancialProductsItem>? financialProducts = widget.productItem?.productCollections?.first.financialProducts;
    MSXJCFinancialProductsItem? item = financialProducts?.first;
    if (item == null) {
      return;
    }
    final currency = item.currency?.toUpperCase() ?? "";
    //
    MSXJCNewCoinMineType financeProductStatus = MSXJCNewCoinMineType.fromValue(item.financeProductStatus) ?? MSXJCNewCoinMineType.CLOSED;
    //
    final productType = MSXJCFinanceProductType.fromValue(item.productType) ?? MSXJCFinanceProductType.HASH_RATE;
    //
    bool isHot = item.systemTag?.toUpperCase() == "HOT";
    //
    bool isCanBug = true;
    if (productType != MSXJCFinanceProductType.RATE_CYCLICAL) {
      isCanBug = MSXJCPledgeMineMath.isCanBug(productsItem: item);
    }
    _iconPaths = [];
    _iconPath = null;

    if (item.multiInterestIs == true) {
      // 多币种收益的
      List<String>? iconPaths = [];
      final interestCurrencies = item.interestCurrencies ?? [];
      for (var value in interestCurrencies) {
        final logoUrl = widget.coinConfig.firstWhereOrNull((element) => element?.currency?.toLowerCase() == value?.interestCurrency?.toLowerCase())?.logo ?? "";
        iconPaths.add(logoUrl);
      }
       _iconPaths = iconPaths;
    } else {
      // 收益币种的logo
      final logoUrl = widget.coinConfig.firstWhereOrNull((element) => element?.currency?.toLowerCase() == item.interestCurrency?.toLowerCase())?.logo ?? "";
       _iconPath = logoUrl;
    }
    //
    String lang = MSXAppInfoManager().appInfo?.lang ?? 'en';
    String languageName = item.productNames?.firstWhereOrNull((element) => element?.language == lang)?.name ?? "";
    if (languageName.isEmpty) {
      languageName = item.productNames?.first?.name ?? "";
    }
    // final headerTitle = context.l10n().node_power_param.format([languageName]);
    //
    List<MSXJCNewCoinMineHeaderModel> headerItems = [];
    if (item.officialSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(
            siteType: MSXJCSiteType.officialSite,
            url: item.officialSite ?? ""
        ),
      );
    }
    if (item.regulationSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(
            siteType: MSXJCSiteType.regulationSite,
            url: item.regulationSite ?? ""
        ),
      );
    }
    // 每份算力
    final hashRatePerShare = "${item.hashRatePerShare} ${item.hashRateUnit}";
    // 挖矿期限
    int duration = item.duration ?? 0;
    String minePeriod = "--";
    if (duration <= 0) {
      minePeriod = context.l10n().rate_persistent;
    } else {
      minePeriod = "${item.duration} ${context.l10n().day}";
    }
    //
    String subscribeStartTime = DateFormat('MMdd').format(DateTime.fromMillisecondsSinceEpoch(item.subscribeStartTime?.toInt() ?? 0));
    String subscribeEndTime = DateFormat('MMdd').format(DateTime.fromMillisecondsSinceEpoch(item.subscribeEndTime?.toInt() ?? 0));
    String referenceTime = "$subscribeStartTime - $subscribeEndTime (UTC)";
    if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // 云算力 持续性 - 申购开始时间
      referenceTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(item.subscribeStartTime?.toInt() ?? 0));
    }
    // 挖矿开始时间
    String currentEraEnd = "--";
    late String workStartTime = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.fromMillisecondsSinceEpoch(item.workStartTime?.toInt() ?? 0));
    late String workEndTime = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.fromMillisecondsSinceEpoch(item.workEndTime?.toInt() ?? 0));
    if (productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      int cycle = _productsItem?.cycle?.toInt() ?? 0;
      int index = MSXJCPledgeMineMath.epochIndex(productsItem: _productsItem);
      DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(_productsItem?.workStartTime ?? 0);
      DateTime startDateTime = dateTime.add(Duration(days: index * cycle));
      DateTime endDateTime = startDateTime.add(Duration(days: cycle));
      workStartTime = _defaultDft.format(startDateTime);
      currentEraEnd = _defaultDft.format(endDateTime);
    } else if (productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // 挖矿期间
      if (_financeProductStatus == MSXJCNewCoinMineType.MINING) {
        DateTime now = DateTime.now();
        DateTime tomorrow = now.add(const Duration(days: 1));
        // 设置时间为UTC 0点
        DateTime tomorrowAt0AM = DateTime.utc(tomorrow.year, tomorrow.month, tomorrow.day, 0, 0, 0).toLocal();
        workStartTime = _defaultDft.format(tomorrowAt0AM);
        // 期限
        final duration = _productsItem?.duration ?? 0;
        if (duration > 0) {
          DateTime workEndDateTime = tomorrowAt0AM.add(Duration(days: duration));
          workEndTime = _defaultDft.format(workEndDateTime);
        } else {
          workEndTime = context.l10n().rate_persistent;
        }
      } else {
        workStartTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_productsItem?.workStartTime ?? 0));
        workEndTime = context.l10n().rate_persistent;
        if (duration > 0) {
          workEndTime = _defaultDft.format(DateTime.fromMillisecondsSinceEpoch(_productsItem?.workEndTime ?? 0));
        }
      }
    }
    // 每份价格
    String productPrice = item.productPrice ?? "";
    productPrice = "$productPrice $currency";
    // 倒计时的时间
    int seconds = MSXJCPledgeMineMath.getSeconds(
      productsItem: item,
    );
    // 倒计时的title
    String countDownTitle = MSXJCPledgeMineMath.getCountDownTitle(
      context: context,
      productsItem: item,
    );
    //
    // 获取收益币种的精度
    final interestCurrency = item.interestCurrency?.toUpperCase() ?? "";
    // 每份日收益
    // final maxPrecision = widget.coinConfig.firstWhereOrNull((element) => element?.currency?.toUpperCase() == interestCurrency)?.maxPrecision ?? 0;
    // final values = MSXJCPledgeMineMath.getSingleMinMaxValue(productsItem: _productsItem);
    // final minValue = values.first.formatString(digits: maxPrecision);
    // final maxValue = values.last.formatString(digits: maxPrecision);
    // final singleMinMaxValue = "$minValue - $maxValue $interestCurrency";
    late String singleMinMaxValue = "--";
    if (item.multiInterestIs == true) {
      // 10LTC + 100DOGE
      List<String>? values = [];
      final interestCurrencies = item.interestCurrencies ?? [];
      for (var item in interestCurrencies) {
        values.add(
          "${item?.value}${item?.interestCurrency?.toUpperCase()}"
        );
      }
      singleMinMaxValue = values.join(" + ");
    } else {
      // 2.64-2.83 SWARM
      singleMinMaxValue = "${item.dailyMinOutput} - ${item.dailyMaxOutput} $interestCurrency";
    }
      //
    String progressTitle = "${item.subscribed}/${item.totalQuota} ${context.l10n().piece}";
    double progressValue = (item.subscribed?.toDouble() ?? 0) / (item.totalQuota?.toDouble() ?? 0.0000001);
    if (progressValue < 0) {
      progressValue = 0;
    } else if (progressValue > 1) {
      progressValue = 1;
    }
    String subscribeBtnTitle = progressValue >= 1 ? context.l10n().sell_out_s : context.l10n().finance_subscribe;
    if (productType == MSXJCFinanceProductType.RATE_PERSISTENT && interestCurrency == "KAS") {
      subscribeBtnTitle = context.l10n().view_more;
      // 落地页的可以直接进群
      isCanBug = true;
    } else if (productType == MSXJCFinanceProductType.RATE_CYCLICAL && interestCurrency == "SMH") {
      subscribeBtnTitle = context.l10n().view_more;
      // 落地页的可以直接进群
      isCanBug = true;
    }

    setState(() {
      _currentEraEnd = currentEraEnd;
      // _currentEraStart = currentEraStart;
      _productType = productType;
      _isHot = isHot;
      _headerTitle = languageName;
      _headerItems = headerItems;
      _financeProductStatus = financeProductStatus;
      _hashRatePerShare = hashRatePerShare;
      _minePeriod = minePeriod;
      _referenceTime = referenceTime;
      _workStartTime = workStartTime;
      _workEndTime = workEndTime;
      _productPrice = productPrice;
      _seconds = seconds;
      _countDownTitle = countDownTitle;
      _singleMinMaxValue = singleMinMaxValue;
      _progressTitle = progressTitle;
      _progressValue = progressValue;
      _isCanBug = isCanBug;
      _subscribeBtnTitle = subscribeBtnTitle;
    });
  }

  Widget _buildContextWidget() {
    List<Widget> columnChildren = [
      MSXJCCloudPowerHeaderWidget(
        title: _headerTitle,
        iconPath: _iconPath,
        iconPaths: _iconPaths,
        items: _headerItems,
        isHot: _isHot,
        financeProductStatus: _financeProductStatus,
      ),
      // 每份算力
      cellTitleValueWidget(
          context: context,
          title: context.l10n().each_computing_power,
          value: _hashRatePerShare,
          top: 16
      ),
      // 挖矿期限
      cellTitleValueWidget(
        context: context,
        title: context.l10n().mining_period,
        value: _minePeriod,
      ),
    ];
    if (_productType == MSXJCFinanceProductType.HASH_RATE) {
      columnChildren.add(
        // 申购期间
        cellTitleValueWidget(
          context: context,
          title: context.l10n().reference_time,
          value: _referenceTime,
        ),
      );
      columnChildren.add(
        // 挖矿开始时间
        cellTitleValueWidget(
          context: context,
          title: context.l10n().mining_start_time,
          value: _workStartTime,
        ),
      );
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      // columnChildren.add(
      //   // 申购开始时间
      //   cellTitleValueWidget(
      //     context: context,
      //     title: context.l10n().subscription_start_time,
      //     value: _referenceTime,
      //   ),
      // );
      columnChildren.add(
        // 挖矿开始时间
        cellTitleValueWidget(
          context: context,
          title: context.l10n().mining_start_time,
          value: _workStartTime,
        ),
      );
      columnChildren.add(
        // 挖矿结束时间
        cellTitleValueWidget(
          context: context,
          title: context.l10n().mining_end_time,
          value: _workEndTime,
        ),
      );
    } else if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      columnChildren.add(
        // 当前纪元开始
        cellTitleValueWidget(
          context: context,
          title: context.l10n().current_era_start,
          // value: _currentEraStart,
          value: _workStartTime,
        ),
      );
      columnChildren.add(
        // 当前纪元结束
        cellTitleValueWidget(
          context: context,
          title: context.l10n().current_era_end,
          value: _currentEraEnd,
        ),
      );
    }

    columnChildren.add(
      Container(
        height: 1,
        margin: const EdgeInsets.only(top: 20, bottom: 20),
        decoration: BoxDecoration(
          color: context.cvColors().inputBackground,
        ),
      ),
    );
    columnChildren.add(
      SizedBox(
        width: kJCScreenUtil.screenWidth - 32,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // 每份价格
            _topValueBottomTitle(
              title: context.l10n().price_per_unit,
              value: _productPrice,
              textAlign: TextAlign.left,
            ),
            const SizedBox(width: 10,),
            // 每份日收益
            Flexible(
              child: _topValueBottomTitle(
                title: context.l10n().daily_earnings_per_share,
                value: _singleMinMaxValue,
                textAlign: TextAlign.right,
                valueColor: context.cvColors().main,
              ),
            ),
          ],
        ),
      ),
    );
    columnChildren.add(
      // 进度条
      _progressBarWidget(),
    );
    columnChildren.add(
      // 申购按钮
      subscribeBtnWidget(
          context: context,
          isEnable: _isCanBug,
          title: _subscribeBtnTitle,
          bottom: _seconds > 0 ? 14 : 0,
          onTap: () {
            _pushAllHashRateDetail();
          }
      ),
    );
    if (_seconds > 0) {
      columnChildren.add(
        // 距预申购开始 距当前纪元结束
        leftTitleRightTimeWidget(context: context, title: _countDownTitle, seconds: _seconds),
      );
    }
    return Container(
      margin: EdgeInsets.only(left: 16, right: 16, bottom: 6, top: widget.top),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 20, bottom: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: context.cvColors().bgStrokeTertiaryLine,
          width: 1,
        ),
      ),
      child: Column(
        children: columnChildren,
      ),
    );
  }

  Widget _topValueBottomTitle({
    required String title,
    required String value,
    Color? valueColor,
    TextAlign? textAlign,
  }) {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    if (textAlign == TextAlign.right || textAlign == TextAlign.end) {
      crossAxisAlignment = CrossAxisAlignment.end;
    }
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        FittedBox(
          fit: BoxFit.contain,
          child: Text(
              value,
              textAlign: textAlign,
              style: context.h3().copyWith(
                color: valueColor ?? context.cvColors().textFirst,
                fontWeight: FontWeight.w700,
                height: 1,
              ),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )
          ),
        ),
        const SizedBox(
          height: 4,
        ),
        Text(
            title,
            textAlign: textAlign,
            style: context.h4().copyWith(
              color: context.cvColors().textDisable,
              fontWeight: FontWeight.w400,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        )
      ],
    );
  }

  // 进度条
  Widget _progressBarWidget() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: kProgressBarWidth,
            height: kProgressBarHeight,
            decoration: BoxDecoration(
              color: context.cvColors().bgTagGrey,
              borderRadius: BorderRadius.circular(3),
            ),
            child: Row(
              children: [
                Container(
                  width: kProgressBarWidth * _progressValue,
                  height: kProgressBarHeight,
                  decoration: BoxDecoration(
                    color: context.cvColors().main,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: Container()),
          Text(
              _progressTitle,
              textAlign: TextAlign.right,
              style: context.h4().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: FontWeight.w500,
                height: 1,
              ),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )
          )
        ],
      ),
    );
  }

  void _pushAllHashRateDetail() {
    if (_isCanBug == false) {
      return;
    }
    final financialProductsItem = widget.productItem?.productCollections?.first.financialProducts?.first;
    final productId = financialProductsItem?.id ?? 0;
    final productType = financialProductsItem?.productType ?? "HASH_RATE";
    final interestCurrency = financialProductsItem?.interestCurrency ?? "";
    if (productType != "RATE_CYCLICAL" && productType != "RATE_PERSISTENT") {
      // 不是 SMH 落地页 和 KAS 落地页，是一次性理财产品
      if (MSXUserInfoManager().isLogin() == false) {
        pushToLogin();
        return;
      }
    }
    final path = MSXFinanceRouters.allHashRateDetail(
      productId: productId.toString(),
      productType: productType,
      interestCurrency: interestCurrency,
    );
    context.push(path);
  }
}

class MSXJCCloudPowerCellShimmer extends StatelessWidget {
  const MSXJCCloudPowerCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16, top: 10),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 20, bottom: 16),
      decoration: BoxDecoration(
        color: context.cvColors().inputBackground,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.cvColors().white,
                  borderRadius: BorderRadius.circular(22),
                ),
              ).intoShimmer(context),
              const SizedBox(
                width: 8,
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 200,
                    height: 16,
                    decoration: BoxDecoration(
                      color: context.cvColors().white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ).intoShimmer(context),
                  const SizedBox(
                    height: 5,
                  ),
                  Container(
                    width: 108,
                    height: 11,
                    decoration: BoxDecoration(
                      color: context.cvColors().white,
                      borderRadius: BorderRadius.circular(22),
                    ),
                  ).intoShimmer(context),
                ],
              )
            ],
          ),
          const SizedBox(
            height: 16,
          ),
          _titleValue(context),
          const SizedBox(
            height: 14,
          ),
          _titleValue(context),
          const SizedBox(
            height: 14,
          ),
          _titleValue(context),
          const SizedBox(
            height: 14,
          ),
          _titleValue(context),
          const SizedBox(
            height: 20,
          ),
          Container(
            height: 1,
            decoration: BoxDecoration(
              color: context.cvColors().inputBackground,
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _topValueBottomTitle(context: context, textAlign: TextAlign.left),
              _topValueBottomTitle(
                context: context,
                textAlign: TextAlign.right,
              ),
            ],
          ),
          // 进度条
          _progressBarWidget(context),
          // 申购按钮
          const SizedBox(
            height: 18,
          ),
          Container(
            width: kJCScreenUtil.screenWidth - 16 * 4,
            height: 30,
            decoration: BoxDecoration(
              color: context.cvColors().white,
              borderRadius: BorderRadius.circular(5),
            ),
          ).intoShimmer(context),
          const SizedBox(
            height: 18,
          ),
          // 距离申购时间
          _titleValue(context),
        ],
      ),
    );
  }

  Widget _titleValue(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          width: 72,
          height: 12,
          decoration: BoxDecoration(
            color: context.cvColors().white,
            borderRadius: BorderRadius.circular(22),
          ),
        ).intoShimmer(context),
        Container(
          width: 100,
          height: 12,
          decoration: BoxDecoration(
            color: context.cvColors().white,
            borderRadius: BorderRadius.circular(22),
          ),
        ).intoShimmer(context),
      ],
    );
  }

  Widget _topValueBottomTitle({
    required BuildContext context,
    TextAlign? textAlign,
  }) {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    if (textAlign == TextAlign.right || textAlign == TextAlign.end) {
      crossAxisAlignment = CrossAxisAlignment.end;
    }
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 50,
          height: 18,
          decoration: BoxDecoration(
            color: context.cvColors().white,
            borderRadius: BorderRadius.circular(22),
          ),
        ).intoShimmer(context),
        const SizedBox(
          height: 4,
        ),
        Container(
          width: 48,
          height: 12,
          decoration: BoxDecoration(
            color: context.cvColors().white,
            borderRadius: BorderRadius.circular(22),
          ),
        ).intoShimmer(context),
      ],
    );
  }

  // 进度条
  Widget _progressBarWidget(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: 130,
            height: 6,
            decoration: BoxDecoration(
              color: context.cvColors().bgTagGrey,
              borderRadius: BorderRadius.circular(3),
            ),
          ).intoShimmer(context),
          Expanded(child: Container()),
          Container(
            width: 65,
            height: 12,
            decoration: BoxDecoration(
              color: context.cvColors().bgTagGrey,
              borderRadius: BorderRadius.circular(3),
            ),
          ).intoShimmer(context),
        ],
      ),
    );
  }
}
