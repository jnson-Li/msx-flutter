import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// UserGuide 相对锚点的方位，对应设计稿 Position
enum MSXUserGuidePosition {
  /// 卡片在目标上方，箭头居中朝下
  top,

  /// 卡片在目标上方，箭头靠左朝下
  topLeft,

  /// 卡片在目标上方，箭头靠右朝下
  topRight,

  /// 卡片在目标下方，箭头居中朝上
  bottom,

  /// 卡片在目标下方，箭头靠左朝上
  bottomLeft,

  /// 卡片在目标下方，箭头靠右朝上
  bottomRight,

  /// 卡片在目标左侧，箭头居中朝右
  left,

  /// 卡片在目标左侧，箭头靠上朝右
  leftTop,

  /// 卡片在目标左侧，箭头靠下朝右
  leftBottom,

  /// 卡片在目标右侧，箭头居中朝左
  right,

  /// 卡片在目标右侧，箭头靠上朝左
  rightTop,

  /// 卡片在目标右侧，箭头靠下朝左
  rightBottom,
}

/// UserGuide/Item 内容态，对应设计稿 Title / Only Title
enum MSXUserGuideContent {
  /// 16 标题 + 14 描述
  title,

  /// 仅 16 标题
  onlyTitle,

  /// 仅 14 正文
  body,
}

/// UserGuide/Item 底栏，对应设计稿 Button / Page arrow
enum MSXUserGuideControls {
  /// 无底栏
  none,

  /// Skip / Next / Done
  button,

  /// 左右翻页，末页为 Done
  pageArrow,
}

/// ItemButton / ItemArrow 的步骤态，对应设计稿 Status
enum MSXUserGuideStepStatus {
  /// 首页，可跳过和前进
  first,

  /// 中间页
  middle,

  /// 末页，主操作改为 Done
  last,
}

/// 指示箭头朝向
enum MSXUserGuideArrowDirection {
  up,
  down,
  left,
  right,
}

/// 由主题推导出的卡片色，供渲染与单测共用
class MSXUserGuideVisual {
  const MSXUserGuideVisual({
    required this.background,
    required this.foreground,
    required this.secondary,
  });

  final Color background;
  final Color foreground;
  final Color secondary;

  static MSXUserGuideVisual resolve({required MSXColors colors}) {
    return MSXUserGuideVisual(
      background: colors.layerModel,
      foreground: colors.textFirst,
      secondary: colors.textSecond,
    );
  }
}

/// 设计系统 UserGuide 新手引导，还原 Figma MSX UserGuide
///
/// 默认 Position=Top、Content=Title、Close=False、Controls=Button、首页 1/3。
/// 只定义引导卡和指示箭头；遮罩、高亮和已读由业务层负责。
class MSXUserGuide extends StatelessWidget {
  const MSXUserGuide({
    super.key,
    this.position = MSXUserGuidePosition.top,
    this.content = MSXUserGuideContent.title,
    this.showClose = false,
    this.controls = MSXUserGuideControls.button,
    this.stepStatus,
    this.currentPage = 1,
    this.totalPages = 3,
    this.title,
    this.description,
    this.skipText,
    this.nextText,
    this.doneText,
    this.onClose,
    this.onSkip,
    this.onNext,
    this.onPrevious,
    this.onDone,
  });

  /// 箭头相对卡片的位置
  final MSXUserGuidePosition position;

  /// 标题 / 仅标题 / 仅正文
  final MSXUserGuideContent content;

  /// 右上角 16 关闭，热区 20
  final bool showClose;

  /// 底栏形态
  final MSXUserGuideControls controls;

  /// 显式步骤态；空时由 [currentPage] / [totalPages] 推导
  final MSXUserGuideStepStatus? stepStatus;

  /// 当前页，从 1 起
  final int currentPage;

  /// 总页数，至少按 1 处理
  final int totalPages;

  /// 16 Medium 标题；空时按 Content 使用占位
  final String? title;

  /// 14 Regular 描述；空时使用占位
  final String? description;

  /// Skip 文案
  final String? skipText;

  /// Next 文案
  final String? nextText;

