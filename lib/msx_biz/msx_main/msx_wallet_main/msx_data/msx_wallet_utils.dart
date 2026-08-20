import 'package:msx/msx_common/msx_app_info_manager.dart';

String getUSDTZeroAssetText() {
  final decimalSeparator = MSXAppInfoManager().appInfo?.decimalSeparator ?? '.';
  return "0${decimalSeparator}00";
}

String getHideAssetText() {
  return "******";
}

String getBtcZeroAssetText() {
  final decimalSeparator = MSXAppInfoManager().appInfo?.decimalSeparator ?? '.';
  return "0${decimalSeparator}00000000";
}

String getZeroAssetText() {
  final decimalSeparator = MSXAppInfoManager().appInfo?.decimalSeparator ?? '.';
  return "0${decimalSeparator}00000000";
}