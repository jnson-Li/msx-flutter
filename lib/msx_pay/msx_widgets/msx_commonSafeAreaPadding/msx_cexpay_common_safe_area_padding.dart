import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';

class MSXPayCommonSafeAreaPadding extends StatelessWidget {
  final Widget child;
  final double? top;
  final bool bottom;
  final bool isSupportIOSBottomPadding;
  final bool notLeftAndRightPadding;

  const MSXPayCommonSafeAreaPadding({
    super.key,
    required this.child,
    this.top,
    this.bottom = true,
    this.isSupportIOSBottomPadding = false,
    this.notLeftAndRightPadding = false,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: bottom,
      child: Padding(
        padding: EdgeInsets.only(
          left: notLeftAndRightPadding ? 0 : MSXUIConstants.commonPageMarginPro,
          right: notLeftAndRightPadding ? 0 : MSXUIConstants.commonPageMarginPro,
          top: top ?? MSXUIConstants.px_12,
          bottom: kJCScreenUtil.sheetBottomPadding +
              (Platform.isIOS ? (isSupportIOSBottomPadding ? 12 : 0) : 0),
        ),
        child: child,
      ),
    );
  }
}
