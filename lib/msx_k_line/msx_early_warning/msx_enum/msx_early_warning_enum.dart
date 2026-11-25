import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXEarlyWarningType {
  /// 价格达到
  priceIs(0),

  /// 价格上涨至
  priceGreaterThan(1),

  /// 价格下跌至
  priceLessThan(2),

  /// 24小时涨幅超过
  rateGreaterThan(3),

  /// 24小时跌幅超过
  rateLessThan(4);

  final int value;

  const MSXEarlyWarningType(this.value);

  static MSXEarlyWarningType? fromValue(dynamic value) => MSXEarlyWarningType.values
      .firstOrNullWhere(
        (element) => element.value == value,
      );

  String title(BuildContext context) {
    switch (this) {
      case MSXEarlyWarningType.priceIs:
        return context.l10n().early_warning_price_is;
      case MSXEarlyWarningType.priceGreaterThan:
        return context.l10n().early_warning_price_greater_than;
      case MSXEarlyWarningType.priceLessThan:
        return context.l10n().early_warning_price_less_than;
      case MSXEarlyWarningType.rateGreaterThan:
        return context.l10n().early_warning_rate_greater_than;
      case MSXEarlyWarningType.rateLessThan:
        return context.l10n().early_warning_rate_less_than;
    }
  }

  String assets() {
    switch (this) {
      case MSXEarlyWarningType.priceIs:
        return MsximageAsset.assetSvgMsxKEarlyWarningArrowRight;
      case MSXEarlyWarningType.priceGreaterThan:
      case MSXEarlyWarningType.rateGreaterThan:
        return MsximageAsset.assetSvgMsxKEarlyWarningArrowUp;
      case MSXEarlyWarningType.priceLessThan:
      case MSXEarlyWarningType.rateLessThan:
        return MsximageAsset.assetSvgMsxKEarlyWarningArrowDown;
    }
  }

  bool get isPriceType => _isPriceType();

  bool _isPriceType() {
    switch (this) {
      case MSXEarlyWarningType.priceIs:
      case MSXEarlyWarningType.priceGreaterThan:
      case MSXEarlyWarningType.priceLessThan:
        return true;
      case MSXEarlyWarningType.rateGreaterThan:
      case MSXEarlyWarningType.rateLessThan:
        return false;
    }
  }
}
