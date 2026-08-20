import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

class MSXJCFinanceBuySucBottomWidget extends ConsumerStatefulWidget {
  const MSXJCFinanceBuySucBottomWidget({
    super.key,
    this.onTapPos,
    this.onTapBuy,
  });

  // 查看持仓
  final GestureTapCallback? onTapPos;
  // 继续申购
  final GestureTapCallback? onTapBuy;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFinanceBuySucBottomWidgetState();
  }
}

class MSX_JCFinanceBuySucBottomWidgetState
    extends ConsumerState<MSXJCFinanceBuySucBottomWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    double bottomBarH = 48;
    double buttonWidth = (kJCScreenUtil.screenWidth - 32 - 10) / 2;
    return Container(
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Column(
        children: [
          Container(
            height: bottomBarH,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: widget.onTapPos,
                  child: Container(
                    width: buttonWidth,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cvColors().bgSecond,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                        // 查看持仓
                        context.l10n().show_positions,
                        textAlign: TextAlign.center,
                        style: context.h2().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: FontWeight.w400,
                          height: 1,
                        ),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        )
                    ),
                  ),
                ),
                InkWell(
                  onTap: widget.onTapBuy,
                  child: Container(
                    width: buttonWidth,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cvColors().textFirst,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                        // 继续申购
                        context.l10n().continue_purchase,
                        textAlign: TextAlign.center,
                        style: context.h2().copyWith(
                          color: context.cvColors().textInverseMain,
                          fontWeight: FontWeight.w400,
                          height: 1,
                        ),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        )
                    ),
                  ),
                )
              ],
            ),
          ),
          SizedBox(
            height: bottomBarH,
          ),
        ],
      ),
    );
  }
}
