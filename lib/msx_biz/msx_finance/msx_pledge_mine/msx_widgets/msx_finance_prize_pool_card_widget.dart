import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_header.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCFinancePrizePoolCardWidget extends ConsumerStatefulWidget {
  const MSXJCFinancePrizePoolCardWidget({
    super.key,
    this.iconPath,
    this.productsItem,
    required this.productPrice,
  });

  //
  final MSXJCFinancialProductsItem? productsItem;

  //
  final String? iconPath;

  // 价格：1.0000 USDT 带单位
  final String productPrice;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinancePrizePoolCardWidgetState();
  }
}

class MSX_JCFinancePrizePoolCardWidgetState extends ConsumerState<MSXJCFinancePrizePoolCardWidget> {
  MSXJCFinancialProductsItem? get _productsItem {
    return widget.productsItem;
  }

  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    if (_productsItem == null) {
      return const SizedBox();
    }
    //
    // final productPrice = _productsItem!.productPrice?.decimal.formatString(digits: _productsItem!.currencyPrecision ?? 6);
    // final currency = _productsItem!.currency?.toUpperCase() ?? "USDT";
    //
    List<MSXJCNewCoinMineHeaderModel> headerItems = [];
    if (_productsItem!.whitePaperSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(siteType: MSXJCSiteType.whitePaperSite, url: _productsItem!.whitePaperSite ?? ""),
      );
    }
    if (_productsItem!.officialSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(siteType: MSXJCSiteType.officialSite, url: _productsItem!.officialSite ?? ""),
      );
    }
    if (_productsItem!.regulationSite.isNotNullOrEmpty) {
      headerItems.add(
        MSXJCNewCoinMineHeaderModel(siteType: MSXJCSiteType.regulationSite, url: _productsItem!.regulationSite ?? ""),
      );
    }
    //
    MSXJCNewCoinMineType financeProductStatus =
        MSXJCNewCoinMineType.fromValue(_productsItem!.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;

    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 16),
      decoration: BoxDecoration(
        border: Border.all(
            color: context.cvColors().borderSubtle,
            width: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          MSXJCNewCoinMineHeader(
            iconPath: widget.iconPath,
            priceText: widget.productPrice,
            items: headerItems,
            interestCurrency: _productsItem!.interestCurrency?.toUpperCase() ?? "--",
            financeProductStatus: financeProductStatus,
          ),
          Container(
            height: 0.5,
            margin: const EdgeInsets.only(top: 14),
            color: context.cvColors().borderSubtle,
          ),
          const SizedBox(
            height: 14,
          ),
          //
          _rowWidget(),
        ],
      ),
    );
  }

  Widget _rowWidget() {
    String interestCurrency = _productsItem?.interestCurrency?.toUpperCase() ?? "";
    List<Widget> childrens = [];
    // "池子奖励", "每日奖励", "挖矿期限"
    List<String> titles = [context.l10n().pool_reward, context.l10n().daily_rewards, context.l10n().mining_period];

    // 池子奖励
    final rewardPercent = (_productsItem?.rewardPercent?.toDouble() ?? 0) / 100;
    final totalReward = _productsItem?.totalReward?.toDouble() ?? 0;
    final currencyPrecision = 2;
    Decimal poolRewardDe = "${totalReward * rewardPercent}".decimal;
    String poolReward = poolRewardDe.formatString(digits: currencyPrecision);
    // 挖矿期限
    int duration = _productsItem?.duration ?? 0;
    // 每日奖励
    String dayReward = "0.00";
    if (duration != 0) {
      Decimal dayRewardDe = (poolRewardDe.toDouble() / duration.toDouble()).decimal;
      dayReward = dayRewardDe.formatString(digits: currencyPrecision);
    }
    // 进程
    MSXJCNewCoinMineType financeProductStatus =
        MSXJCNewCoinMineType.fromValue(_productsItem?.financeProductStatus) ?? MSXJCNewCoinMineType.NONE;
    int process = MSXJCPledgeMineMath.getProcess(
      productsItem: _productsItem,
      financeProductStatus: financeProductStatus,
    );
    String processDeadline = "$process/${_productsItem!.duration}";
    List<String> values = [
      poolReward,
      dayReward,
      "$duration ${context.l10n().day}",
    ];
    List<String> types = [
      interestCurrency,
      interestCurrency,
      "($processDeadline)",
    ];
    for (int index = 0; index < titles.length; index++) {
      childrens.add(_partColumnWidget(
        title: titles[index],
        value: values[index],
        type: types[index],
        textAlign: TextAlign.left,
      ));
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: childrens.map((child) => Expanded(child: child)).toList(),
    );
  }

  Widget _partColumnWidget({
    required String title,
    required String value,
    required String type,
    required TextAlign textAlign,
  }) {
    CrossAxisAlignment crossAxisAlignment = CrossAxisAlignment.start;
    if (textAlign == TextAlign.left || textAlign == TextAlign.start) {
      crossAxisAlignment = CrossAxisAlignment.start;
    } else if (textAlign == TextAlign.center) {
      crossAxisAlignment = CrossAxisAlignment.start;
    } else if (textAlign == TextAlign.right || textAlign == TextAlign.end) {
      crossAxisAlignment = CrossAxisAlignment.end;
    }
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(title,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: context.font14().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400,
                  height: 1.43,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
        const SizedBox(
          height: 5,
        ),
        Text(value,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            style: context.font14().copyWith(
                  color: context.cvColors().textFirst,
                  fontWeight: FontWeight.w700,
                  height: 1.43,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )),
        const SizedBox(
          height: 5,
        ),
        Text(type,
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
            textAlign: TextAlign.center,
            style: context.font12().copyWith(
                  color: context.cvColors().textSecond,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            ))
      ],
    );
  }
}
