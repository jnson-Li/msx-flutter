//理财持有产品页面
import 'package:dartx/dartx.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_financial_hold_product_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_financial_model.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_expansion_tile.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_math/msx_pledge_mine_math.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_iterable_ext.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletFinancialHoldProductPage extends StatefulWidget {
  const MSXWalletFinancialHoldProductPage({
    super.key,
    required this.list,
    required this.coinConfig,
    required this.isShowAsset,
    required this.convertDataUnit,
  });

  // 币种配置
  final List<MSXCurrencyConfig?>? coinConfig;

  // 理财产品列表
  final List<MSXFinanceProductItem> list;

  // 转换数据单位
  final String convertDataUnit;

  // 是否显示资产
  final bool isShowAsset;

  @override
  State<StatefulWidget> createState() {
    return MSXWalletFinancialHoldProductState();
  }
}

class MSXWalletFinancialHoldProductState extends State<MSXWalletFinancialHoldProductPage> {

  MSXWalletFinancialHoldProductController _mController=Get.put(MSXWalletFinancialHoldProductController());

  @override
  void initState() {
    _mController.setParams(widget.list, widget.isShowAsset, widget.coinConfig, widget.convertDataUnit);
    _mController.getCurrencyConvert();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(()=>_getProductBody());
  }

  Widget _getProductBody(){
    if (_mController.list.isEmptyOrNull) {
      return SliverToBoxAdapter(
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

  Widget _itemBuilder( BuildContext context, int index) {
    MSXFinanceProductItem item = _mController.list[index];
    // 展示名称
    String showName = MSXJCFinanceProductType.getShowName(
      context,
      category: item.category,
      productType: item.productType,
    );
    if (item.productType == MSXJCFinanceProductType.SHARK_FIN) {
      showName = context.l10n().finance_sharkfin;
    }
    return MSXExpansionTile(
      title: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  showName,
                  maxLines: 1,
                  style: context.cvColors().textFirst.s16W500,
                ),
                const SizedBox(
                  height: MSXUIConstants.px_2,
                ),
                Text(
                  context.l10n().sum_num_positions.format([_mController.list[index].products?.length.toString() ?? "0"]),
                  style: context.cvColors().textThird.s12W400,
                ),
              ],
            ),
          ),
        ],
      ),
      children: item.products?.map((subItem) => _buildSub(category: item.category, subItem: subItem)).toList() ?? [],
    );
  }




  Widget _buildSub({
    required MSXJCFinanceCategoryType? category,
    required MSXFinanceProductChildProduct subItem,
  }) {
    String? logoUrl = '';
    if (category == MSXJCFinanceCategoryType.HASH_RATE) {
      final logo = widget.coinConfig
          ?.firstWhereOrNull((element) => element?.currency?.toUpperCase() == subItem.interestCurrency.toUpperCase());
      logoUrl = logo?.logo;
    } else if (subItem.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      final logo = widget.coinConfig
          ?.firstWhereOrNull((element) => element?.currency?.toUpperCase() == subItem.interestCurrency.toUpperCase());
      logoUrl = logo?.logo;
    } else {
      final logo = widget.coinConfig
          ?.firstWhereOrNull((element) => element?.currency?.toUpperCase() == subItem.currency.toUpperCase());
      logoUrl = logo?.logo;
    }
    String durationTitle = "";
    if (subItem.productType == MSXJCFinanceProductType.DEMAND_SAVING) {
      // 先判断是不是活期
      durationTitle = context.l10n().finance_huo_qi;
    } else {
      // 再判断是不是定期，期限<=0则表示是无期限
      if (subItem.duration <= 0) {
        // 无期限
        durationTitle = context.l10n().rate_persistent;
      } else {
        // 固定期限
        durationTitle = context.l10n().home_day.format([subItem.duration.toString()]);
      }
    }
    final tagList = subItem.systemTag?.split(',') ?? [];
    // 参考年化
    String apyRangeText = _mController.judgeEyes(subItem.referenceAnnualIncome);
    if (subItem.productType == MSXJCFinanceProductType.SHARK_FIN) {
      final min = subItem.baseApy?.decimal.scaleString(digits: 2);
      final max = subItem.maxApy?.decimal.scaleString(digits: 2);
      apyRangeText = "$min%~$max%";
    }
    final increaseRate = subItem.increaseRate?.decimal ?? 0.decimal;
    if (increaseRate > 0.decimal) {
      if (apyRangeText.contains('~')) {
        apyRangeText = "($apyRangeText)+${increaseRate.scaleString(digits: 2)}%";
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
    String showName = subItem.productName.isBlank ? subItem.currency.toUpperCase() : subItem.productName;
    if (subItem.productType == MSXJCFinanceProductType.SHARK_FIN) {
      final isUp = subItem.optionSide == "CALL";
      final sideText = isUp ? context.l10n().finance_sharkNameCall : context.l10n().finance_sharkNamePut;
      showName = "${subItem.currency.toUpperCase()}-$sideText ${subItem.target?.toUpperCase()}";
    }
    if (subItem.productType == MSXJCFinanceProductType.LAUNCH_POOL) {
      showName = "${subItem.interestCurrency.toUpperCase()}";
    }

    // 可以设置撑满宽度的盒子 称之为百分百布局
    return InkWell(
      onTap: () {
        context.push(MSXFinanceRouters.positionDetail(subItem.positionId));
      },
      child: FractionallySizedBox(
        // 宽度因子 1为百分百撑满
        widthFactor: 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: MSXUIConstants.commonPageMarginPro,vertical: MSXUIConstants.px_8),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                      width: MSXUIConstants.px_20,
                      height:MSXUIConstants.px_20,
                      child: MSXJCNetWorkImage(logoUrl ?? ""
                          // placeholderWidget: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceIconCoin)
                          // )
                      )
                  ),

                  const SizedBox(
                    width: MSXUIConstants.px_8,
                  ),
                  Text(
                    showName,
                    style:context.cvColors().textFirst.s12W500,
                  ),
                  const SizedBox(
                    width: MSXUIConstants.px_8,
                  ),
                  durationTitle.isNotEmpty
                      ? Text(durationTitle,
                      style: context.cvColors().textThird.s10W400) : const SizedBox(),
                  if (tagList.contains("VIP_EXCLUSIVE"))
                    Padding(
                      padding: const EdgeInsets.only(left:MSXUIConstants.px_4),
                      child: Text( context.l10n().finance_vip_enjoy,
                          style: context.cvColors().textThird.s10W400),),
                  if (tagList.contains("EXCLUSIVE"))
                    Padding(
                      padding: const EdgeInsets.only(left:MSXUIConstants.px_4),
                      child: Text( context.l10n().finance_enjoy,
                          style: context.cvColors().textThird.s10W400),),
                  if (tagList.contains("NOVICE_EXCLUSIVE"))
                    Padding(
                      padding: const EdgeInsets.only(left:MSXUIConstants.px_4),
                      child: Text( context.l10n().tag_newbie,
                          style: context.cvColors().textThird.s10W400),),
                  const Expanded(child: SizedBox()),
                  Text(
                    _mController.judgeEyes(category == MSXJCFinanceCategoryType.HASH_RATE
                        ? "${subItem.amount.toDecimalString(scale: subItem.currencyPrecision?.toInt() ?? 8, mode: MSXRoundingMode.floor)} ${context.l10n().piece}"
                        : subItem.amount.toDecimalString(
                                scale: subItem.currencyPrecision?.toInt() ?? 8, mode: MSXRoundingMode.floor) ??
                            ""),
                    style: context.cvColors().textFirst.s12W500,
                  ),
                ],
              ),
              SizedBox(height: MSXUIConstants.px_9,),
              // 云算力不展示汇率
              category == MSXJCFinanceCategoryType.HASH_RATE
                  ? const SizedBox()
                  : Padding(
                    padding: const EdgeInsets.only(bottom:MSXUIConstants.px_8,left: MSXUIConstants.px_28),
                    child:  Row(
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
                  ),
              if (subItem.productType != MSXJCFinanceProductType.SHARK_FIN)
                Row(
                  children: [
                    SizedBox(width: MSXUIConstants.px_28,),
                    Text(
                      context.l10n().flutter_finance_cumulative_income,
                      style: context.cvColors().textThird.s12W400,
                    ),
                    const Expanded(child: SizedBox()),
                    Text(
                      _mController.judgeEyes(_mController.cumulativeIncome(subItem: subItem)),
                      style: context.cvColors().textError.s12W500,
                    ),
                  ],
                ),
              if (subItem.productType == MSXJCFinanceProductType.SHARK_FIN)
                Row(
                  children: [
                    SizedBox(width: MSXUIConstants.px_28,),
                    Text(
                      context.l10n().finance_priceRange,
                      style: context.h4(),
                    ),
                    const Expanded(child: SizedBox()),
                    Text(
                      _mController.judgeEyes('\$${subItem.minPrice?.toDecimalString()}~\$${subItem.maxPrice?.toDecimalString()}'),
                      style: context.h4().copyWith(color: context.cvColors().textFirst),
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
