//理财币种页面
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_finanical_coin_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_wallet_select_fiat_currency.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_expansion_tile.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_show_bottom_sheet.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletFinancialCoinPage extends StatefulWidget {
  const MSXWalletFinancialCoinPage({
    super.key,
    required this.list,
    required this.coinConfig,
    required this.isShowAsset,
    required this.convertDataUnit,
  });

  // 数据
  final List<MSXFinanceCoinItem> list;

  // 是否显示资产
  final bool isShowAsset;

  // 币种配置
  final List<MSXCurrencyConfig?>? coinConfig;

  // 转换数据单位
  final String convertDataUnit;

  @override
  State<StatefulWidget> createState() {
    return MSXWalletFinancialCoinPageState();
  }
}

class MSXWalletFinancialCoinPageState
    extends State<MSXWalletFinancialCoinPage> {
  MSXWalletFinanicalCoinController _mController =
      Get.put(MSXWalletFinanicalCoinController());

  @override
  void initState() {
    _mController.setParams(widget.list, widget.isShowAsset, widget.coinConfig,
        widget.convertDataUnit);
    _mController.getCurrencyConvert();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => _getCoinListBody());
  }

  Widget _getCoinListBody() {
    if (_mController.list.isEmptyOrNull) {
      return  SliverToBoxAdapter(
        child: MSXEmptyDataWidget(
          top: 100,
          icon:  context.asset(MsximageAsset.assetSvgMsxIconsNoResult),
        ),
      );
    } else {
      return SliverList(
        delegate: SliverChildBuilderDelegate(
          _itemBuilder,
          childCount: _mController.list.length,
        ),
      );
    }
  }

  void showCurrencyChose() {
    showJCModalBottomSheet(context, context.l10n().change_coin_perform_setting,
        const MSXWalletSelectFiatCurrency(), 620);
  }

  Widget _itemBuilder(BuildContext context, int index) {
    final item = _mController.list[index];
    final logoUrl = _mController.coinConfig
        ?.firstWhereOrNull((element) => element?.currency == item.currency)
        ?.logo;
    final titleStyle = context.cvColors().textFirst.s16W500;
    final currencyPrecision =
        item.products?.first.currencyPrecision?.toInt() ?? 8;
    return MSXExpansionTile(
      title: Row(
        children: [
          SizedBox(
              width: MSXUIConstants.px_28,
              height: MSXUIConstants.px_28,
              child: MSXJCNetWorkImage(logoUrl ?? "",
                  // placeholderWidget: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceIconCoin))
              )
          ),
          Padding(
            padding: const EdgeInsets.only(left: MSXUIConstants.px_12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.currency?.toUpperCase() ?? "", style: titleStyle),
                const SizedBox(
                  height: MSXUIConstants.px_2,
                ),
                Text(
                  context.l10n().sum_num_positions.format([
                    _mController.list[index].products?.length.toString() ?? "0"
                  ]),
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
          const Expanded(child: SizedBox()),
          Transform(
            transform: Matrix4.translationValues(17, 0, 0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _mController.judgeEyes(item.amount?.toDecimalString(
                          scale: currencyPrecision, mode: MSXRoundingMode.floor) ??
                      ""),
                  style: titleStyle,
                ),
                Text(
                  _mController.judgeEyes(item.coverAmount?.toString() ?? ""),
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
          SizedBox(
            width: MSXUIConstants.px_8,
          )
        ],
      ),
      children:
          item.products?.map((subItem) => _buildSub(subItem)).toList() ?? [],
    );
  }

  Widget _buildSub(MSXFinanceCoinChildProduct subItem) {
    String amountText = _mController.judgeEyes(subItem.amount?.toDecimalString(
            scale: subItem.currencyPrecision?.toInt() ?? 8,
            mode: MSXRoundingMode.floor) ??
        "");
    if (subItem.category == MSXJCFinanceCategoryType.HASH_RATE) {
      amountText = "$amountText ${context.l10n().piece}";
    }
    String durationTitle = "";
    if (subItem.productType == MSXJCFinanceProductType.DEMAND_SAVING) {
      // 先判断是不是活期
      durationTitle = context.l10n().finance_huo_qi;
    } else {
      if ((subItem.duration ?? 0) <= 0) {
        // 无期限
        durationTitle = context.l10n().rate_persistent;
      } else {
        // 固定期限
        durationTitle =
            context.l10n().home_day.format([subItem.duration.toString()]);
      }
    }
    final tagList = subItem.systemTag?.split(',') ?? [];
    // 参考年化
    String apyRangeText =
        _mController.judgeEyes(subItem.referenceAnnualIncome ?? '');
    if (subItem.productType == MSXJCFinanceProductType.SHARK_FIN) {
      final min = subItem.baseApy?.decimal.scaleString(digits: 2);
      final max = subItem.maxApy?.decimal.scaleString(digits: 2);
      apyRangeText = "$min%~$max%";
    }
    final increaseRate = subItem.increaseRate?.decimal ?? 0.decimal;
    if (increaseRate > 0.decimal) {
      if (apyRangeText.contains('~')) {
        apyRangeText =
            "($apyRangeText)+${increaseRate.scaleString(digits: 2)}%";
      } else {
        apyRangeText = "$apyRangeText+${increaseRate.scaleString(digits: 2)}%";
      }
    }
    if (subItem.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      // 参考年会化
      double annualization = MSXJCPledgeMineMath.getAnnualization(
        productsItem: subItem.convertToJCFinancialProductsItem(),
        currencyConvertMap: _mController.currencyConvertMap,
      );
      apyRangeText = annualization.decimal.scaleString(digits: 2);
      apyRangeText = "$apyRangeText%";
    }

    // 展示名称
    String showName = MSXJCFinanceProductType.getShowName(
      context,
      category: subItem.category,
      productType: subItem.productType,
    );
    if (subItem.productType == MSXJCFinanceProductType.SHARK_FIN) {
      final isUp = subItem.optionSide == "CALL";
      final sideText = isUp
          ? context.l10n().finance_sharkNameCall
          : context.l10n().finance_sharkNamePut;
      showName =
          "${context.l10n().finance_sharkfin}-$sideText ${subItem.target?.toUpperCase()}";
    }

    // 可以设置撑满宽度的盒子 称之为百分百布局
    return InkWell(
      onTap: () {
        context.push(MSXFinanceRouters.positionDetail(subItem.positionId ?? ""));
      },
      child: FractionallySizedBox(
        // 宽度因子 1为百分百撑满
        widthFactor: 1,
        child: Container(
          padding: const EdgeInsets.only(
              top: MSXUIConstants.px_8,
              left: MSXUIConstants.px_56,
              right: MSXUIConstants.commonPageMarginPro,
              bottom: MSXUIConstants.commonPageMarginPro),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    showName,
                    style: context.cvColors().textFirst.s12W500,
                  ),
                  if (tagList.contains("VIP_EXCLUSIVE"))
                    Padding(
                      padding: const EdgeInsets.only(left: MSXUIConstants.px_4),
                      child: Text(context.l10n().finance_vip_enjoy,
                          style: context.cvColors().textThird.s10W400),
                    ),
                  if (tagList.contains("EXCLUSIVE"))
                    Padding(
                      padding: const EdgeInsets.only(left: MSXUIConstants.px_4),
                      child: Text(context.l10n().finance_enjoy,
                          style: context.cvColors().textThird.s10W400),
                    ),
                  if (tagList.contains("NOVICE_EXCLUSIVE"))
                    Padding(
                      padding: const EdgeInsets.only(left: MSXUIConstants.px_4),
                      child: Text(context.l10n().tag_newbie,
                          style: context.cvColors().textThird.s10W400),
                    ),
                  durationTitle.isNotEmpty
                      ? Padding(
                    padding:
                    const EdgeInsets.only(left: MSXUIConstants.px_4),
                    child: Text(
                      durationTitle,
                      style: context.cvColors().textThird.s10W400,
                    ),
                  )
                      : const SizedBox(),
                  const Expanded(child: SizedBox()),
                  Padding(
                    padding: const EdgeInsets.only(left: MSXUIConstants.px_4),
                    child: Text(
                      amountText,
                      style: context.cvColors().textFirst.s12W500,
                    ),
                  ),
                ],
              ),
              const SizedBox(
                height: MSXUIConstants.px_8,
              ),
              subItem.category == MSXJCFinanceCategoryType.HASH_RATE
                  ? const SizedBox()
                  : Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              context.l10n().reference_annualization,
                              style: context.cvColors().textThird.s12W400,
                            ),
                            const Expanded(child: SizedBox()),
                            Text(
                              apyRangeText,
                              style: context.cvColors().textFirst.s12W500,
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: MSXUIConstants.px_8,
                        ),
                      ],
                    ),
              if (subItem.productType != MSXJCFinanceProductType.SHARK_FIN)
                Row(
                  children: [
                    Text(
                      context.l10n().flutter_finance_cumulative_income,
                      style: context.cvColors().textThird.s12W400,
                    ),
                    const Expanded(child: SizedBox()),
                    Text(
                      _mController.judgeEyes(
                          _mController.cumulativeIncome(subItem: subItem)),
                      style: context.cvColors().textError.s12W500,
                    ),
                  ],
                ),
              if (subItem.productType == MSXJCFinanceProductType.SHARK_FIN)
                Row(
                  children: [
                    Text(
                      context.l10n().finance_priceRange,
                      style: context.h4(),
                    ),
                    const Expanded(child: SizedBox()),
                    Text(
                      _mController.judgeEyes(
                          '\$${subItem.minPrice?.toDecimalString()}~\$${subItem.maxPrice?.toDecimalString()}'),
                      style: context
                          .h4()
                          .copyWith(color: context.cvColors().textFirst),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
