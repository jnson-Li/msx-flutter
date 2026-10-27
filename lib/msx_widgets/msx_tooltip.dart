import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_Colors.dart';

/// Tooltips 相对触发目标的位置，对应设计稿 Position
enum MSXTooltipPosition {
  /// 气泡在目标上方，箭头居中朝下
  top,

  /// 气泡在目标上方，箭头靠左朝下
  topLeft,

  /// 气泡在目标上方，箭头靠右朝下
  topRight,

  /// 气泡在目标下方，箭头居中朝上
  bottom,

  /// 气泡在目标下方，箭头靠左朝上
  bottomLeft,

  /// 气泡在目标下方，箭头靠右朝上
  bottomRight,

  /// 气泡在目标右侧，箭头在左侧朝左
  left,

  /// 气泡在目标左侧，箭头在右侧朝右
  right,
}

/// Tooltips/Item 内容态，对应设计稿 Item State
enum MSXTooltipType {
  /// 纯文案
  text,

  /// 文案 + 关闭
  close,

  /// 复制：20 图标 + 14 文案纵向排列
  copy,

  /// 多功能：20 图标 + 10 文案网格
  multiIcon,

  /// 仅图标：20 图标横向排列
  onlyIcon,
}

/// Tooltips/Arrows 四向
enum MSXTooltipArrowDirection {
  up,
  down,
  left,
  right,
}

/// Multi Icon / Only Icon 单项
class MSXTooltipAction {
  const MSXTooltipAction({
    required this.icon,
    this.label,
    this.onTap,
  });

  /// SVG 资源路径
  final String icon;

  /// Multi Icon 下的 10 Regular 文案；Only Icon 不展示
  final String? label;

  /// 点击该项；由 [showMSXTooltip] 负责先关弹层
  final VoidCallback? onTap;
}

