import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_dash_line.dart';
import 'package:k_chart/drawing/drawing_entity.dart';
import 'package:k_chart/drawing/drawing_enum.dart';
import 'package:k_chart/drawing/drawing_line_controller.dart';

import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXDrawingLineToolkitWidget extends ConsumerStatefulWidget {
  const MSXDrawingLineToolkitWidget({super.key, required this.controller});

  final DrawingCurrentLineController controller;

  @override
  ConsumerState<MSXDrawingLineToolkitWidget> createState() =>
      MSXDrawingLineToolkitWidgetState();
}

class MSXDrawingLineToolkitWidgetState
    extends ConsumerState<MSXDrawingLineToolkitWidget> {
  final GlobalKey _colorKey = GlobalKey();
  final GlobalKey _weightKey = GlobalKey();
  final GlobalKey _dotKey = GlobalKey();
  final GlobalKey _areaKey = GlobalKey();

  bool isSelectColor = false;
  bool isSelectWeight = false;
  bool isSelectDot = false;
  bool isSelectArea = false;

  OverlayEntry? _holder;

  bool get isEditing =>
      isSelectColor || isSelectWeight || isSelectDot || isSelectArea;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      if (widget.controller.isUpdate) {
        removeSelect();
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final entity = widget.controller.entity;
    if (entity == null) {
      return Container();
    }
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: context.cvColors().bgStrokeTertiaryLine),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 6, right: 9),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxKDrawToolMove,
                    noDark: true),
                width: 20,
                height: 20,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textSecond,
                    BlendMode.srcATop),
              ),
            ),
            MSXToolkitActionWidget(
              key: _colorKey,
              style: MSXToolStyle.color,
              config: entity.lineConfig,
              isSelected: isSelectColor,
              onTap: () {
                if (isEditing) {
                  removeSelect();
                } else {
                  setState(() {
                    isSelectColor = true;
                  });
                  showSelectView(
                    key: _colorKey,
                    view: MSXAllColorWidget(
                      onSelect: (value) {
                        final config = entity.lineConfig;
                        entity.lineConfig = config.copyWith(lineColor: value);
                        _updateLineConfig(entity.lineConfig);
                      },
                    ),
                  );
                }
              },
            ),
            MSXToolkitActionWidget(
              key: _weightKey,
              style: MSXToolStyle.weight,
              config: entity.lineConfig,
              isSelected: isSelectWeight,
              onTap: () {
                if (isEditing) {
                  removeSelect();
                } else {
                  setState(() {
                    isSelectWeight = true;
                  });
                  showSelectView(
                    key: _weightKey,
                    view: MSXAllWeightWidget(
                      onSelect: (value) {
                        final config = entity.lineConfig;
                        entity.lineConfig = config.copyWith(lineWeight: value);
                        _updateLineConfig(entity.lineConfig);
                      },
                    ),
                  );
                }
              },
            ),
            MSXToolkitActionWidget(
              key: _dotKey,
              style: MSXToolStyle.dot,
              config: entity.lineConfig,
              isSelected: isSelectDot,
              onTap: () {
                if (isEditing) {
                  removeSelect();
                } else {
                  setState(() {
                    isSelectDot = true;
                  });
                  showSelectView(
                    key: _dotKey,
                    view: MSXAllDotWidget(
                      onSelect: (value) {
                        final config = entity.lineConfig;
                        entity.lineConfig =
                            config.copyWith(lineDotStyle: value);
                        _updateLineConfig(entity.lineConfig);
                      },
                    ),
                  );
                }
              },
            ),
            Visibility(
              visible: entity.drawArea,
              child: MSXToolkitActionWidget(
                key: _areaKey,
                style: MSXToolStyle.area,
                config: entity.lineConfig,
                isSelected: isSelectArea,
                onTap: () {
                  if (isEditing) {
                    removeSelect();
                  } else {
                    setState(() {
                      isSelectArea = true;
                    });
                    showSelectView(
                      key: _areaKey,
                      view: MSXAllAreaWidget(
                        onSelect: (value) {
                          final config = entity.lineConfig;
                          entity.lineConfig = config.copyWith(areaColor: value);
                          _updateLineConfig(entity.lineConfig);
                        },
                      ),
                    );
                  }
                },
              ),
            ),
            MSXToolkitActionWidget(
              style: MSXToolStyle.lock,
              config: entity.lineConfig,
              isEnable: entity.isComplete,
              isSelected: entity.lineConfig.isLock,
              onTap: () {
                if (entity.isComplete) {
                  final config = entity.lineConfig;
                  final current = config.isLock;
                  if (current) {
                    XCMToast.message(context.l10n().k_line_draw_unlock);
                  } else {
                    XCMToast.message(context.l10n().k_line_draw_locked);
                  }
                  entity.lineConfig = config.copyWith(isLock: !current);
                  setState(() {});
                }
              },
            ),
            MSXToolkitActionWidget(
              style: MSXToolStyle.delete,
              config: entity.lineConfig,
              isEnable: entity.isComplete,
              onTap: () {
                if (entity.isComplete) {
                  XCMToast.message(context.l10n().k_line_draw_deleted);
                  widget.controller.delete();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // 更新配置
  void _updateLineConfig(DrawingLineConfig config) {
    final paramsState = ref.read(klineDrawParamsProvider.notifier);
    paramsState.updateDrawingLineConfig(config);

    widget.controller.redraw();
    removeSelect();
  }

  void removeSelect() {
    if (isEditing) {
      _holder?.remove();
      _holder = null;
      setState(() {
        isSelectColor = false;
        isSelectWeight = false;
        isSelectDot = false;
        isSelectArea = false;
      });
    }
  }

  void showSelectView({required GlobalKey key, required MSXSelectWidget view}) {
    final targetRect = key.globalPaintBounds ?? Rect.zero;
    double top;
    if (targetRect.top > view.height + 5) {
      top = targetRect.top - view.height - 3;
    } else {
      top = targetRect.top + targetRect.height + 3;
    }
    final left = targetRect.left + targetRect.width / 2 - view.width / 2;
    OverlayEntry overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: top,
        left: left,
        child: view,
      ),
    );
    Overlay.of(context).insert(overlayEntry);
    _holder = overlayEntry;
  }
}

