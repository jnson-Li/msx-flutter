import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_financial_product_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_financial_product_data_service.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';

import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_spot_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_wallet_utils.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_spot_coin_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletSpotItemWidget extends StatefulWidget {
  const MSXWalletSpotItemWidget({
    super.key,
    required this.logo,
    required this.coinName,
    required this.fullName,
    required this.displayName,
    required this.amount,
    required this.convertAmount,
    required this.isShowAsset,
    required this.convertDataUnit,
    required this.isListing,
    required this.isLast,
  });

  /// 币种名称
  final String coinName;

  /// 币种logo
  final String logo;

  final String displayName;

  /// 币种全称
  final String fullName;

  /// 币种折合金额
  final String convertAmount;

  /// 币种金额
  final String amount;

  final bool isShowAsset;

  final String convertDataUnit;

  final bool isLast;

  ///是否下架
  final int isListing;

  factory MSXWalletSpotItemWidget.createCoinItem(
      MSXWalletSpotCoinModel model,
      String convertUnit,
      bool showAsset,
      bool isLast,
      {Key? key}) {
    return MSXWalletSpotItemWidget(
      key: key,
      logo: model.coinLogo ?? "",
      coinName: model.coinName ?? "",
      fullName: model.coinFullName ?? "",
      displayName: model.displayName ?? "",
      amount: (model.coinTotalAmount ?? "0").toDecimalString(
              minDigits: 8,
              scale: model.coinPrecision ?? 8,
              mode: MSXRoundingMode.floor) ??
          getZeroAssetText(),
      convertAmount: (model.coinConvertAmount ?? "0"),
      isShowAsset: showAsset,
      convertDataUnit: convertUnit,
      isListing: model.isListing ?? 1,
      isLast: isLast,
    );
  }

  @override
  State<MSXWalletSpotItemWidget> createState() =>
      MSXWalletSpotItemWidgetState();
}

class MSXWalletSpotItemWidgetState extends State<MSXWalletSpotItemWidget> {
  MSXWalletSpotController mController = Get.find<MSXWalletSpotController>();

  @override
  Widget build(BuildContext context) {
    final primaryTextStyle = context.cvColors().textFirst.s16W500.copyWith();
    final secondaryStyle = context.cvColors().textThird.s12W400;

    // 币种金额
    List<Widget> amountWidgets = [
      Obx(() => AutoSizeText(
          maxLines: 1,
          minFontSize: 8,
          mController.balanceModel.value.isShowAsset.value == true
              ? widget.amount
              : getHideAssetText(),
          style: primaryTextStyle))
    ];
    if (widget.convertAmount.isNotNullOrBlank &&
        widget.convertAmount != "0" &&
        widget.convertAmount != "0.00") {
      amountWidgets.addAll([
        const SizedBox(height: 1),
        Obx(() => Text(
            mController.balanceModel.value.isShowAsset.value == true
                ? "${widget.convertDataUnit}${widget.convertAmount}"
                : "${widget.convertDataUnit}${getHideAssetText()}",
            style:secondaryStyle.copyWith(
              height: 1.3
            )))
      ]);
    }
    return [
      [
        Padding(
          padding: const EdgeInsets.only(top: 1.0),
          child: SizedBox(
            width: MSXUIConstants.px_28,
            height: MSXUIConstants.px_28,
            child: MSXJCNetWorkImage(
              widget.logo,
              isCircle: true,
              fit: BoxFit.fill,
              placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
            ),
          ),
        ),
        const SizedBox(width: MSXUIConstants.px_12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.displayName,
                style: primaryTextStyle, textAlign: TextAlign.start),
            Visibility(
              visible: widget.fullName.isNotNullOrEmpty,
              child: Padding(
                padding: const EdgeInsets.only(top: 2.0),
                child: Text(widget.fullName, style: secondaryStyle),
              ),
            ),
            _buildEarnLabel(context, widget.coinName),
          ],
        ),
      ]
          .intoRow(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center)
          .intoExpanded(),
      amountWidgets
          .intoColumn(crossAxisAlignment: CrossAxisAlignment.end)
          .paddingOnly(top: MSXUIConstants.px_1)
          .intoExpanded()
    ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoPadding(
          padding: EdgeInsets.symmetric(
              horizontal: MSXUIConstants.commonPageMarginPro,
              vertical: MSXUIConstants.px_12),
        );
  }

  /// 构建 Earn 标签
  Widget _buildEarnLabel(BuildContext context, String coinName) {
    if (coinName.isEmpty) {
      return const SizedBox.shrink();
    }

    if (!Get.isRegistered<MSXFinancialProductDataService>()) {
      return const SizedBox.shrink();
    }

    final service = Get.find<MSXFinancialProductDataService>();
    
    // 如果数据还没有加载，先触发加载
    if (!service.hasLoadedData.value && !service.isLoading.value) {
      service.getProductList();
    }

    // 使用 Obx 监听 productList 的变化
    return Obx(() {
      // 如果数据列表为空，不显示
      if (service.productList.isEmpty) {
        return const SizedBox.shrink();
      }
      
      final product = _findMatchedProduct(service.productList, coinName);
      if (product == null) {
        return const SizedBox.shrink();
      }

      final apr = _formatApr(product.maxApy ?? product.minApy);
      if (apr.isEmpty || apr == '--') {
        return const SizedBox.shrink();
      }

      final currency = (product.currencyName ?? '').toUpperCase();
      final productId = product.productId;

      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: GestureDetector(
          onTap: () {
            if (productId?.isNotEmpty != true) {
              return;
            }

            try {
              final path = MSXFinanceRouters.savingsPurchase(
                productId: productId!,
                currency: currency,
              );
              context.push(path);
            } catch (e) {
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: context.cvColors().positive.withOpacity(0.1),
              borderRadius: BorderRadius.circular(4),
            ),
                child: Text(
                  '${context.l10n().trade_finance_max_apr} $apr%',
                  style: context.cvColors().positive.s10W500,
                ),
          ),
        ),
      );
    });
  }

  /// 查找匹配的理财产品
  MSXFinancialProductModel? _findMatchedProduct(
      List<MSXFinancialProductModel> productList, String coinName) {
    if (coinName.isEmpty) {
      return null;
    }

    final normalizedCoinName = coinName.toLowerCase().trim();
    
    return productList.firstWhereOrNull((product) {
      final currency = product.currencyName;
      if (currency == null || currency.isEmpty) {
        return false;
      }
      final normalizedCurrency = currency.toLowerCase().trim();
      return normalizedCurrency == normalizedCoinName;
    });
  }

  /// 格式化 APR
  String _formatApr(String? value) {
    if (value == null || value.isEmpty) {
      return '--';
    }

    final number = double.tryParse(value);
    if (number == null) {
      return value;
    }

    if (number == number.roundToDouble()) {
      return number.toInt().toString();
    }

    final fixed = number.toStringAsFixed(2);
    return fixed.isEmpty ? '0' : fixed;
  }
}