/// 静态深色底与白字，Light / Dark 共用同一套
class MSXTooltipVisual {
  const MSXTooltipVisual({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;

  static MSXTooltipVisual resolve({required MSXColors colors}) {
    return MSXTooltipVisual(
      background: MSXJCBaseColor.gray14,
      foreground: colors.white,
    );
  }
}

/// 设计系统 Tooltips 文字气泡，还原 Figma MSX Tooltips
///
/// 默认 Position=Top、Plus=False、Type=Text。
/// Plus=True 时总宽 327，文案换行。只定义气泡本身，定位由 [showMSXTooltip] 负责。
class MSXTooltip extends StatelessWidget {
  const MSXTooltip({
    super.key,
    this.position = MSXTooltipPosition.top,
    this.plus = false,
    this.type = MSXTooltipType.text,
    this.message,
    this.actions = const [],
    this.onClose,
    this.onCopy,
  });

  /// 箭头相对气泡的位置
  final MSXTooltipPosition position;

  /// 是否使用 327 固定宽并允许换行
  final bool plus;

  /// 气泡内容态
  final MSXTooltipType type;

  /// 文案；空时按 Type / Plus 使用占位
  final String? message;

  /// Multi Icon / Only Icon 的操作项
  final List<MSXTooltipAction> actions;

  /// Close 热区，14×20，不额外撑开尺寸
  final VoidCallback? onClose;

  /// Copy 热区，20×20 图标
  final VoidCallback? onCopy;

  static const itemKey = Key('msx_tooltip_item');
  static const arrowKey = Key('msx_tooltip_arrow');
  static const messageKey = Key('msx_tooltip_message');
  static const closeButtonKey = Key('msx_tooltip_close');
  static const copyButtonKey = Key('msx_tooltip_copy');

  static const closeIcon = 'assets/images/icon/close.svg';
  static const copyIcon = 'assets/images/icon/copy.svg';
  static const favoriteIcon = 'assets/images/icon/favorite_star.svg';
  static const arrowLineUpIcon = 'assets/images/icon/arrow_line_up.svg';
  static const shareIcon = 'assets/images/icon/share_network.svg';

  static const defaultMessage = 'Lorem ipsum';
  static const defaultCopyLabel = 'Copy';
  static const defaultPlusMessage =
      'Lorem ipsum  Lorem ipsum  Lorem ipsum Lorem ipsumLorem ipsum  Lorem ipsum';

  static const plusWidth = 327.0;
  static const multiIconRowWidth = 248.0;
  static const multiIconItemWidth = 40.0;
  static const onlyIconHeight = 42.0;

  String get _messageText {
    if (message != null && message!.isNotEmpty) {
      return message!;
    }
    if (type == MSXTooltipType.copy) {
      return defaultCopyLabel;
    }
    if (plus) {
      return defaultPlusMessage;
    }
    return defaultMessage;
  }

  MSXTooltipArrowDirection get arrowDirection {
    switch (position) {
      case MSXTooltipPosition.bottom:
      case MSXTooltipPosition.bottomLeft:
      case MSXTooltipPosition.bottomRight:
        return MSXTooltipArrowDirection.up;
      case MSXTooltipPosition.left:
        return MSXTooltipArrowDirection.left;
      case MSXTooltipPosition.right:
        return MSXTooltipArrowDirection.right;
      case MSXTooltipPosition.top:
      case MSXTooltipPosition.topLeft:
      case MSXTooltipPosition.topRight:
        return MSXTooltipArrowDirection.down;
    }
  }

  bool get _isHorizontal =>
      position == MSXTooltipPosition.left ||
      position == MSXTooltipPosition.right;

  bool get _arrowAtStart =>
      position == MSXTooltipPosition.bottom ||
      position == MSXTooltipPosition.bottomLeft ||
      position == MSXTooltipPosition.bottomRight ||
      position == MSXTooltipPosition.left;

  @override
  Widget build(BuildContext context) {
    final visual = MSXTooltipVisual.resolve(colors: context.cvColors());
    final item = _buildItem(visual);
    final arrow = _buildArrow(visual);
    final itemChild = plus ? Expanded(child: item) : item;
    // 箭头贴在气泡朝向目标的一侧：上下用 Column，左右用 Row
    if (_isHorizontal) {
      return SizedBox(
        width: plus ? plusWidth : null,
        child: Row(
          mainAxisSize: plus ? MainAxisSize.max : MainAxisSize.min,
          children: position == MSXTooltipPosition.left
              ? [arrow, itemChild]
              : [itemChild, arrow],
        ),
      );
    }
    final boxItem = plus ? SizedBox(width: plusWidth, child: item) : item;
    return SizedBox(
      width: plus ? plusWidth : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: _columnAlignment,
        children: _arrowAtStart ? [arrow, boxItem] : [boxItem, arrow],
      ),
    );
  }

  CrossAxisAlignment get _columnAlignment {
    switch (position) {
      case MSXTooltipPosition.topLeft:
      case MSXTooltipPosition.bottomLeft:
        return CrossAxisAlignment.start;
      case MSXTooltipPosition.topRight:
      case MSXTooltipPosition.bottomRight:
        return CrossAxisAlignment.end;
      case MSXTooltipPosition.top:
      case MSXTooltipPosition.bottom:
      case MSXTooltipPosition.left:
      case MSXTooltipPosition.right:
        return CrossAxisAlignment.center;
    }
  }

  Widget _buildArrow(MSXTooltipVisual visual) {
    final insetCorner = position == MSXTooltipPosition.topLeft ||
        position == MSXTooltipPosition.topRight ||
        position == MSXTooltipPosition.bottomLeft ||
        position == MSXTooltipPosition.bottomRight;
    return Padding(
      padding: insetCorner
          ? const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing12)
          : EdgeInsets.zero,
      child: MSXTooltipArrow(
        key: arrowKey,
        direction: arrowDirection,
        color: visual.background,
      ),
    );
  }

