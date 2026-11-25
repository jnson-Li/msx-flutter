
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_common.dart';

class MSXJCFuturesStateButton extends StatelessWidget {

  const MSXJCFuturesStateButton({
    super.key,
    required this.orderState,
    this.isTitle = false,
  });

  final MSXJCOrderState orderState;
  //
  final bool isTitle;

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: Container(
        alignment: Alignment.center,
        // decoration: BoxDecoration(
        //   color: orderState.bgColor(context),
        //   borderRadius: isTitle ? BorderRadius.circular(13) : BorderRadius.circular(10),
        // ),
        child: Text(
          orderState.title(context),
          textAlign: TextAlign.center,
          style: isTitle ? context.font14().copyWith(
            color: orderState.titleColor(context),
            height: 1,
          ) : context.font14().copyWith(
            color: orderState.titleColor(context),
            height: 1,
          ),
          strutStyle: const StrutStyle(
            forceStrutHeight: true,
          ),
        ),
      ),
    );
  }

}
