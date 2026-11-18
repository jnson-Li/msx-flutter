import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_new_coin_mine_detail.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';

/// 进度条的宽度
double kProgressBarWidth = 130;

/// 进度条的高度
double kProgressBarHeight = 6;

class MSXJCNewCoinMinePageViewCell extends ConsumerStatefulWidget {
  const MSXJCNewCoinMinePageViewCell({
    super.key,
    required this.index,
    required this.productItem,
    required this.currencyConvertMap,
  });

  ///
  final int index;

  ///
  final MSXJCFinanceProductItem? productItem;

  //
  final Map? currencyConvertMap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCNewCoinMinePageViewCellState();
  }
}

class MSX_JCNewCoinMinePageViewCellState extends ConsumerState<MSXJCNewCoinMinePageViewCell> {
  //
  MSXJCFinancialProductsItem? get _financialProductsItem {
    List<MSXJCFinancialProductsItem>? financialProducts = widget.productItem?.productCollections?.first.financialProducts;
    MSXJCFinancialProductsItem? item = financialProducts?[widget.index];
    return item;
  }

  // 标题 ： JC 奖池
  late String _title = "--";

  // 质押currency，赚取interestCurrency
  late String _detailTitle = "--";

  // 池子奖励
  late String _poolReward = "--";

  // 参考年化
  late String _annualization = "-- %";

  // 0
  late String _progressMainBarText = "--";

  // /15,000 JC
  late String _progressSubBarText = "--";

  // 进度条的百分比
  late double _progressBarValue = 0.0;

  // 是否是热门
  late bool _isHot = false;

  // 是否可以申购
  late bool _isCanBug = false;

  //
  late String _ubscribeBtn = context.l10n().finance_subscribe;

  //
  late String? _logoUrl = "";

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  void _initBuildData() {
    if (_financialProductsItem == null) {
      return;
    }
    // 申购 币种大写
    final upperCaseCurrency = _financialProductsItem?.currency?.toUpperCase() ?? "";
    final interestCurrency = _financialProductsItem?.interestCurrency?.toUpperCase() ?? "";
    // JC 奖池
    final currency = _financialProductsItem?.currency?.toUpperCase() ?? "";
    //
    final logoUrl = MSXCurrencyConfigRepository().getCurrencyConfig(currency: currency)?.logo;
    //
    String title = context.l10n().currency_prize_pool.format([currency]);
    // 质押currency，赚取interestCurrency
    String detailTitle = context.l10n().pledge_with_earn.format([upperCaseCurrency, interestCurrency]);
    // 池子奖励
    final rewardPercent = (_financialProductsItem?.rewardPercent?.toDouble() ?? 0) / 100;
    final totalReward = _financialProductsItem?.totalReward?.toDouble() ?? 0;
    Decimal poolRewardDe = "${totalReward * rewardPercent}".decimal;
    String poolReward = "${totalReward * rewardPercent}".toDecimalString(scale: 2, mode: MSXRoundingMode.truncate) ?? '--';
    poolReward = "$poolReward $interestCurrency";
    // 参考年会化
    final annualization = MSXJCPledgeMineMath.getAnnualization(
        productsItem: _financialProductsItem, currencyConvertMap: widget.currencyConvertMap);
    String annualizationStr = annualization.toDecimalString(scale: 2, mode: MSXRoundingMode.truncate) ?? '--';
    annualizationStr = "$annualizationStr%";
    // 0/15,000 JC
    final subscribed = _financialProductsItem?.subscribed?.toDouble() ?? 0;
    final totalQuota = _financialProductsItem?.totalQuota?.toDouble() ?? 0.00001;
    final progressBarText = "$subscribed";
    final totalQuotaText = "/$totalQuota $upperCaseCurrency";
    // 是否是最热
    final isHot = _financialProductsItem?.systemTag?.toUpperCase() == "HOT";
    //
    final isCanBug = MSXJCPledgeMineMath.isCanBug(productsItem: _financialProductsItem);

    setState(() {
      _logoUrl = logoUrl;
      _title = title;
      _detailTitle = detailTitle;
      _poolReward = poolReward;
      _annualization = annualizationStr;
      _progressMainBarText = progressBarText;
      _progressSubBarText = totalQuotaText;
      _progressBarValue = subscribed / totalQuota;
      _isHot = isHot;
      _isCanBug = isCanBug;
      _ubscribeBtn = launchpoolBtnTitle();
    });
  }