  /// Done 文案
  final String? doneText;

  final VoidCallback? onClose;
  final VoidCallback? onSkip;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onDone;

  static const itemKey = Key('msx_user_guide_item');
  static const arrowKey = Key('msx_user_guide_arrow');
  static const titleKey = Key('msx_user_guide_title');
  static const descriptionKey = Key('msx_user_guide_description');
  static const closeButtonKey = Key('msx_user_guide_close');
  static const skipButtonKey = Key('msx_user_guide_skip');
  static const nextButtonKey = Key('msx_user_guide_next');
  static const doneButtonKey = Key('msx_user_guide_done');
  static const previousButtonKey = Key('msx_user_guide_previous');
  static const pageCurrentKey = Key('msx_user_guide_page_current');
  static const pageTotalKey = Key('msx_user_guide_page_total');

  static const closeIcon = 'assets/images/icon/close.svg';
  static const chevronLeftIcon = 'assets/images/icon/chevron_left.svg';
  static const chevronRightIcon = 'assets/images/icon/chevron_right.svg';

  static const itemWidth = 250.0;
  static const contentWidth = 218.0;
  static const arrowLength = 46.0;
  static const arrowThickness = 8.0;
  static const closeHotSize = 20.0;
  static const arrowHotSize = 24.0;

  static const defaultTitle = 'Title';
  static const defaultOnlyTitle =
      'This is a copywriting description about beginner guidance';
  static const defaultDescription =
      "Lorem ipsum dolor sit amet, Beginner's Guide Tutorial Lorem ipsum dolor sit amet, Beginner's Guide Tutorial";
  static const defaultSkip = 'Skip';
  static const defaultNext = 'Next';
  static const defaultDone = 'Done';

  int get _current => currentPage < 1 ? 1 : currentPage;

  int get _total => totalPages < 1 ? 1 : totalPages;

  MSXUserGuideStepStatus get resolvedStatus {
    if (stepStatus != null) {
      return stepStatus!;
    }
    if (_current >= _total) {
      return MSXUserGuideStepStatus.last;
    }
    if (_current <= 1) {
      return MSXUserGuideStepStatus.first;
    }
    return MSXUserGuideStepStatus.middle;
  }

  bool get _showDescription => content != MSXUserGuideContent.onlyTitle;

  bool get _isHorizontal =>
      position == MSXUserGuidePosition.left ||
      position == MSXUserGuidePosition.leftTop ||
      position == MSXUserGuidePosition.leftBottom ||
      position == MSXUserGuidePosition.right ||
      position == MSXUserGuidePosition.rightTop ||
      position == MSXUserGuidePosition.rightBottom;

  bool get _arrowAfterCard =>
      position == MSXUserGuidePosition.top ||
      position == MSXUserGuidePosition.topLeft ||
      position == MSXUserGuidePosition.topRight ||
      position == MSXUserGuidePosition.left ||
      position == MSXUserGuidePosition.leftTop ||
      position == MSXUserGuidePosition.leftBottom;

  MSXUserGuideArrowDirection get arrowDirection {
    switch (position) {
      case MSXUserGuidePosition.bottom:
      case MSXUserGuidePosition.bottomLeft:
      case MSXUserGuidePosition.bottomRight:
        return MSXUserGuideArrowDirection.up;
      case MSXUserGuidePosition.left:
      case MSXUserGuidePosition.leftTop:
      case MSXUserGuidePosition.leftBottom:
        return MSXUserGuideArrowDirection.right;
      case MSXUserGuidePosition.right:
      case MSXUserGuidePosition.rightTop:
      case MSXUserGuidePosition.rightBottom:
        return MSXUserGuideArrowDirection.left;
      case MSXUserGuidePosition.top:
      case MSXUserGuidePosition.topLeft:
      case MSXUserGuidePosition.topRight:
        return MSXUserGuideArrowDirection.down;
    }
  }

  String get _titleText {
    if (title != null && title!.isNotEmpty) {
      return title!;
    }
    if (content == MSXUserGuideContent.onlyTitle) {
      return defaultOnlyTitle;
    }
    return defaultTitle;
  }

