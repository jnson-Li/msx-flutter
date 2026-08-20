
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_expansion_tile.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_app_recommend_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFinanceRecommendCell extends ConsumerStatefulWidget {
  const MSXJCFinanceRecommendCell({
    super.key,
    required this.model,
    required this.coinItem,
    required this.initiallyExpanded,
  });

  final MSXJCAppRecommendItem model;
  //
  final MSXCurrencyConfig? coinItem;
  //
  final bool? initiallyExpanded;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinanceRecommendCellState();
  }
}

class MSX_JCFinanceRecommendCellState extends ConsumerState<MSXJCFinanceRecommendCell> {

  MSXJCAppRecommendItem get _model {
    return widget.model;
  }
  //
  MSXCurrencyConfig? get _coinItem {
    return widget.coinItem;
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> childrens = [];
    _model.productItems?.forEach((element) {
      childrens.add(_childrenWidget(productItem: element));
    });
    final currency = _model.currency?.toUpperCase() ?? "USDT";
    final balance = "${_model.balance}".toDecimalString(
        scale: _coinItem?.maxPrecision ?? 18,
        minDigits: _coinItem?.maxPrecision ?? 18,
        mode: MSXRoundingMode.floor
    ) ?? "--";
    return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: MSXExpansionTile(
            initiallyExpanded: widget.initiallyExpanded ?? false,
            title: SizedBox(
              height: 56,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: MSXJCNetWorkImage(
                          _coinItem?.logo ?? '',
                          isCircle: true,
                          fit: BoxFit.fill,
                          // placeholderWidget:
                          // SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
                        ),
                      ),
                      const SizedBox(width: 6,),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              _model.currency?.toUpperCase() ?? "--",
                              style: context.h3().copyWith(
                                fontSize: 14,
                                fontWeight: MSXFontWeightXT.medium,
                              ),
                              strutStyle: const StrutStyle(
                                forceStrutHeight: true,
                              )
                          ),
                          const SizedBox(width: 3,),
                          Text(
                              "$balance $currency",
                              style: context.h4().copyWith(
                                fontWeight: MSXFontWeightXT.medium,
                                color: context.cvColors().textDisable,
                              ),
                              strutStyle: const StrutStyle(
                                forceStrutHeight: true,
                              )
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Expanded(child: SizedBox()),
                  Transform(
                    transform: Matrix4.translationValues(17, 0, 0),
                    child: Row(
                      mainAxisAlignment:MainAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                            "APR",
                            style: context.h3().copyWith(
                              fontSize: 14,
                              fontWeight: MSXFontWeightXT.regular,
                            ),
                            strutStyle: const StrutStyle(
                              forceStrutHeight: true,
                            )
                        ),
                        const SizedBox(width: 8,),
                        Text(
                            "${_model.maxApyStr?.toDecimalString()}%",
                            style: context.h3().copyWith(
                              color: context.cvColors().main,
                              fontSize: 14,
                              fontWeight: MSXFontWeightXT.regular,
                            ),
                            strutStyle: const StrutStyle(
                              forceStrutHeight: true,
                            )
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),
            children: childrens
        )
    );
  }

  Widget _childrenWidget({
    required MSXJCProductItem productItem
  }) {
    final productType = MSXJCFinanceProductType.fromValue(productItem.productType);
    final financeCategory = MSXJCFinanceCategoryType.fromValue(productItem.category);
    late String? title = productType?.title(context);
    if (financeCategory == MSXJCFinanceCategoryType.SAVING) {
      title = financeCategory?.title(context);
    }
    List<String> apyList = [];
    final minApy = productItem.minApy ?? 0;
    if (minApy > 0) {
      apyList.add("${productItem.minApyStr?.toDecimalString()}%");
    }
    final maxApy = productItem.maxApy ?? 0;
    if (maxApy > 0) {
      apyList.add("${productItem.maxApyStr?.toDecimalString()}%");
    }
    final apyValue = apyList.join("-");
    return InkWell(
      onTap: (){
        _goToFinancePage(productItem: productItem);
      },
      child: Container(
        margin: const EdgeInsets.only(top: 1),
        child: FractionallySizedBox(
          widthFactor: 1,
          child: Container(
            height: 50,
            color: context.cvColors().bgStrokePrimaryLine,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                    title ?? "--",
                    style: context.h3().copyWith(
                      fontSize: 13,
                      fontWeight: MSXFontWeightXT.regular,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )
                ),
                const Expanded(child: SizedBox()),
                Text(
                    apyValue,
                    style: context.h3().copyWith(
                      fontSize: 13,
                      fontWeight: MSXFontWeightXT.regular,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )
                ),
                const SizedBox(width: 8,),
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxFinanceArrowRight,
                  width: 4.8,
                  height: 8,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textDisable,
                      BlendMode.srcIn
                  ),
                )
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _goToFinancePage({
    required MSXJCProductItem productItem
  }) {
    final productType = MSXJCFinanceProductType.fromValue(productItem.productType);
    // 默认理财总览
    // var path = MSXFinanceRouters.financeOverviewPage;
    var path = MSXFinanceRouters.financeOverviewPageNew;
    // 跳转鲨鱼鳍申购页
    if (productType == MSXJCFinanceProductType.SHARK_FIN) {
      path = MSXFinanceRouters.financeSharkFinPage;
      context.push(path);
      return;
    }
    final financeCategory = MSXJCFinanceCategoryType.fromValue(productItem.category);
    final productId = "${productItem.maxApyProductId}";
    switch (financeCategory) {
      case MSXJCFinanceCategoryType.HASH_RATE:
        // 云算力
        path = MSXFinanceRouters.allHashRateDetail(
          productId: productId,
          productType: productType?.value ?? "",
          interestCurrency: productItem.maxApyInterestCurrency ?? "",
        );
        break;
      case MSXJCFinanceCategoryType.SIMPLE_EARN:
        // 简单赚币
        // path = MSXFinanceRouters.financeOverviewPage;
        path = MSXFinanceRouters.financeOverviewPageNew;
        break;
      case MSXJCFinanceCategoryType.SAVING:
        // 理财宝
        path = MSXFinanceRouters.savingsPurchase(
            currency: _model.currency ?? "",
        );
        break;
      case MSXJCFinanceCategoryType.STAKING:
        // - 质押挖矿（按币种维度排列）
        path = MSXFinanceRouters.posStakingDetail(
          currency: productItem.maxApyCurrency ?? "",
          // productId: productId,
        );
        break;
      default:
        break;
    }
    context.push(path);
  }
}

class MSXJCFinanceRecommendCellShimmer extends StatelessWidget {
  const MSXJCFinanceRecommendCellShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 10),
      padding: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(10),
          border:
          Border.all(color: context.cvColors().inputBackground, width: 1)),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: context.cvColors().white,
              borderRadius: BorderRadius.circular(22),
            ),
          ).intoShimmer(context),
          const SizedBox(width: 6),
          Container(width: 80, height: 12, color: context.cvColors().white)
              .intoShimmer(context),
          const Expanded(child: SizedBox()),
          Container(width: 80, height: 12, color: context.cvColors().white)
              .intoShimmer(context),
        ],
      ),
    );
  }
}