class MSXWalletSpotItemShimmerWidget extends StatelessWidget {
  const MSXWalletSpotItemShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      [
        Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: context.cvColors().white,
              borderRadius: const BorderRadius.all(Radius.circular(15.0)),
            )).intoShimmer(context),
        const SizedBox(width: 6),
        [
          Container(width: 80, height: 12, color: context.cvColors().white)
              .intoShimmer(context),
          const SizedBox(height: 8),
          Container(width: 120, height: 12, color: context.cvColors().white)
              .intoShimmer(context)
        ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
      ].intoRow(mainAxisAlignment: MainAxisAlignment.start),
      [
        Container(width: 80, height: 12, color: context.cvColors().white)
            .intoShimmer(context),
        const SizedBox(height: 8),
        Container(width: 120, height: 12, color: context.cvColors().white)
            .intoShimmer(context)
      ].intoColumn(crossAxisAlignment: CrossAxisAlignment.start),
    ].intoRow(mainAxisAlignment: MainAxisAlignment.spaceBetween).intoContainer(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            border: Border(
                bottom: BorderSide(
                    width: 1,
                    color: context.cvColors().inputBackground,
                    style: BorderStyle.solid))));
  }
}

class MSXWalletSpotHeaderShimmerWidget extends StatelessWidget {
  const MSXWalletSpotHeaderShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return [
      const SizedBox(height: 4),
      Container(width: 130, height: 20, color: context.cvColors().white)
          .intoShimmer(context),
      const SizedBox(height: 10),
      Container(width: 120, height: 20, color: context.cvColors().white)
          .intoShimmer(context),
      const SizedBox(height: 10),
      Container(width: 160, height: 20, color: context.cvColors().white)
          .intoShimmer(context),
      const SizedBox(height: 4),
    ]
        .intoColumn(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
        )
        .intoContainer(
          width:double.infinity ,
          padding: const EdgeInsets.all(MSXUIConstants.commonPageMarginPro),
        );
  }
}

class MSXWalletSpotBugCoinWidget extends StatelessWidget {
  const MSXWalletSpotBugCoinWidget(
      {super.key,
      required this.logo,
      required this.title,
      required this.content});

  /// 标题
  final String title;

  /// 图标
  final String logo;

  /// 内容
  final String content;

  @override
  Widget build(BuildContext context) {
    return [
      Padding(
          padding: const EdgeInsets.only(left: 10, top: 10),
          child: Image.asset(logo, width: 24, height: 24)),
      [
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            title,
            style:
                context.h10().copyWith(color: context.cvColors().textFirst),
          ),
        ),
        const SizedBox(
          height: 6,
        ),
        Text(
          content,
          overflow: TextOverflow.ellipsis,
          style: context.h3().copyWith(color: context.cvColors().textDisable),
        ).intoPadding(padding: const EdgeInsets.only(top: 6, right: 15)),
        const SizedBox(
          height: 10,
        ),
      ]
          .intoColumn(crossAxisAlignment: CrossAxisAlignment.start)
          .intoPadding(padding: const EdgeInsets.only(left: 10, top: 6)),
    ]
        .intoRow(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start)
        .intoContainer(
            decoration: BoxDecoration(
          color: context.cvColors().blackShadow,
          borderRadius: const BorderRadius.all(Radius.circular(5.0)),
        ));
  }
}