  String get _descriptionText {
    if (description != null && description!.isNotEmpty) {
      return description!;
    }
    return defaultDescription;
  }

  @override
  Widget build(BuildContext context) {
    final visual = MSXUserGuideVisual.resolve(colors: context.cvColors());
    final item = _buildItem(visual);
    final arrow = _buildArrow(visual);
    // 箭头贴在卡片朝向目标的一侧：上下用 Column，左右用 Row
    if (_isHorizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: _rowAlignment,
        children: _arrowAfterCard ? [item, arrow] : [arrow, item],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: _columnAlignment,
      children: _arrowAfterCard ? [item, arrow] : [arrow, item],
    );
  }

  CrossAxisAlignment get _columnAlignment {
    switch (position) {
      case MSXUserGuidePosition.topLeft:
      case MSXUserGuidePosition.bottomLeft:
        return CrossAxisAlignment.start;
      case MSXUserGuidePosition.topRight:
      case MSXUserGuidePosition.bottomRight:
        return CrossAxisAlignment.end;
      case MSXUserGuidePosition.top:
      case MSXUserGuidePosition.bottom:
      case MSXUserGuidePosition.left:
      case MSXUserGuidePosition.leftTop:
      case MSXUserGuidePosition.leftBottom:
      case MSXUserGuidePosition.right:
      case MSXUserGuidePosition.rightTop:
      case MSXUserGuidePosition.rightBottom:
        return CrossAxisAlignment.center;
    }
  }

  CrossAxisAlignment get _rowAlignment {
    switch (position) {
      case MSXUserGuidePosition.leftTop:
      case MSXUserGuidePosition.rightTop:
        return CrossAxisAlignment.start;
      case MSXUserGuidePosition.leftBottom:
      case MSXUserGuidePosition.rightBottom:
        return CrossAxisAlignment.end;
      case MSXUserGuidePosition.top:
      case MSXUserGuidePosition.topLeft:
      case MSXUserGuidePosition.topRight:
      case MSXUserGuidePosition.bottom:
      case MSXUserGuidePosition.bottomLeft:
      case MSXUserGuidePosition.bottomRight:
      case MSXUserGuidePosition.left:
      case MSXUserGuidePosition.right:
        return CrossAxisAlignment.center;
    }
  }

  Widget _buildArrow(MSXUserGuideVisual visual) {
    return MSXUserGuideArrow(
      key: arrowKey,
      direction: arrowDirection,
      color: visual.background,
    );
  }

