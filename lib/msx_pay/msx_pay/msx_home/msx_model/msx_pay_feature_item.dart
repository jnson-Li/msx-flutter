import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

enum MSXPayFeatureId {
  scan,
  pay,
  receive,
  transfer,
  topup,
  redPacket,
  savo,
  remittance,
  order,
  more,
  c2c,
  quickBuyCoin,
  financial,
}

class MSXPayFeatureItem {
  final String iconPath;
  final String label;
  final MSXPayFeatureId id;
  final String? Function(BuildContext context)? i18nNameBuilder;

  MSXPayFeatureItem({
    required this.iconPath,
    required this.label,
    required this.id,
    this.i18nNameBuilder,
  });
}
