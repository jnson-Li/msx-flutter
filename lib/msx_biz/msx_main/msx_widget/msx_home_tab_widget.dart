import 'package:lottie/lottie.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 普通 Tab（非交易）Lottie 动效的展示尺寸，与原 SVG 图标 24px 一致
const double kMSXTabLottieSize = 24;

/// 拼接底部 Tab Lottie 资源路径
String msxTabLottiePath(String key, {required bool isDark, required bool isActive}) {
  return 'assets/lottie/msx_tab_${key}_${isDark ? 'dark' : 'light'}_${isActive ? 'hover' : 'normal'}.json';
}

/// 首页底部导航子tab
class MSXHomeTabWidget extends StatefulWidget {
  final MSXNavItemData itemData;
  final bool isActive;
  final VoidCallback onTap;

  const MSXHomeTabWidget({required this.itemData, required this.isActive, required this.onTap});

  @override
  State<MSXHomeTabWidget> createState() => _MSXHomeTabWidgetState();
}

class _MSXHomeTabWidgetState extends State<MSXHomeTabWidget> with SingleTickerProviderStateMixin {
  /// Lottie 播放控制器，页面销毁时在 dispose 中释放
  late final AnimationController _controller;

  /// 已加载的动效时长；资源未加载前为空
  Duration? _duration;

  bool get _isTrade => widget.itemData.iconSize > 24;

  bool get _useLottie => widget.itemData.lottieKey != null;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this);
  }

  @override
  void didUpdateWidget(MSXHomeTabWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 选中状态变化：切换到 hover/normal 资源并从头播放一次
    if (oldWidget.isActive != widget.isActive && _duration != null) {
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// 资源加载完成：首次展示停在末帧（静止态），状态切换后的新资源播放一次
  void _onLoaded(LottieComposition composition, {required bool animate}) {
    _duration = composition.duration;
    _controller.duration = composition.duration;
    if (animate) {
      _controller.forward(from: 0);
    } else {
      _controller.value = 1;
    }
  }

  Widget _buildLottie(BuildContext context) {
    final isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    final size = _isTrade ? widget.itemData.iconSize : kMSXTabLottieSize;
    final path = msxTabLottiePath(widget.itemData.lottieKey!, isDark: isDark, isActive: widget.isActive);
    // 首次构建（_duration 为空）直接静止；之后因选中状态变化而换资源时播放
    final animate = _duration != null;
    return SizedBox(
      width: widget.itemData.iconSize,
      height: widget.itemData.iconSize,
      child: OverflowBox(
        maxWidth: size,
        maxHeight: size,
        child: Lottie.asset(
          path,
          key: ValueKey(path),
          controller: _controller,
          width: size,
          height: size,
          fit: BoxFit.contain,
          onLoaded: (c) => _onLoaded(c, animate: animate),
        ),
      ),
    );
  }

  Widget _buildSvg(BuildContext context, Color color) {
    final itemData = widget.itemData;
    final isActive = widget.isActive;
    return SvgPicture.asset(
      context.asset(
        isActive ? itemData.activePath : itemData.path,
        noDark: isActive,
      ),
      width: itemData.iconSize,
      height: itemData.iconSize,
      fit: BoxFit.contain,
      colorFilter: _isTrade ? null : ColorFilter.mode(color, BlendMode.srcIn),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.isActive;
    final selectedColor = context.cvColors().textFirst;
    final unselectedColor = context.cvColors().textThird;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _useLottie
                ? _buildLottie(context)
                : _buildSvg(context, isActive ? selectedColor : unselectedColor),
            const SizedBox(height: 4),
            Text(
              widget.itemData.label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.visible,
              textAlign: TextAlign.center,
              style: (isActive ? selectedColor : unselectedColor)
                  .s10W400
                  .copyWith(height: 1.3),
            ),
          ],
        ),
      ),
    );
  }
}

/// 导航项数据模型
class MSXNavItemData {
  final String path;
  final String activePath;
  final String label;
  final double iconSize;

  /// Lottie 动效资源标识（对应 assets/lottie/msx_tab_<key>_<light|dark>_<normal|hover>.json）；
  /// 为空时回退为 SVG 图标。
  final String? lottieKey;

  const MSXNavItemData({
    required this.path,
    required this.activePath,
    required this.label,
    this.iconSize = 24,
    this.lottieKey,
  });
}