  /// 内容卡：固定 250 宽、16 内边距、区块间距 16、圆角 8，无描边和投影
  Widget _buildItem(MSXUserGuideVisual visual) {
    return SizedBox(
      width: itemWidth,
      child: DecoratedBox(
        key: itemKey,
        decoration: BoxDecoration(
          color: visual.background,
          borderRadius: BorderRadius.circular(MSXUIConstants.radius8),
        ),
        child: Padding(
          padding: const EdgeInsets.all(MSXUIConstants.spacing16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _textBlock(visual),
              if (controls != MSXUserGuideControls.none) ...[
                const SizedBox(height: MSXUIConstants.spacing16),
                _footer(visual),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _textBlock(MSXUserGuideVisual visual) {
    final close = showClose ? _closeButton(visual) : null;
    if (content == MSXUserGuideContent.body) {
      return _textWithClose(
        visual,
        text: _descriptionText,
        textKey: descriptionKey,
        style: visual.foreground.s14W400.copyWith(height: 1.3),
        close: close,
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _textWithClose(
          visual,
          text: _titleText,
          textKey: titleKey,
          style: visual.foreground.s16W500.copyWith(height: 1.3),
          close: close,
        ),
        if (_showDescription) ...[
          const SizedBox(height: MSXUIConstants.spacing8),
          SizedBox(
            width: contentWidth,
            child: Text(
              _descriptionText,
              key: descriptionKey,
              style: visual.foreground.s14W400.copyWith(height: 1.3),
            ),
          ),
        ],
      ],
    );
  }

  Widget _textWithClose(
    MSXUserGuideVisual visual, {
    required String text,
    required Key textKey,
    required TextStyle style,
    required Widget? close,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            text,
            key: textKey,
            style: style,
          ),
        ),
        if (close != null) ...[
          const SizedBox(width: MSXUIConstants.spacing8),
          close,
        ],
      ],
    );
  }

  /// Close 热区 20×20：2 内边距包 16 图标，与 16 标题行高对齐
  Widget _closeButton(MSXUserGuideVisual visual) {
    return GestureDetector(
      key: closeButtonKey,
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: Padding(
        padding: const EdgeInsets.all(MSXUIConstants.spacing2),
        child: _svg(closeIcon, visual.foreground, MSXUIConstants.px_16),
      ),
    );
  }

  /// 底栏：页码在左，Skip/Next/Done 或翻页箭头在右
  Widget _footer(MSXUserGuideVisual visual) {
    final last = resolvedStatus == MSXUserGuideStepStatus.last;
    final pageGap = controls == MSXUserGuideControls.pageArrow
        ? MSXUIConstants.spacing16
        : MSXUIConstants.spacing12;
    return SizedBox(
      width: contentWidth,
      child: Row(
        children: [
          _pageLabel(visual),
          SizedBox(width: pageGap),
          if (controls == MSXUserGuideControls.pageArrow)
            _arrowControls(visual, last)
          else
            _buttonControls(visual, last),
        ],
      ),
    );
  }

  Widget _pageLabel(MSXUserGuideVisual visual) {
    return Expanded(
      child: Row(
        children: [
          Text(
            '$_current',
            key: pageCurrentKey,
            style: visual.foreground.s12W400.copyWith(height: 1.3),
          ),
          Text(
            '/$_total',
            key: pageTotalKey,
            style: visual.secondary.s10W400.copyWith(height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _buttonControls(MSXUserGuideVisual visual, bool last) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!last) ...[
          GestureDetector(
            key: skipButtonKey,
            behavior: HitTestBehavior.opaque,
            onTap: onSkip,
            child: Text(
              skipText ?? defaultSkip,
              style: visual.foreground.s12W500.copyWith(height: 1.3),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing16),
          _primaryButton(
            key: nextButtonKey,
            label: nextText ?? defaultNext,
            onTap: onNext,
          ),
        ] else
          _primaryButton(
            key: doneButtonKey,
            label: doneText ?? defaultDone,
            onTap: onDone,
          ),
      ],
    );
  }

  Widget _arrowControls(MSXUserGuideVisual visual, bool last) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _iconButton(
          key: previousButtonKey,
          icon: chevronLeftIcon,
          color: visual.foreground,
          onTap: onPrevious,
        ),
        const SizedBox(width: MSXUIConstants.spacing16),
        if (last)
          _primaryButton(
            key: doneButtonKey,
            label: doneText ?? defaultDone,
            onTap: onDone,
          )
        else
          _iconButton(
            key: nextButtonKey,
            icon: chevronRightIcon,
            color: visual.foreground,
            onTap: onNext,
          ),
      ],
    );
  }

  Widget _primaryButton({
    required Key key,
    required String label,
    required VoidCallback? onTap,
  }) {
    return KeyedSubtree(
      key: key,
      child: MSXGeneralButton(
        label: label,
        size: MSXGeneralButtonSize.s24,
        onTap: onTap,
      ),
    );
  }

  Widget _iconButton({
    required Key key,
    required String icon,
    required Color color,
    required VoidCallback? onTap,
  }) {
    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: arrowHotSize,
        height: arrowHotSize,
        child: IgnorePointer(
          child: Center(
            child: _svg(icon, color, MSXUIConstants.px_16),
          ),
        ),
      ),
    );
  }

  Widget _svg(String path, Color color, double size) {
    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      theme: SvgTheme(currentColor: color),
    );
  }
}

/// 46×8 或 8×46 的四向指示，与卡片同色
class MSXUserGuideArrow extends StatelessWidget {
  const MSXUserGuideArrow({
    super.key,
    required this.direction,
    required this.color,
  });

  final MSXUserGuideArrowDirection direction;
  final Color color;

  bool get _vertical =>
      direction == MSXUserGuideArrowDirection.up ||
      direction == MSXUserGuideArrowDirection.down;

