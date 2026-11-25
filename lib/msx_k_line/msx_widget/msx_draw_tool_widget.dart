import 'package:msx/msx_common/msx_extension.dart';
import 'package:k_chart/flutter_k_chart.dart';

import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXDrawToolWidget extends ConsumerStatefulWidget {
  const MSXDrawToolWidget({
    super.key,
    required this.controller,
    required this.onDrawingLineStyleChanged,
    required this.onMagnetChanged,
    required this.onContinuousChanged,
    required this.onHideChanged,
    required this.onClear,
    required this.onExit,
  });

  final DrawingCurrentLineController controller;

  // 画线类型改变
  final ValueChanged<DrawingLineStyle> onDrawingLineStyleChanged;

  // 磁吸改变
  final ValueChanged<bool> onMagnetChanged;

  // 连续画线改变
  final ValueChanged<bool> onContinuousChanged;

  // 隐藏改变
  final ValueChanged<bool> onHideChanged;

  // 清除
  final VoidCallback onClear;

  // 退出
  final VoidCallback onExit;

  @override
  ConsumerState<MSXDrawToolWidget> createState() => MSX_DrawToolWidgetState();
}

class MSX_DrawToolWidgetState extends ConsumerState<MSXDrawToolWidget> {
  DrawingLineStyle? _selectedStyle;

  final GlobalKey _firstKey = GlobalKey();
  bool _isEditFirst = false;
  DrawingLineStyle _firstStyle = DrawingLineStyle.trendLine;