  // 申购按钮标题
  String launchpoolBtnTitle() {
    if (_financialProductsItem == null) {
      return "";
    }
    final productType =
        MSXJCFinanceProductType.fromValue(_financialProductsItem?.productType) ?? MSXJCFinanceProductType.NONE;
    final financeProductStatus =
        MSXJCNewCoinMineType.fromValue(_financialProductsItem?.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    if (productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      if (financeProductStatus == MSXJCNewCoinMineType.WARMING || financeProductStatus == MSXJCNewCoinMineType.PENDING) {
        return context.l10n().finance_launchpool_not_started_btn;
      }
      if (financeProductStatus == MSXJCNewCoinMineType.CLOSED) {
        return context.l10n().ended;
      }
      if (financeProductStatus == MSXJCNewCoinMineType.PRE_SUBSCRIBING ||
          financeProductStatus == MSXJCNewCoinMineType.MINING) {
        final subscribed = _financialProductsItem?.subscribed?.toDouble() ?? 0;
        final totalQuota = _financialProductsItem?.totalQuota?.toDouble() ?? 0.00001;
        return subscribed == totalQuota ? context.l10n().launchpool_sell_out_s : context.l10n().finance_subscribe;
      }
    }
    return "";
  }

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    return _buildContextWidget();
  }