  @override
  Widget build(BuildContext context) {
    final width =
        _vertical ? MSXUserGuide.arrowLength : MSXUserGuide.arrowThickness;
    final height =
        _vertical ? MSXUserGuide.arrowThickness : MSXUserGuide.arrowLength;
    return CustomPaint(
      size: Size(width, height),
      painter: _MSXUserGuideArrowPainter(direction: direction, color: color),
    );
  }
}

class _MSXUserGuideArrowPainter extends CustomPainter {
  const _MSXUserGuideArrowPainter({
    required this.direction,
    required this.color,
  });

  final MSXUserGuideArrowDirection direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // 以设计稿 46×8 朝下路径为基准，再旋转到四向
    canvas.save();
    switch (direction) {
      case MSXUserGuideArrowDirection.down:
        break;
      case MSXUserGuideArrowDirection.up:
        canvas
          ..translate(0, size.height)
          ..scale(1, -1);
        break;
      case MSXUserGuideArrowDirection.right:
        canvas
          ..translate(0, MSXUserGuide.arrowLength)
          ..rotate(-math.pi / 2);
        break;
      case MSXUserGuideArrowDirection.left:
        canvas
          ..translate(MSXUserGuide.arrowThickness, 0)
          ..rotate(math.pi / 2);
        break;
    }
    canvas.drawPath(_downPath(), Paint()..color = color);
    canvas.restore();
  }

  Path _downPath() {
    return Path()
      ..moveTo(13.8005, 0)
      ..lineTo(32.1995, 0)
      ..cubicTo(31.3409, 0, 30.5182, 0.345107, 29.9165, 0.957736)
      ..lineTo(24.1415, 6.83773)
      ..cubicTo(23.5144, 7.47622, 22.4856, 7.47622, 21.8585, 6.83773)
      ..lineTo(16.0835, 0.957734)
      ..cubicTo(15.4818, 0.345106, 14.6591, 0, 13.8005, 0)
      ..close();
  }

  @override
  bool shouldRepaint(_MSXUserGuideArrowPainter oldDelegate) {
    return oldDelegate.direction != direction || oldDelegate.color != color;
  }
}

OverlayEntry? _currentUserGuideEntry;

void _removeUserGuideEntry(OverlayEntry? entry) {
  if (entry != null && entry.mounted) {
    entry.remove();
  }
  if (identical(_currentUserGuideEntry, entry)) {
    _currentUserGuideEntry = null;
  }
}

/// 在锚点旁弹出 UserGuide；同时只保留一条。点遮罩关闭。
OverlayEntry showMSXUserGuide(
  BuildContext context, {
  MSXUserGuidePosition position = MSXUserGuidePosition.top,
  MSXUserGuideContent content = MSXUserGuideContent.title,
  bool showClose = false,
  MSXUserGuideControls controls = MSXUserGuideControls.button,
  MSXUserGuideStepStatus? stepStatus,
  int currentPage = 1,
  int totalPages = 3,
  String? title,
  String? description,
  String? skipText,
  String? nextText,
  String? doneText,
  VoidCallback? onClose,
  VoidCallback? onSkip,
  VoidCallback? onNext,
  VoidCallback? onPrevious,
  VoidCallback? onDone,
  GlobalKey? anchorKey,
  Rect? anchorRect,
  bool barrierDismissible = true,
}) {
  _removeUserGuideEntry(_currentUserGuideEntry);

  final overlay = Overlay.of(context);
  final overlayBox = overlay.context.findRenderObject() as RenderBox?;
  final resolvedAnchor = _resolveAnchorRect(
    overlayBox: overlayBox,
    anchorKey: anchorKey,
    anchorRect: anchorRect,
  );

  late OverlayEntry entry;
  void dismiss() => _removeUserGuideEntry(entry);
  entry = OverlayEntry(
    builder: (overlayContext) {
      return _MSXUserGuideOverlay(
        anchor: resolvedAnchor,
        position: position,
        barrierDismissible: barrierDismissible,
        onDismiss: dismiss,
        child: _MSXUserGuideOverlaySession(
          position: position,
          content: content,
          showClose: showClose,
          controls: controls,
          stepStatus: stepStatus,
          currentPage: currentPage,
          totalPages: totalPages,
          title: title,
          description: description,
          skipText: skipText,
          nextText: nextText,
          doneText: doneText,
          onClose: () {
            dismiss();
            onClose?.call();
          },
          onSkip: () {
            dismiss();
            onSkip?.call();
          },
          onNext: onNext,
          onPrevious: onPrevious,
          onDone: () {
            dismiss();
            onDone?.call();
          },
        ),
      );
    },
  );
  _currentUserGuideEntry = entry;
  overlay.insert(entry);
  return entry;
}

