import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';


class MSXFinanceCoinItemWidgetNew extends StatefulWidget {
  const MSXFinanceCoinItemWidgetNew({
    super.key,
    this.height,
    required this.title,
    required this.value,
    required this.index,
    this.iconPath,
    required this.isSelected,
    required this.showArrow,
    required this.onTap,
});

  final String title;
  final String value;

  final double? height;
  final int index;
  final String? iconPath;
  final bool isSelected;
  final bool showArrow;
  final Function(int)? onTap;
  @override
  State<MSXFinanceCoinItemWidgetNew> createState() => MSX_FinanceCoinItemWidgetNewState();
}

class MSX_FinanceCoinItemWidgetNewState extends State<MSXFinanceCoinItemWidgetNew> {

  bool hasOnTap = false;//点击事件，进行ui变化

  @override
  Widget build(BuildContext context) {
    final titleStyle = context.h3().copyWith(
        color: context.cvColors().textFirst,
        fontWeight: FontWeight.w500);
    final arrowIcon =
    widget.isSelected ? "finance_arrow_up.svg" : "finance_arrow_down.svg";
    return InkWell(
      onTap: () {
        if (widget.onTap != null) {
          hasOnTap = !hasOnTap;
          widget.onTap!(widget.index);
          setState(() {

          });
        }
      },
      child: Container(
        height: widget.height ?? 56,
        margin: const EdgeInsets.only(top: 10, left: 16, right: 16),
        padding: const EdgeInsets.only(left: 16),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(3),
          border:hasOnTap==false?
          Border.all(color: context.cvColors().blackWhiteA8, width: 0.5)
          :Border(
            left: BorderSide(
                color: context.cvColors().blackWhiteA8, width: 0.5
            ) ,
            right: BorderSide(
                color: context.cvColors().blackWhiteA8, width: 0.5
            ) ,
            top: BorderSide(
                color: context.cvColors().blackWhiteA8, width: 0.5
            ) ,
          ),
        ),
        child: Center(
          child: Row(
            children: [
              // SizedBox(width: 22, height: 22, child: SvgPicture.asset(iconPath)),
              SizedBox(
                width: 22,
                height: 22,
                child: MSXJCNetWorkImage(
                  widget.iconPath ?? "",
                  isCircle: true,
                  fit: BoxFit.fill,
                  // placeholderWidget:
                  // SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(widget.title, style: titleStyle),
              ),
              const Spacer(),
              Text(widget.value, style: titleStyle),
              SizedBox(width: widget.showArrow ? 0 : 16),
              Visibility(
                visible: widget.showArrow,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, right: 16),
                  child: SvgPicture.asset(context.asset("assets/finance/$arrowIcon")),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  }
