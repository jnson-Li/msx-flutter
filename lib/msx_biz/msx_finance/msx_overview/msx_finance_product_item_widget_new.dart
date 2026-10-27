import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';


class MSXFinanceProductItemWidgetNew extends StatefulWidget {
  const MSXFinanceProductItemWidgetNew({
    super.key,
    this.height,
    // this.tagPath,
    this.tagIcon,
    required this.title,
    required this.value,
    required this.subTitle,
    required this.onTap,
    required this.isLastItem,
  });

  final double? height;
  // final String? tagPath;
  final Widget? tagIcon;

  final String title;
  final String value;
  final String subTitle;
  final GestureTapCallback? onTap;
  final bool isLastItem;

  @override
  State<MSXFinanceProductItemWidgetNew> createState() => MSX_FinanceProductItemWidgetNewState();
}

class MSX_FinanceProductItemWidgetNewState extends State<MSXFinanceProductItemWidgetNew> {
  final GlobalKey _measureKey = GlobalKey();
  bool _isOverflowing = false;
  bool _initialized = false;

  void _checkOverflow() {
    final renderBox = _measureKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final size = renderBox.size;
      final constraints = (renderBox.parent as RenderBox).constraints;

      final newState = size.width > (constraints.maxWidth / 2) - 45;

      if (newState != _isOverflowing) {
        setState(() {
          _isOverflowing = newState;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    // 在布局完成后检测尺寸
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_initialized) {
        _initialized = true;
        _checkOverflow();
      }
    });


    return InkWell(
      onTap: widget.onTap,
      child: LayoutBuilder(
          builder: (context, constraints){
            return _isOverflowing == true ? columnItem(context): rowItem(context);
          }
      ),
    );
  }


  Widget rowItem(BuildContext context) {
    return Container(
      height: widget.height ?? 66,
      padding: const EdgeInsets.only(left: 16, ),
      margin: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
              color: context.cvColors().blackWhiteA8, width: 0.5
          ),
          right: BorderSide(
            color: context.cvColors().blackWhiteA8, width: 0.5
          ),
          bottom: widget.isLastItem?BorderSide(
            color: context.cvColors().blackWhiteA8, width: 0.5
          ): BorderSide.none,
        ),
        borderRadius: widget.isLastItem? const BorderRadius.only(
          bottomLeft: Radius.circular(8.0),
          bottomRight: Radius.circular(8.0),
        ) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
              child:Row(
                children: [
                  Text(
                      key: _measureKey,
                      widget.title,
                      style: context.h4().copyWith(
                          fontSize: 14, color: context.cvColors().textFirst),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(width: 4),
                  Text(
                      widget.subTitle,
                      style: context.h4().copyWith(
                          fontSize: 14, color: context.cvColors().main)),

                  const Expanded(child: SizedBox()),
                  Container(
                    height: 20,
                    child:  widget.tagIcon,
                  ),
                  const SizedBox(width: 4,),
                  Text(
                      widget.value, style: context.h4().copyWith(
                      color: context.cvColors().textFirst,
                      fontSize: 14
                  )),
                  Padding(
                    padding: const EdgeInsets.only(left: 8, right: 16),
                    child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceArrowRight)),
                  )
                ],
              )
          ),
          Visibility(
              visible: !widget.isLastItem,
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                child: Divider(color: context.cvColors().divideSecondLine, height: 0.5),
              )),
          ],
      )

    );
  }



  Widget columnItem(BuildContext context) {
    return Container(
      height: widget.height ?? 76,
      padding: const EdgeInsets.only(left: 16, ),
      margin: const EdgeInsets.only(left: 16, right: 16),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
              color: context.cvColors().blackWhiteA8, width: 0.5
          ),
          right: BorderSide(
            color: context.cvColors().blackWhiteA8, width: 0.5
          ),
          bottom: BorderSide(
            color: context.cvColors().blackWhiteA8, width: 0.5
          ),
        ),
        borderRadius: widget.isLastItem? const BorderRadius.only(
          bottomLeft: Radius.circular(8.0),  // 左下圆角
          bottomRight: Radius.circular(8.0), // 右下圆角
        ) : null,
      ),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(text: TextSpan(
                  children:[
                    TextSpan(
                        text: widget.title,
                        style: context.h4().copyWith(
                            fontSize: 14, color: context.cvColors().textFirst)
                    ),
                    const WidgetSpan(child: SizedBox(width: 4)),
                    TextSpan(
                        text: widget.subTitle,
                        style: context.h4().copyWith(
                            fontSize: 14, color: context.cvColors().main)
                    )
                  ]
              )),

              const SizedBox(height: 12,),

              RichText(text: TextSpan(
                  children: [
                    WidgetSpan(child: Container(
                      height: 20,
                      child:  widget.tagIcon,
                    ),),
                    const WidgetSpan(child: SizedBox(width: 4)),
                    TextSpan(
                        text: widget.value,
                        style: context.h4().copyWith(
                            color: context.cvColors().textFirst,
                            fontSize: 14
                        )
                    )
                  ]
              ))
            ],
          ),

          const Expanded(child: SizedBox()),

          Padding(
            padding: const EdgeInsets.only(left: 8, right: 16),
            child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceArrowRight)),
          )
        ],
      ),
    );
  }
}