/// 移除当前 UserGuide，已消失时不会重复 remove
void hideMSXUserGuide() {
  _removeUserGuideEntry(_currentUserGuideEntry);
}

Rect? _resolveAnchorRect({
  required RenderBox? overlayBox,
  GlobalKey? anchorKey,
  Rect? anchorRect,
}) {
  if (anchorRect != null) {
    if (overlayBox == null) {
      return anchorRect;
    }
    final topLeft = overlayBox.globalToLocal(anchorRect.topLeft);
    return topLeft & anchorRect.size;
  }
  final box = anchorKey?.currentContext?.findRenderObject() as RenderBox?;
  if (box == null || !box.hasSize) {
    return null;
  }
  final origin = overlayBox == null
      ? box.localToGlobal(Offset.zero)
      : box.localToGlobal(Offset.zero, ancestor: overlayBox);
  return origin & box.size;
}

/// Overlay 内自己维护当前页，Next / 翻页箭头才能真正切步
class _MSXUserGuideOverlaySession extends StatefulWidget {
  const _MSXUserGuideOverlaySession({
    required this.position,
    required this.content,
    required this.showClose,
    required this.controls,
    required this.stepStatus,
    required this.currentPage,
    required this.totalPages,
    required this.title,
    required this.description,
    required this.skipText,
    required this.nextText,
    required this.doneText,
    required this.onClose,
    required this.onSkip,
    required this.onNext,
    required this.onPrevious,
    required this.onDone,
  });

  final MSXUserGuidePosition position;
  final MSXUserGuideContent content;
  final bool showClose;
  final MSXUserGuideControls controls;
  final MSXUserGuideStepStatus? stepStatus;
  final int currentPage;
  final int totalPages;
  final String? title;
  final String? description;
  final String? skipText;
  final String? nextText;
  final String? doneText;
  final VoidCallback? onClose;
  final VoidCallback? onSkip;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final VoidCallback? onDone;

  @override
  State<_MSXUserGuideOverlaySession> createState() =>
      _MSXUserGuideOverlaySessionState();
}

class _MSXUserGuideOverlaySessionState
    extends State<_MSXUserGuideOverlaySession> {
  late int _page;

  @override
  void initState() {
    super.initState();
    _page = widget.currentPage < 1 ? 1 : widget.currentPage;
  }

  int get _total => widget.totalPages < 1 ? 1 : widget.totalPages;

  void _next() {
    if (_page < _total) {
      setState(() => _page += 1);
    }
    widget.onNext?.call();
  }

  void _previous() {
    if (_page > 1) {
      setState(() => _page -= 1);
    }
    widget.onPrevious?.call();
  }

  @override
  Widget build(BuildContext context) {
    return MSXUserGuide(
      position: widget.position,
      content: widget.content,
      showClose: widget.showClose,
      controls: widget.controls,
      stepStatus: widget.stepStatus,
      currentPage: _page,
      totalPages: widget.totalPages,
      title: widget.title,
      description: widget.description,
      skipText: widget.skipText,
      nextText: widget.nextText,
      doneText: widget.doneText,
      onClose: widget.onClose,
      onSkip: widget.onSkip,
      onNext: _next,
      onPrevious: _previous,
      onDone: widget.onDone,
    );
  }
}

class _MSXUserGuideOverlay extends StatelessWidget {
  const _MSXUserGuideOverlay({
    required this.anchor,
    required this.position,
    required this.barrierDismissible,
    required this.onDismiss,
    required this.child,
  });

