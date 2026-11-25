import 'package:dartx/dartx.dart';

/// 调用检查更新方法的页面，首页不必须弹出更新弹框
enum MSXCheckVersionType {
  /// 0:首页
  home(0),

  /// 1:其他页面
  other(1);

  final int value;

  const MSXCheckVersionType(this.value);

  static MSXCheckVersionType? fromInt(dynamic value) => MSXCheckVersionType.values
      .firstOrNullWhere(
        (element) => element.value == value,
      );
}