// region action widget
abstract class MSXActionWidget extends StatelessWidget {
  const MSXActionWidget({
    super.key,
    this.isEnable = true,
    this.isSelected = false,
    this.onTap,
  });

  final bool isEnable;

  final bool isSelected;

  final VoidCallback? onTap;

  Color styleColor(BuildContext context) {
    return isEnable
        ? isSelected
            ? context.cvColors().textFirst
            : context.cvColors().textSecond
        : context.cvColors().textIconCommonQuaternary;
  }
}

enum MSXToolStyle {
  // 颜色
  color,
  // 粗细
  weight,
  // 虚线
  dot,
  // 填充
  area,
  // 锁定
  lock,
  // 删除
  delete;
}

class MSXToolkitActionWidget extends MSXActionWidget {
  const MSXToolkitActionWidget({
    super.key,
    super.isEnable,
    super.isSelected,
    super.onTap,
    required this.style,
    required this.config,
  });

  final MSXToolStyle style;

  final DrawingLineConfig config;

  @override
  Widget build(BuildContext context) {
    Widget widget;
    switch (style) {
      case MSXToolStyle.color:
      case MSXToolStyle.weight:
      case MSXToolStyle.dot:
      case MSXToolStyle.area:
        widget = _arrowWidget(context);
        break;
      case MSXToolStyle.lock:
        widget = SvgPicture.asset(
          context.asset(
              isEnable && isSelected
                  ? MsximageAsset.assetSvgMsxKDrawToolLock
                  : MsximageAsset.assetSvgMsxKDrawToolUnlock,
              noDark: true),
          width: 14,
          height: 14,
          colorFilter: ColorFilter.mode(styleColor(context), BlendMode.srcATop),
        );
        break;
      case MSXToolStyle.delete:
        widget = SvgPicture.asset(
          context.asset(MsximageAsset.assetSvgMsxKDrawToolDelete,
              noDark: true),
          width: 14,
          height: 14,
          colorFilter: ColorFilter.mode(styleColor(context), BlendMode.srcATop),
        );
        break;
    }
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: widget,
      ),
    );
  }

  Widget _arrowWidget(BuildContext context) {
    Widget leftWidget;
    switch (style) {
      case MSXToolStyle.color:
        leftWidget = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxKDrawToolColor,
                  noDark: true),
              width: 16,
              height: 16,
              colorFilter:
                  ColorFilter.mode(styleColor(context), BlendMode.srcATop),
            ),
            const SizedBox(height: 4),
            Container(width: 16, height: 3, color: config.lineColor.value),
          ],
        );
        break;
      case MSXToolStyle.weight:
        leftWidget = Container(
          height: config.lineWeight.value,
          width: 18,
          color: styleColor(context),
        );
        break;
      case MSXToolStyle.dot:
        leftWidget = SizedBox(
          width: 18,
          child: MSXDashLine(
            dashLength: config.lineDotStyle.dotSpace == 0
                ? 1
                : config.lineDotStyle.dotSpace,
            dashSpacing: config.lineDotStyle.dotSpace == 0 ? 0 : 1,
            dashWidth: 0.6,
            color: styleColor(context),
          ),
        );
        break;
      case MSXToolStyle.area:
        leftWidget = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxKDrawToolArea,
                  noDark: true),
              width: 16,
              height: 16,
              colorFilter:
                  ColorFilter.mode(styleColor(context), BlendMode.srcATop),
            ),
            const SizedBox(height: 4),
            Container(width: 16, height: 3, color: config.areaColor.value),
          ],
        );
        break;
      case MSXToolStyle.lock:
      case MSXToolStyle.delete:
        leftWidget = const SizedBox();
        break;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        leftWidget,
        const SizedBox(width: 4),
        SvgPicture.asset(
          context.asset(
              isSelected
                  ? MsximageAsset.assetSvgMsxKDrawArrowDown
                  : MsximageAsset.assetSvgMsxKDrawArrowUp,
              noDark: true),
          width: 8,
          height: 4,
          colorFilter: ColorFilter.mode(styleColor(context), BlendMode.srcATop),
        ),
      ],
    );
  }
}
// endregion