  final Rect? anchor;
  final MSXUserGuidePosition position;
  final bool barrierDismissible;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: barrierDismissible ? onDismiss : null,
            behavior: HitTestBehavior.opaque,
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
        CustomSingleChildLayout(
          delegate: _MSXUserGuideLayoutDelegate(
            anchor: anchor,
            position: position,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: child,
          ),
        ),
      ],
    );
  }
}

/// 把箭头尖对准锚点中心，再把卡片夹在屏幕内
class _MSXUserGuideLayoutDelegate extends SingleChildLayoutDelegate {
  const _MSXUserGuideLayoutDelegate({
    required this.anchor,
    required this.position,
  });

  final Rect? anchor;
  final MSXUserGuidePosition position;

  static const _margin = MSXUIConstants.spacing8;
  static const _tipInset = MSXUserGuide.arrowLength / 2;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    return constraints.loosen();
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    if (anchor == null) {
      return Offset(
        (size.width - childSize.width) / 2,
        size.height * 0.3,
      );
    }
    final target = _targetPoint(anchor!);
    var dx = target.dx - _tipX(childSize);
    var dy = target.dy - _tipY(childSize);
    final maxX = size.width - childSize.width - _margin;
    final maxY = size.height - childSize.height - _margin;
    return Offset(
      dx.clamp(_margin, maxX < _margin ? _margin : maxX),
      dy.clamp(_margin, maxY < _margin ? _margin : maxY),
    );
  }

  Offset _targetPoint(Rect target) {
    switch (position) {
      case MSXUserGuidePosition.top:
      case MSXUserGuidePosition.topLeft:
      case MSXUserGuidePosition.topRight:
        return Offset(target.center.dx, target.top);
      case MSXUserGuidePosition.bottom:
      case MSXUserGuidePosition.bottomLeft:
      case MSXUserGuidePosition.bottomRight:
        return Offset(target.center.dx, target.bottom);
      case MSXUserGuidePosition.left:
      case MSXUserGuidePosition.leftTop:
      case MSXUserGuidePosition.leftBottom:
        return Offset(target.left, target.center.dy);
      case MSXUserGuidePosition.right:
      case MSXUserGuidePosition.rightTop:
      case MSXUserGuidePosition.rightBottom:
        return Offset(target.right, target.center.dy);
    }
  }

  double _tipX(Size childSize) {
    switch (position) {
      case MSXUserGuidePosition.topLeft:
      case MSXUserGuidePosition.bottomLeft:
        return _tipInset;
      case MSXUserGuidePosition.topRight:
      case MSXUserGuidePosition.bottomRight:
        return childSize.width - _tipInset;
      case MSXUserGuidePosition.left:
      case MSXUserGuidePosition.leftTop:
      case MSXUserGuidePosition.leftBottom:
        return childSize.width;
      case MSXUserGuidePosition.right:
      case MSXUserGuidePosition.rightTop:
      case MSXUserGuidePosition.rightBottom:
        return 0;
      case MSXUserGuidePosition.top:
      case MSXUserGuidePosition.bottom:
        return childSize.width / 2;
    }
  }

  double _tipY(Size childSize) {
    switch (position) {
      case MSXUserGuidePosition.top:
      case MSXUserGuidePosition.topLeft:
      case MSXUserGuidePosition.topRight:
        return childSize.height;
      case MSXUserGuidePosition.bottom:
      case MSXUserGuidePosition.bottomLeft:
      case MSXUserGuidePosition.bottomRight:
        return 0;
      case MSXUserGuidePosition.leftTop:
      case MSXUserGuidePosition.rightTop:
        return _tipInset;
      case MSXUserGuidePosition.leftBottom:
      case MSXUserGuidePosition.rightBottom:
        return childSize.height - _tipInset;
      case MSXUserGuidePosition.left:
      case MSXUserGuidePosition.right:
        return childSize.height / 2;
    }
  }

  @override
  bool shouldRelayout(_MSXUserGuideLayoutDelegate oldDelegate) {
    return oldDelegate.anchor != anchor || oldDelegate.position != position;
  }
}
