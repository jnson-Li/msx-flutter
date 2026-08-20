import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_financial_product_model.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_financial_product_data_service.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_spot_trade/msx_data/msx_spot_trade_prefs.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_svg/flutter_svg.dart';

class MSXTradeFinancialTips extends StatefulWidget {
  const MSXTradeFinancialTips({
    super.key,
    required this.currentSymbolConfig,
  });

  final MSXSpotMarketConfig? currentSymbolConfig;

  @override
  State<MSXTradeFinancialTips> createState() => MSX_TradeFinancialTipsState();
}

class MSX_TradeFinancialTipsState extends State<MSXTradeFinancialTips> {
  bool _initialized = false;
  bool _shouldShow = false;

  @override
  void initState() {
    super.initState();
    _initVisibility();
  }

  Future<void> _initVisibility() async {
    final hideUntil =
        await MSXSpotTradePrefs.getTradeFinancialTipsHideUntil() ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final visible = hideUntil <= now;
    if (mounted) {
      setState(() {
        _shouldShow = visible;
        _initialized = true;
      });
    }
  }

  Future<void> _handleClose() async {
    // 24小时后再次显示
    final expire =
        DateTime.now().add(const Duration(hours: 24)).millisecondsSinceEpoch;
    await MSXSpotTradePrefs.setTradeFinancialTipsHideUntil(expire);
    if (mounted) {
      setState(() {
        _shouldShow = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized || !_shouldShow) {
      return const SizedBox.shrink();
    }

    if (!Get.isRegistered<MSXFinancialProductDataService>()) {
      return const SizedBox.shrink();
    }

    return GetX<MSXFinancialProductDataService>(builder: (service) {
      final product = _findMatchedProduct(service.productList);
      if (product == null) {
        return const SizedBox.shrink();
      }

      final currency = (product.currencyName ?? '').toUpperCase();
      final apr = _formatApr(product.maxApy ?? product.minApy);

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Stack(
          children: [
            GestureDetector(
              onTap: () {
                final productId = product.productId;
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
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: context.cvColors().borderGutter,
                    width: 1,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxSpotPiggyBankCoin),
                      width: 20,
                      height: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RichText(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  '$currency - ${context.l10n().finance_ding_qi} ${context.l10n().trade_finance_max_apr} ',
                              style: context.cvColors().textFirst.s12W500,
                            ),
                            TextSpan(
                              text: '$apr%',
                              style: context.cvColors().positive.s12W500,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: GestureDetector(
                onTap: _handleClose,
                child: Container(
                  width: 24,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(6),
                      bottomLeft: Radius.circular(6),
                    ),
                  ),
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxSpotTradeFinanceCloseBtn),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().textSecond,
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  MSXFinancialProductModel? _findMatchedProduct(
      List<MSXFinancialProductModel> productList) {
    final baseCurrency = widget.currentSymbolConfig?.baseCurrency;
    if (baseCurrency == null || baseCurrency.isEmpty) {
      return null;
    }

    return productList.firstWhereOrNull((product) {
      final currency = product.currencyName;
      return currency != null &&
          currency.toLowerCase() == baseCurrency.toLowerCase();
    });
  }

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
    final trimmed = fixed
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
    return trimmed.isEmpty ? '0' : trimmed;
  }
}