  // 奖池
  Widget _buildContextWidget() {
    return Container(
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: context.cvColors().divideSecondLine, // 设置边框颜色
          width: 1, // 设置边框宽度
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          //
          _prizePoolTopWiew(),
          const SizedBox(
            height: 16,
          ),
          Row(
            children: [
              // 池子奖励
              Expanded(
                  flex: 6,
                  child: _topValueBottomTitle(title: context.l10n().pool_reward, value: _poolReward, isLeft: true)),
              const Expanded(child: SizedBox()),
              // 奖池参考年化
              Expanded(
                  flex: 4,
                  child: _topValueBottomTitle(
                      title: context.l10n().award_pool_reference_annualization,
                      value: _annualization,
                      isLeft: false,
                      valueColor: context.cvColors().main)),
            ],
          ),
          const SizedBox(
            height: 16,
          ),
          // 进度条
          _progressBarWidget(),
          // 申购按钮
          subscribeBtnWidget(
              context: context,
              isEnable: _isCanBug,
              title: _ubscribeBtn,
              height: 32,
              bottom: 0,
              onTap: () {
                _pushNewCoinMineDetail();
              }),
          const SizedBox(
            height: 16,
          ),
        ],
      ),
    );
  }

  /// 奖池的头部
  Widget _prizePoolTopWiew() {
    final containerWidth = kJCScreenUtil.screenWidth - 16 * 6 - 0.6 * 2;
    return Container(
        width: containerWidth,
        margin: const EdgeInsets.only(top: 16, bottom: 0),
        // padding: EdgeInsets.only(top: 3, bottom: 3),
        // color: Colors.brown,
        child:
            Column(mainAxisAlignment: MainAxisAlignment.start, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: MSXJCNetWorkImage(
                  _logoUrl ?? "",
                  isCircle: true,
                  fit: BoxFit.fill,
                  // placeholderWidget:
                  //   SvgPicture.asset(
                  //     context.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
                  //   )
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 28,
                alignment: Alignment.centerLeft,
                // color: Colors.green,
                padding: EdgeInsets.zero,
                child: Text(_title,
                    textAlign: TextAlign.left,
                    style: TextStyle(
                      fontSize: 16,
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )),
              ),
              const SizedBox(
                width: 2,
              ),
              Visibility(
                visible: _isHot,
                child: Container(
                  width: 47,
                  height: 28,
                  alignment: Alignment.centerLeft,
                  child: getSvgPictureWH(
                    context: context,
                    imagePath: MsximageAsset.assetSvgMsxFinanceHot,
                    width: 47,
                    height: 20,
                  ),
                ),
              ),
              const SizedBox(
                width: 2,
              ),
              // Expanded(
              //     child: Container(
              //   height: 28,
              //   alignment: Alignment.centerLeft,
              //   // color: Colors.red,
              //   padding: EdgeInsets.zero,
              //   child: Text(_detailTitle,
              //       textAlign: TextAlign.left,
              //       overflow: TextOverflow.ellipsis,
              //       style: context.h6().copyWith(
              //             fontSize: 12,
              //             color: context.cvColors().textDisable,
              //             fontWeight: FontWeight.w400,
              //             height: 1,
              //           ),
              //       strutStyle: const StrutStyle(
              //         forceStrutHeight: true,
              //       )),
              // )),
            ],
          ),
          const SizedBox(
            height: 4,
          ),
          Text(_detailTitle,
              textAlign: TextAlign.left,
              overflow: TextOverflow.ellipsis,
              style: context.font12().copyWith(
                    color: context.cvColors().textSecond,
                    fontWeight: FontWeight.w400,
                    height: 1.5,
                  ),
              strutStyle: const StrutStyle(
                forceStrutHeight: true,
              )),
        ]));
  }

  Widget _topValueBottomTitle({
    required String title,
    required String value,
    Color? valueColor,
    bool isLeft = true,
  }) {
    CrossAxisAlignment crossAxisAlignment = isLeft ? CrossAxisAlignment.start : CrossAxisAlignment.end;
    TextAlign textAlign = isLeft ? TextAlign.left : TextAlign.right;
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: context.h3().copyWith(
                color: valueColor ?? context.cvColors().textFirst,
                fontWeight: FontWeight.w700,
                height: 1.43,
              ),
        ),
        const SizedBox(
          height: 0,
        ),
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: context.h4().copyWith(
                color: context.cvColors().textSecond,
                fontWeight: FontWeight.w400,
                height: 1.5,
              ),
        ),
      ],
    );
  }

  // 进度条
  Widget _progressBarWidget() {
    final containerWidth = kJCScreenUtil.screenWidth - 16 * 6 - 0.6 * 2;
    return Container(
      width: containerWidth,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: containerWidth,
            height: kProgressBarHeight,
            decoration: BoxDecoration(
              color: context.cvColors().bgTagGrey,
              borderRadius: BorderRadius.circular(kProgressBarHeight / 2),
            ),
            child: Row(
              children: [
                (containerWidth * _progressBarValue - 2) > 0
                    ? Container(
                        height: kProgressBarHeight,
                        width: containerWidth * _progressBarValue - 2,
                        decoration: BoxDecoration(
                          color: context.cvColors().main,
                          borderRadius: BorderRadius.circular(kProgressBarHeight / 2),
                        ),
                      )
                    : Container()
              ],
            ),
          ),
          const SizedBox(
            height: 12,
          ),
          SizedBox(
            width: containerWidth,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RichText(
                text: TextSpan(
                  text: _progressMainBarText,
                  style: context.font12().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                  children: <TextSpan>[
                    TextSpan(
                        text: _progressSubBarText,
                        style: context.font12().copyWith(
                              color: context.cvColors().textSecond,
                              fontWeight: FontWeight.w500,
                              height: 1,
                            )),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _pushNewCoinMineDetail() {
    if (_isCanBug == false) {
      return;
    }
    if (MSXUserInfoManager().isLogin() == false) {
      pushToLogin();
      return;
    }
    // - 新币挖矿（按groupid 组合）
    final productsItem = widget.productItem?.productCollections?.first.financialProducts?.first;
    Navigator.push(
      context,
      MSXPerformancePageRoute(
          builder: (context) => MSXJCNewCoinMineDetail(
                financeProductType: MSXJCFinanceProductType.LAUNCH_POOL.value,
                groupId: productsItem?.groupId,
                indexPrizePool: widget.index,
              )),
    );
  }
}