  final GlobalKey _secondKey = GlobalKey();
  bool _isEditSecond = false;
  DrawingLineStyle _secondStyle = DrawingLineStyle.threeWaveLine;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      if (widget.controller.isUpdate) {
        final entity = widget.controller.entity;
        if (entity != null && entity.isComplete) {
          setState(() {
            _selectedStyle = null;
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final mKlineDrawParamsWatcher = ref.watch(klineDrawParamsProvider);
    final enableMagnet = mKlineDrawParamsWatcher.enableMagnet;
    final enableContinuous = mKlineDrawParamsWatcher.enableContinuous;
    final isHiddenDrawingLine = mKlineDrawParamsWatcher.isHiddenDrawingLine;

    return SizedBox(
      width: 60,
      child: Flex(
        direction: Axis.vertical,
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          MSXStyleItemWidget(
            key: _firstKey,
            isEditing: _isEditFirst,
            isSelected: _selectedStyle == _firstStyle,
            style: _firstStyle,
            onTap: () {
              if (_selectedStyle != _firstStyle) {
                _isEditFirst = true;
                // 弹窗
                final targetRect = _firstKey.globalPaintBounds ?? Rect.zero;
                showDrawStyleListDialog(
                  context: context,
                  top: targetRect.top - 8,
                  right: MediaQuery.of(context).size.width - targetRect.left,
                  list: [
                    DrawingLineStyle.trendLine,
                    DrawingLineStyle.extendedTrendLine,
                    DrawingLineStyle.ray,
                    DrawingLineStyle.horizontalStraightLine,
                    DrawingLineStyle.horizontalLineSegment,
                    DrawingLineStyle.verticalLineSegment,
                    DrawingLineStyle.parallelLines,
                    DrawingLineStyle.priceLine,
                  ],
                ).then((value) {
                  if (value is DrawingLineStyle) {
                    _firstStyle = value;
                    _onDrawingLineStyle(value);
                  }
                  setState(() {
                    _isEditFirst = false;
                  });
                });
              } else {
                _selectedStyle = null;
              }
              setState(() {});
            },
          ),
          MSXStyleItemWidget(
            key: _secondKey,
            isEditing: _isEditSecond,
            isSelected: _selectedStyle == _secondStyle,
            style: _secondStyle,
            onTap: () {
              if (_selectedStyle != _secondStyle) {
                _isEditSecond = true;
                // 弹窗
                final targetRect = _secondKey.globalPaintBounds ?? Rect.zero;
                showDrawStyleListDialog(
                  context: context,
                  top: targetRect.top - 8,
                  right: MediaQuery.of(context).size.width - targetRect.left,
                  list: [
                    DrawingLineStyle.threeWaveLine,
                    DrawingLineStyle.fiveWaveLine,
                  ],
                ).then((value) {
                  if (value is DrawingLineStyle) {
                    _secondStyle = value;
                    _onDrawingLineStyle(value);
                  }
                  setState(() {
                    _isEditSecond = false;
                  });
                },
                );
              } else {
                _selectedStyle = null;
              }
              setState(() {});
            },
          ),
          MSXStyleItemWidget(
            isSelected: _selectedStyle == DrawingLineStyle.rectangle,
            style: DrawingLineStyle.rectangle,
            onTap: () {
              if (_selectedStyle != DrawingLineStyle.rectangle) {
                _onDrawingLineStyle(DrawingLineStyle.rectangle);
              } else {
                _selectedStyle = null;
              }
              setState(() {});
            },
          ),
          MSXStyleItemWidget(
            isSelected: _selectedStyle == DrawingLineStyle.fibonacciRetracement,
            style: DrawingLineStyle.fibonacciRetracement,
            onTap: () {
              if (_selectedStyle != DrawingLineStyle.fibonacciRetracement) {
                _onDrawingLineStyle(DrawingLineStyle.fibonacciRetracement);
              } else {
                _selectedStyle = null;
              }
              setState(() {});
            },
          ),
          Container(
              width: 26, height: 1, color: context.cvColors().inputBackground),
          MSXControlWidget(
            isSelected: enableMagnet,
            style: MSXControlType.magnet,
            onTap: () {
              final paramsState = ref.read(klineDrawParamsProvider.notifier);
              paramsState.updateEnableMagnet(!enableMagnet);

              widget.onMagnetChanged(!enableMagnet);
            },
          ),
          MSXControlWidget(
            isSelected: enableContinuous,
            style: MSXControlType.continuous,
            onTap: () {
              final paramsState = ref.read(klineDrawParamsProvider.notifier);
              paramsState.updateEnableContinuous(!enableContinuous);

              widget.onContinuousChanged(!enableContinuous);
            },
          ),
          MSXControlWidget(
            isSelected: isHiddenDrawingLine,
            style: MSXControlType.hide,
            onTap: () {
              _onChangeHideLine(!isHiddenDrawingLine);
            },
          ),
          MSXControlWidget(style: MSXControlType.clear, onTap: widget.onClear),
          MSXControlWidget(style: MSXControlType.exit, onTap: widget.onExit),
        ],
      ),
    );
  }

  // 画线
  void _onDrawingLineStyle(DrawingLineStyle style) {
    _selectedStyle = style;
    widget.onDrawingLineStyleChanged(style);
    _onChangeHideLine(false);
  }

  // 设置隐藏线
  void _onChangeHideLine(bool isHidden) {
    final paramsState = ref.read(klineDrawParamsProvider.notifier);
    paramsState.updateIsHiddenDrawingLine(isHidden);
    widget.onHideChanged(isHidden);
  }
}

// region tool action

abstract class MSXToolActionWidget extends StatelessWidget {
  const MSXToolActionWidget({
    super.key,
    this.isEditing = false,
    this.isSelected = false,
    this.onTap,
  });

  final bool isEditing;

  final bool isSelected;

  final VoidCallback? onTap;

  Color styleColor(BuildContext context) {
    return isEditing || isSelected
        ? context.cvColors().textFirst
        : context.cvColors().textDisable;
  }
}

enum MSXControlType {
  magnet,
  continuous,
  hide,
  clear,
  exit,
}

class MSXControlWidget extends MSXToolActionWidget {
  const MSXControlWidget({
    super.key,
    super.isEditing,
    super.isSelected,
    super.onTap,
    required this.style,
  });

  final MSXControlType style;

  @override
  Widget build(BuildContext context) {
    String assetPath;
    switch (style) {
      case MSXControlType.magnet:
        assetPath = MsximageAsset.assetSvgMsxKDrawMagnet;
        break;
      case MSXControlType.continuous:
        assetPath = MsximageAsset.assetSvgMsxKDrawContinuous;
        break;
      case MSXControlType.hide:
        if (isSelected) {
          assetPath = MsximageAsset.assetSvgMsxKDrawHide;
        } else {
          assetPath = MsximageAsset.assetSvgMsxKDrawShow;
        }
        break;
      case MSXControlType.clear:
        assetPath = MsximageAsset.assetSvgMsxKDrawEraser;
        break;
      case MSXControlType.exit:
        assetPath = MsximageAsset.assetSvgMsxKDrawExit;
        break;
    }

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 12),
            SvgPicture.asset(
              assetPath,
              width: 18,
              height: 18,
              colorFilter:
                  ColorFilter.mode(styleColor(context), BlendMode.srcATop),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

class MSXStyleItemWidget extends MSXToolActionWidget {
  const MSXStyleItemWidget({
    super.key,
    super.isEditing,
    super.isSelected,
    super.onTap,
    required this.style,
  });

  final DrawingLineStyle style;

  @override
  Widget build(BuildContext context) {
    bool isShowArrow;
    switch (style) {
      case DrawingLineStyle.trendLine:
      case DrawingLineStyle.extendedTrendLine:
      case DrawingLineStyle.ray:
      case DrawingLineStyle.horizontalStraightLine:
      case DrawingLineStyle.horizontalLineSegment:
      case DrawingLineStyle.verticalLineSegment:
      case DrawingLineStyle.parallelLines:
      case DrawingLineStyle.priceLine:
      case DrawingLineStyle.threeWaveLine:
      case DrawingLineStyle.fiveWaveLine:
        isShowArrow = true;
        break;
      case DrawingLineStyle.rectangle:
      case DrawingLineStyle.fibonacciRetracement:
        isShowArrow = false;
        break;
    }

    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            isShowArrow
                ? Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: SvgPicture.asset(
                      isEditing
                          ? MsximageAsset.assetSvgMsxKDrawArrowRight
                          : MsximageAsset.assetSvgMsxKDrawArrowLeft,
                      width: 4,
                      height: 6,
                      colorFilter: ColorFilter.mode(
                          styleColor(context), BlendMode.srcATop),
                    ),
                  )
                : const SizedBox(width: 12),
            SvgPicture.asset(
              style.logoPath,
              width: 18,
              height: 18,
              colorFilter:
                  ColorFilter.mode(styleColor(context), BlendMode.srcATop),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    );
  }
}

extension MSXDrawingLineStyleExt on DrawingLineStyle {
  String get logoPath {
    switch (this) {
      case DrawingLineStyle.trendLine:
        return MsximageAsset.assetSvgMsxKDrawTrendLine;
      case DrawingLineStyle.extendedTrendLine:
        return MsximageAsset.assetSvgMsxKDrawExtendedTrendLine;
      case DrawingLineStyle.ray:
        return MsximageAsset.assetSvgMsxKDrawRay;
      case DrawingLineStyle.horizontalStraightLine:
        return MsximageAsset.assetSvgMsxKDrawHorizontalStraightLine;
      case DrawingLineStyle.horizontalLineSegment:
        return MsximageAsset.assetSvgMsxKDrawHorizontalLineSegment;
      case DrawingLineStyle.verticalLineSegment:
        return MsximageAsset.assetSvgMsxKDrawVerticalLineSegment;
      case DrawingLineStyle.parallelLines:
        return MsximageAsset.assetSvgMsxKDrawParallelLines;
      case DrawingLineStyle.priceLine:
        return MsximageAsset.assetSvgMsxKDrawPriceLine;
      case DrawingLineStyle.threeWaveLine:
        return MsximageAsset.assetSvgMsxKDrawThreeWaveLine;
      case DrawingLineStyle.fiveWaveLine:
        return MsximageAsset.assetSvgMsxKDrawFiveWaveLine;
      case DrawingLineStyle.rectangle:
        return MsximageAsset.assetSvgMsxKDrawRectangle;
      case DrawingLineStyle.fibonacciRetracement:
        return MsximageAsset.assetSvgMsxKDrawFibonacciRetracement;
    }
  }

  String title(BuildContext context) {
    switch (this) {
      case DrawingLineStyle.trendLine:
        return context.l10n().k_line_draw_trend_line;
      case DrawingLineStyle.extendedTrendLine:
        return context.l10n().k_line_draw_extended_trend_line;
      case DrawingLineStyle.ray:
        return context.l10n().k_line_draw_ray;
      case DrawingLineStyle.horizontalStraightLine:
        return context.l10n().k_line_draw_horizontal_straight_line;
      case DrawingLineStyle.horizontalLineSegment:
        return context.l10n().k_line_draw_horizontal_line_segment;
      case DrawingLineStyle.verticalLineSegment:
        return context.l10n().k_line_draw_vertical_line_segment;
      case DrawingLineStyle.parallelLines:
        return context.l10n().k_line_draw_paralle_lines;
      case DrawingLineStyle.priceLine:
        return context.l10n().k_line_draw_price_line;
      case DrawingLineStyle.threeWaveLine:
        return context.l10n().k_line_draw_three_wave_line;
      case DrawingLineStyle.fiveWaveLine:
        return context.l10n().k_line_draw_five_wave_line;
      case DrawingLineStyle.rectangle:
        return context.l10n().k_line_draw_rectangle;
      case DrawingLineStyle.fibonacciRetracement:
        return context.l10n().k_line_draw_fibonacci_retracement;
    }
  }
}

// endregion

Future<DrawingLineStyle?> showDrawStyleListDialog({
  required BuildContext context,
  double? top,
  double? right,
  required List<DrawingLineStyle> list,
}) {
  return showDialog(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      return Stack(
        children: [
          Positioned(
            top: top,
            right: right,
            child: MSXDrawingLineStyleDropdownDialog(
              list: list,
            ),
          )
        ],
      );
    },
  );
}

class MSXDrawingLineStyleDropdownDialog extends StatelessWidget {
  const MSXDrawingLineStyleDropdownDialog({
    super.key,
    required this.list,
  });

  final List<DrawingLineStyle> list;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.cvColors().bgThird,
        borderRadius: BorderRadius.circular(2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: list.map((e) => getItem(context, style: e)).toList(),
      ),
    );
  }

  Widget getItem(BuildContext context, {required DrawingLineStyle style}) {
    return InkWell(
      onTap: () {
        context.popHybrid(style);
      },
      child: SizedBox(
        height: 28,
        child: Row(
          children: [
            SvgPicture.asset(
              style.logoPath,
              width: 18,
              height: 18,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textDisable, BlendMode.srcATop),
            ),
            const SizedBox(width: 8),
            Text(
              style.title(context),
              style: context.h4(),
            ),
          ],
        ),
      ),
    );
  }
}