// region select widget
abstract class MSXSelectWidget<T> extends StatelessWidget {
  const MSXSelectWidget({super.key, required this.onSelect});

  final ValueChanged<T> onSelect;

  double get width;

  double get height;
}

class MSXAllColorWidget extends MSXSelectWidget<LineColor> {
  const MSXAllColorWidget({super.key, required super.onSelect});

  @override
  double get width => 90;

  @override
  double get height => 66;

  @override
  Widget build(BuildContext context) {
    const data = LineColor.values;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: context.cvColors().bgStrokeTertiaryLine),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: data
            .map((e) => InkWell(
                  onTap: () {
                    onSelect.call(e);
                  },
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: e.value,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class MSXAllWeightWidget extends MSXSelectWidget<LineWeight> {
  const MSXAllWeightWidget({super.key, required super.onSelect});

  @override
  double get width => 40;

  @override
  double get height => 80;

  @override
  Widget build(BuildContext context) {
    const data = LineWeight.values;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: context.cvColors().bgStrokeTertiaryLine),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: data
            .map((e) => InkWell(
                  onTap: () {
                    onSelect.call(e);
                  },
                  child: Container(
                    height: 18,
                    alignment: Alignment.center,
                    child: Container(
                      width: 18,
                      height: e.value,
                      color: context.cvColors().textFirst,
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class MSXAllDotWidget extends MSXSelectWidget<DotStyle> {
  const MSXAllDotWidget({super.key, required super.onSelect});

  @override
  double get width => 40;

  @override
  double get height => 80;

  @override
  Widget build(BuildContext context) {
    final data = [
      DotStyle.weight,
      DotStyle.middle,
      DotStyle.light,
      DotStyle.none
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: context.cvColors().bgStrokeTertiaryLine),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: data
            .map((e) => InkWell(
                  onTap: () {
                    onSelect.call(e);
                  },
                  child: Container(
                    height: 18,
                    alignment: Alignment.center,
                    child: SizedBox(
                      width: 18,
                      child: MSXDashLine(
                        dashLength: e.dotSpace == 0 ? 1 : e.dotSpace,
                        dashSpacing: e.dotSpace == 0 ? 0 : 1,
                        dashWidth: 0.6,
                        color: context.cvColors().textFirst,
                      ),
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class MSXAllAreaWidget extends MSXSelectWidget<LineAreaColor> {
  const MSXAllAreaWidget({super.key, required super.onSelect});

  @override
  double get width => 116;

  @override
  double get height => 66;

  @override
  Widget build(BuildContext context) {
    const data = LineAreaColor.values;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: context.cvColors().bgStrokeTertiaryLine),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        children: data
            .map((e) => InkWell(
                  onTap: () {
                    onSelect.call(e);
                  },
                  child: e.value == Colors.transparent
                      ? Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color:
                                      context.cvColors().bgStrokeTertiaryLine),
                              color: context.cvColors().bgFirst),
                          child: CustomPaint(
                            painter: MSX_TransparentSlashPainter(
                              strokeWidth: 1,
                              color: context.cvColors().red,
                            ),
                          ),
                        )
                      : Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: e.value,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                ),
            )
            .toList(),
      ),
    );
  }
}

class MSX_TransparentSlashPainter extends CustomPainter {
  final double strokeWidth;
  final Color color;

  MSX_TransparentSlashPainter({
    required this.strokeWidth,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(size.width, 0);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
// endregion