  /// 气泡内容：左右 12、默认上下 8、圆角 6；按 Type 切换文案 / 关闭 / 复制 / 图标组合
  Widget _buildItem(MSXTooltipVisual visual) {
    return DecoratedBox(
      key: itemKey,
      decoration: BoxDecoration(
        color: visual.background,
        borderRadius: BorderRadius.circular(MSXUIConstants.radius6),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: MSXUIConstants.spacing12,
          vertical: type == MSXTooltipType.onlyIcon
              ? 0
              : type == MSXTooltipType.multiIcon
                  ? MSXUIConstants.spacing16
                  : MSXUIConstants.spacing8,
        ),
        child: _itemChild(visual),
      ),
    );
  }

  /// 按 Item State 组装内容：文案、关闭、复制、多功能网格或纯图标
  Widget _itemChild(MSXTooltipVisual visual) {
    switch (type) {
      case MSXTooltipType.close:
        return Row(
          mainAxisSize: plus ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(child: _text(visual, wrap: plus)),
            const SizedBox(width: MSXUIConstants.spacing8),
            _closeButton(visual),
          ],
        );
      case MSXTooltipType.copy:
        return GestureDetector(
          key: copyButtonKey,
          behavior: HitTestBehavior.opaque,
          onTap: onCopy,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _svg(
                copyIcon,
                visual.foreground,
                MSXUIConstants.px_20,
              ),
              const SizedBox(height: MSXUIConstants.spacing4),
              _text(visual, wrap: false),
            ],
          ),
        );
      case MSXTooltipType.multiIcon:
        return SizedBox(
          width: multiIconRowWidth,
          child: Wrap(
            spacing: MSXUIConstants.spacing12,
            runSpacing: MSXUIConstants.spacing12,
            children: [
              for (var i = 0; i < actions.length; i++)
                _multiIconItem(visual, actions[i], i),
            ],
          ),
        );
      case MSXTooltipType.onlyIcon:
        return SizedBox(
          height: onlyIconHeight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < actions.length; i++) ...[
                if (i > 0) const SizedBox(width: MSXUIConstants.spacing12),
                _onlyIconItem(visual, actions[i], i),
              ],
            ],
          ),
        );
      case MSXTooltipType.text:
        return _text(visual, wrap: plus);
    }
  }

  Widget _text(MSXTooltipVisual visual, {required bool wrap}) {
    return Text(
      _messageText,
      key: messageKey,
      softWrap: wrap,
      maxLines: wrap ? null : 1,
      style: visual.foreground.s14W400.copyWith(height: 1.3),
    );
  }

  /// Close 热区跟随 14 图标，上下各 3 对齐 14 字高，不额外改变气泡尺寸
  Widget _closeButton(MSXTooltipVisual visual) {
    return GestureDetector(
      key: closeButtonKey,
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.px_3),
        child: _svg(closeIcon, visual.foreground, MSXUIConstants.px_14),
      ),
    );
  }

  Widget _multiIconItem(
    MSXTooltipVisual visual,
    MSXTooltipAction action,
    int index,
  ) {
    return GestureDetector(
      key: Key('msx_tooltip_action_$index'),
      behavior: HitTestBehavior.opaque,
      onTap: action.onTap,
      child: SizedBox(
        width: multiIconItemWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _svg(action.icon, visual.foreground, MSXUIConstants.px_20),
            const SizedBox(height: MSXUIConstants.spacing4),
            if (action.label != null && action.label!.isNotEmpty)
              Text(
                action.label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: visual.foreground.s10W400.copyWith(height: 1.3),
              ),
          ],
        ),
      ),
    );
  }

  Widget _onlyIconItem(
    MSXTooltipVisual visual,
    MSXTooltipAction action,
    int index,
  ) {
    return GestureDetector(
      key: Key('msx_tooltip_action_$index'),
      behavior: HitTestBehavior.opaque,
      onTap: action.onTap,
      child: _svg(action.icon, visual.foreground, MSXUIConstants.px_20),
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

/// 14×5 或 5×14 的四向箭头，与气泡同色
class MSXTooltipArrow extends StatelessWidget {
  const MSXTooltipArrow({
    super.key,
    required this.direction,
    required this.color,
  });

  final MSXTooltipArrowDirection direction;
  final Color color;

  bool get _vertical =>
      direction == MSXTooltipArrowDirection.up ||
      direction == MSXTooltipArrowDirection.down;

  @override
  Widget build(BuildContext context) {
    final width = _vertical ? MSXUIConstants.px_14 : MSXUIConstants.px_5;
    final height = _vertical ? MSXUIConstants.px_5 : MSXUIConstants.px_14;
    return CustomPaint(
      size: Size(width, height),
      painter: _MSXTooltipArrowPainter(direction: direction, color: color),
    );
  }
}

class _MSXTooltipArrowPainter extends CustomPainter {
  const _MSXTooltipArrowPainter({
    required this.direction,
    required this.color,
  });

  final MSXTooltipArrowDirection direction;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    switch (direction) {
      case MSXTooltipArrowDirection.down:
        path
          ..moveTo(0, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width / 2, size.height);
        break;
      case MSXTooltipArrowDirection.up:
        path
          ..moveTo(0, size.height)
          ..lineTo(size.width, size.height)
          ..lineTo(size.width / 2, 0);
        break;
      case MSXTooltipArrowDirection.left:
        path
          ..moveTo(size.width, 0)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height / 2);
        break;
      case MSXTooltipArrowDirection.right:
        path
          ..moveTo(0, 0)
          ..lineTo(0, size.height)
          ..lineTo(size.width, size.height / 2);
        break;
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MSXTooltipArrowPainter oldDelegate) {
    return oldDelegate.direction != direction || oldDelegate.color != color;
  }
}

OverlayEntry? _currentTooltipEntry;

void _removeTooltipEntry(OverlayEntry? entry) {
  if (entry != null && entry.mounted) {
    entry.remove();
  }
  if (identical(_currentTooltipEntry, entry)) {
    _currentTooltipEntry = null;
  }
}

/// 在锚点旁弹出 Tooltips；同时只保留一条。点遮罩关闭。
OverlayEntry showMSXTooltip(
  BuildContext context, {
  MSXTooltipPosition position = MSXTooltipPosition.top,
  MSXTooltipType type = MSXTooltipType.text,
  bool plus = false,
  String? message,
  List<MSXTooltipAction> actions = const [],
  VoidCallback? onClose,
  VoidCallback? onCopy,
  GlobalKey? anchorKey,
  Rect? anchorRect,
}) {
  // 先安全摘掉旧气泡，并把关闭 / 复制 / 操作回调包一层，避免重复 remove
  _removeTooltipEntry(_currentTooltipEntry);

  final overlay = Overlay.of(context);
  final overlayBox = overlay.context.findRenderObject() as RenderBox?;
  final resolvedAnchor = _resolveAnchorRect(
    overlayBox: overlayBox,
    anchorKey: anchorKey,
    anchorRect: anchorRect,
  );

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (overlayContext) {
      return _MSXTooltipOverlay(
        anchor: resolvedAnchor,
        position: position,
        onDismiss: () => _removeTooltipEntry(entry),
        child: MSXTooltip(
          position: position,
          plus: plus,
          type: type,
          message: message,
          onClose: () {
            _removeTooltipEntry(entry);
            onClose?.call();
          },
          onCopy: () {
            _removeTooltipEntry(entry);
            onCopy?.call();
          },
          actions: [
            for (final action in actions)
              MSXTooltipAction(
                icon: action.icon,
                label: action.label,
                onTap: () {
                  _removeTooltipEntry(entry);
                  action.onTap?.call();
                },
              ),
          ],
        ),
      );
    },
  );
  _currentTooltipEntry = entry;
  overlay.insert(entry);
  return entry;
}

