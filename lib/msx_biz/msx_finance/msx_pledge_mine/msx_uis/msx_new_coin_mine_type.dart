import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCNewCoinMineTypeView extends ConsumerStatefulWidget {
  const MSXJCNewCoinMineTypeView({
    super.key,
    required this.financeProductStatus,
    this.isLeadingStyle = false,
  });

  final MSXJCNewCoinMineType financeProductStatus;

  final bool isLeadingStyle;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCNewCoinMineTypeViewState();
  }
}

class MSX_JCNewCoinMineTypeViewState extends ConsumerState<MSXJCNewCoinMineTypeView> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
            height: 28,
            width: 66,
            decoration: BoxDecoration(
              color: widget.financeProductStatus.getColor(context).last, // 设置背景颜色
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(widget.isLeadingStyle ? 0 : 12), // 右上角圆角
                bottomLeft: Radius.circular(widget.isLeadingStyle ? 0 : 12), // 左下角圆角
                topLeft: Radius.circular(widget.isLeadingStyle ? 12 : 0),
                bottomRight: Radius.circular(widget.isLeadingStyle ? 12 : 0),
              ),
            )),
        Positioned(
            top: 6,
            right: widget.isLeadingStyle ? 8 : 2,
            left: widget.isLeadingStyle ? 2 : 8,
            child: Container(
              width: double.infinity,
              height: 18,
              alignment: Alignment.center,
              child: FittedBox(
                fit: BoxFit.contain,
                child: Text(
                    // 预热中
                    widget.financeProductStatus.title(context),
                    textAlign: TextAlign.center,
                    style: context.font14().copyWith(
                          color: widget.financeProductStatus.getColor(context).first,
                          fontWeight: FontWeight.w500,
                          height: 1,
                        ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    )),
              ),
            )),
      ],
    );
  }
}
