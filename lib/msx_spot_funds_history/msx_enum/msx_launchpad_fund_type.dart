import 'package:dartx/dartx.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

enum MSXLaunchpadFundType {
  /// 认购支付
  discountSub('DISCOUNT_SUB'),

  /// 认购获得
  discountAdd('DISCOUNT_ADD'),

  /// 空投获得
  airDropAdd('AIR_DROP_ADD'),

  /// 超募支付
  exceed('EXCEED_SUB'),

  /// 超募获得
  exceedAdd('EXCEED_ADD'),

  /// 超募退回
  exceedRefund('EXCEED_REFUND');

  final String value;

  const MSXLaunchpadFundType(this.value);

  static MSXLaunchpadFundType? fromString(dynamic value) =>
      MSXLaunchpadFundType.values
          .firstOrNullWhere((element) => element.value == value);

  String name(BuildContext context) {
    switch (this) {
      case MSXLaunchpadFundType.discountSub:
        // 认购支付
        return context.l10n().ieo_sub;
      case MSXLaunchpadFundType.discountAdd:
        // 认购获得
        return context.l10n().discount_add;
      case MSXLaunchpadFundType.airDropAdd:
        // 空投获得
        return context.l10n().air_drop_add;
      case MSXLaunchpadFundType.exceed:
        return context.l10n().exceed_sub;
      case MSXLaunchpadFundType.exceedAdd:
        return context.l10n().exceed_add;
      case MSXLaunchpadFundType.exceedRefund:
        return context.l10n().exceed_refund;
    }
  }
}
