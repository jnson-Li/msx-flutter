import 'package:msx/msx_common/msx_common_export.dart';

typedef OffsetCalculator = Offset Function(double width, double height);

class MSXHomeIconLable extends StatefulWidget {
  final double? width;
  final double? height;
  final String? lable;
  final int? unreadNum;
  final Color? bgColor;
  final Color? textColor;
  final double? textFontSize;
  final double? textPaddingTop;
  final bool? hasBorder;

  final OffsetCalculator? offsetFunc;

  MSXHomeIconLable({
    this.lable,
    this.unreadNum,
    this.width,
    this.height = 12,
    this.bgColor,
    this.textColor,
    this.textFontSize = 8,
    this.textPaddingTop = 0,
    this.hasBorder = false,
    this.offsetFunc,
  });

  @override
  State<MSXHomeIconLable> createState() => MSXHomeIconLableState();
}

class MSXHomeIconLableState extends State<MSXHomeIconLable> {
  final GlobalKey _containerKey = GlobalKey();
  double containerWidth = 0.0;
  double containerHeight = 0.0;

  @override
  void initState() {
    super.initState();
  }

  void _calculateContainerSize() {
    // 获取 Container 的 RenderBox
    final RenderBox? renderBox =
    _containerKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      setState(() {
        containerWidth = renderBox.size.width;
        containerHeight = renderBox.size.height;
      });
    }
  }

  @override
  void didUpdateWidget(covariant MSXHomeIconLable oldWidget) {
    super.didUpdateWidget(oldWidget);
    _calculateContainerSize();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }



  @override
  Widget build(BuildContext context) {
    double? width = widget.width;
    if (widget.unreadNum != null && widget.unreadNum! <= 0) {
      return const SizedBox();
    }
    String mText = widget.unreadNum?.toString() ?? widget.lable ?? '';
    double padding = 0;
    if (widget.unreadNum != null && widget.unreadNum! > 0 ) {
      if (widget.unreadNum! > 99) {
        mText = '99+';
        padding = 4;
      } else if (widget.unreadNum! >= 10 && widget.unreadNum! < 99) {
        padding = 4;
      } else {
        width = widget.height;
      }
    }


    // 使用默认偏移，直到尺寸计算完成
    Offset? currentOffset = Offset.zero;

    // 仅当尺寸大于0时计算偏移
    if (containerWidth > 0 && containerHeight > 0) {
      currentOffset = widget.offsetFunc?.call(containerWidth, containerHeight);
    }

    return Offstage(
      offstage: (containerWidth == 0 || containerHeight == 0), // 防止渲染过快，父容易还未渲染，当前容器先渲染加载
      child: Transform.translate(
        offset: currentOffset ?? Offset.zero,
        child: Container(
          key: _containerKey,
          width: width,
          height: widget.height,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: padding),
          decoration: BoxDecoration(
            color: widget.bgColor ?? const Color(0XFFFB5151),
            border: widget.hasBorder!? Border.all(
              color: context
                  .cvColors()
                  .whiteBlack,
              width: 1,
            ):null,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Container(
            padding: EdgeInsets.only(top: widget.textPaddingTop!),
            child: Text(
              mText,
              textAlign: TextAlign.center,
              style: context.font8().copyWith(
                color: widget.textColor ?? context
                    .cvColors()
                    .white,
                fontSize: widget.textFontSize?? 8,
                height: 1,
                fontWeight: FontWeight.w500
              ),
            ),
          ),
        ),
      ),
    );
  }
}