/// 移除当前 Tooltips，已消失时不会重复 remove
void hideMSXTooltip() {
  _removeTooltipEntry(_currentTooltipEntry);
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

class _MSXTooltipOverlay extends StatelessWidget {
  const _MSXTooltipOverlay({
    required this.anchor,
    required this.position,
    required this.onDismiss,
    required this.child,
  });

  final Rect? anchor;
  final MSXTooltipPosition position;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onDismiss,
            behavior: HitTestBehavior.opaque,
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
        CustomSingleChildLayout(
          delegate: _MSXTooltipLayoutDelegate(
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

/// 把箭头对准锚点中心，再把气泡夹在屏幕内
class _MSXTooltipLayoutDelegate extends SingleChildLayoutDelegate {
  const _MSXTooltipLayoutDelegate({
    required this.anchor,
    required this.position,
  });

  final Rect? anchor;
  final MSXTooltipPosition position;

  static const _margin = MSXUIConstants.spacing8;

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
    final target = anchor!;
    var dx = target.center.dx - _arrowCenterX(childSize);
    var dy = target.center.dy - _arrowCenterY(childSize);
    switch (position) {
      case MSXTooltipPosition.top:
      case MSXTooltipPosition.topLeft:
      case MSXTooltipPosition.topRight:
        dy = target.top - childSize.height;
        break;
      case MSXTooltipPosition.bottom:
      case MSXTooltipPosition.bottomLeft:
      case MSXTooltipPosition.bottomRight:
        dy = target.bottom;
        break;
      case MSXTooltipPosition.left:
        dx = target.right;
        break;
      case MSXTooltipPosition.right:
        dx = target.left - childSize.width;
        break;
    }
    final maxX = size.width - childSize.width - _margin;
    final maxY = size.height - childSize.height - _margin;
    return Offset(
      dx.clamp(_margin, maxX < _margin ? _margin : maxX),
      dy.clamp(_margin, maxY < _margin ? _margin : maxY),
    );
  }

  double _arrowCenterX(Size childSize) {
    switch (position) {
      case MSXTooltipPosition.topLeft:
      case MSXTooltipPosition.bottomLeft:
        return MSXUIConstants.spacing12 + MSXUIConstants.px_14 / 2;
      case MSXTooltipPosition.topRight:
      case MSXTooltipPosition.bottomRight:
        return childSize.width -
            MSXUIConstants.spacing12 -
            MSXUIConstants.px_14 / 2;
      case MSXTooltipPosition.left:
        return 0;
      case MSXTooltipPosition.right:
        return childSize.width;
      case MSXTooltipPosition.top:
      case MSXTooltipPosition.bottom:
        return childSize.width / 2;
    }
  }

  double _arrowCenterY(Size childSize) {
    switch (position) {
      case MSXTooltipPosition.top:
      case MSXTooltipPosition.topLeft:
      case MSXTooltipPosition.topRight:
        return childSize.height;
      case MSXTooltipPosition.bottom:
      case MSXTooltipPosition.bottomLeft:
      case MSXTooltipPosition.bottomRight:
        return 0;
      case MSXTooltipPosition.left:
      case MSXTooltipPosition.right:
        return childSize.height / 2;
    }
  }

  @override
  bool shouldRelayout(_MSXTooltipLayoutDelegate oldDelegate) {
    return oldDelegate.anchor != anchor || oldDelegate.position != position;
  }
}
