import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

/// 沉浸式头图高度相对屏宽的比例（设计稿约屏宽 × 0.66，可按图片微调）
const double kMSXNewsPointImmersiveCoverRatio = 0.66;

/// 头图构建器：[onError] 在图片加载失败时调用并返回占位组件
typedef MSXNewsPointCoverBuilder = Widget Function(
    BuildContext context, String url, Widget Function() onError);

/// 沉浸式文章详情骨架
///
/// 结构：单个滚动容器内依次为通栏头图与白色正文容器（顶部圆角并上移叠压头图），
/// 导航浮层固定在顶部：首屏透明 + 深色圆底白图标，随白色容器进入导航区渐变为白底黑图标。
/// 只有导航浮层随滚动进度重建，正文不参与；状态栏样式随页面生效，离开页面后自动恢复。
class MSXNewsPointImmersiveScaffold extends StatefulWidget {
  final String coverUrl;
  final Widget child;
  final VoidCallback? onShare;

  /// 头图加载失败时回调，由页面切换为标准结构
  final VoidCallback onCoverError;

  /// 头图构建器，缺省使用带缓存的网络图片；单测注入以模拟加载失败
  final MSXNewsPointCoverBuilder? coverBuilder;

  const MSXNewsPointImmersiveScaffold({
    super.key,
    required this.coverUrl,
    required this.child,
    required this.onCoverError,
    this.onShare,
    this.coverBuilder,
  });

  @override
  State<MSXNewsPointImmersiveScaffold> createState() =>
      _MSXNewsPointImmersiveScaffoldState();
}

class _MSXNewsPointImmersiveScaffoldState
    extends State<MSXNewsPointImmersiveScaffold> {
  final ScrollController _scrollController = ScrollController();

  /// 0 = 头图首屏态，1 = 白底阅读态
  final ValueNotifier<double> _progress = ValueNotifier(0);
  bool _coverErrorReported = false;

  double get _coverHeight =>
      MediaQuery.sizeOf(context).width * kMSXNewsPointImmersiveCoverRatio;

  /// 白色容器顶部到达导航底边时进度为 1（需扣除状态栏高度，否则会提前变白）
  double get _range =>
      _coverHeight - kToolbarHeight - MediaQuery.paddingOf(context).top;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final range = _range;
    if (range <= 0 || !_scrollController.hasClients) return;
    final value = (_scrollController.offset / range).clamp(0.0, 1.0);
    if ((value - _progress.value).abs() >= 0.001) _progress.value = value;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _progress.dispose();
    super.dispose();
  }

  /// 头图加载失败只上报一次，并在当前帧结束后通知页面，避免构建期间触发重建
  Widget _onCoverError() {
    if (!_coverErrorReported) {
      _coverErrorReported = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onCoverError();
      });
    }
    return ColoredBox(color: context.cvColors().bgSecond);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final width = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return Stack(
      children: [
        // 单滚动容器：头图随页面正常上移，不固定、不做视差
        CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                width: width,
                height: _coverHeight,
                child: widget.coverBuilder
                        ?.call(context, widget.coverUrl, _onCoverError) ??
                    CachedNetworkImage(
                      imageUrl: widget.coverUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: (width * dpr).round(),
                      placeholder: (_, __) =>
                          ColoredBox(color: colors.bgSecond),
                      errorWidget: (_, __, ___) => _onCoverError(),
                    ),
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                // 白色正文容器上移叠压头图底边，两侧圆角透出头图
                offset: const Offset(0, -20),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.bgFirst,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ],
        ),
        ValueListenableBuilder<double>(
          valueListenable: _progress,
          builder: (context, t, _) => _ImmersiveNavBar(
            progress: t,
            onShare: widget.onShare,
          ),
        ),
      ],
    );
  }
}

/// 沉浸式导航浮层：仅返回、分享按钮，中间不显示栏目名
class _ImmersiveNavBar extends StatelessWidget {
  final double progress;
  final VoidCallback? onShare;

  const _ImmersiveNavBar({required this.progress, this.onShare});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final t = progress;
    final background = Color.lerp(Colors.transparent, colors.bgFirst, t)!;
    final iconColor =
        Color.lerp(colors.textIconStaticPrimaryWhite, colors.textFirst, t)!;
    // 首屏按钮为半透明深色圆底，随进度淡出
    final chipColor = Colors.black.withValues(alpha: 0.35 * (1 - t));
    final share = onShare;

    // 状态栏图标在越过一半进度时切换：头图上为白色，白底阅读态为深色
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: t > 0.5 ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Container(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
        decoration: BoxDecoration(
          color: background,
          border: Border(
            bottom: BorderSide(
              color: colors.borderSubtle.withValues(alpha: t),
              width: 0.5,
            ),
          ),
        ),
        child: SizedBox(
          height: kToolbarHeight,
          child: Row(
            children: [
              const SizedBox(width: 12),
              _NavChip(
                icon: Icons.arrow_back_ios_new,
                iconColor: iconColor,
                background: chipColor,
                // 返回键加细白描边，保证在亮色头图上仍可辨识
                borderColor: colors.textIconStaticPrimaryWhite
                    .withValues(alpha: 0.6 * (1 - t)),
                onTap: () => Navigator.of(context).maybePop(),
              ),
              const Spacer(),
              if (share != null)
                _NavChip(
                  icon: Icons.ios_share,
                  iconColor: iconColor,
                  background: chipColor,
                  onTap: share,
                ),
              const SizedBox(width: 12),
            ],
          ),
        ),
      ),
    );
  }
}

/// 导航圆形按钮（直径 32）
class _NavChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color background;
  final Color? borderColor;
  final VoidCallback onTap;

  const _NavChip({
    required this.icon,
    required this.iconColor,
    required this.background,
    required this.onTap,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: borderColor == null
              ? null
              : Border.all(color: borderColor!, width: 1),
        ),
        child: Icon(icon, size: 16, color: iconColor),
      ),
    );
  }
}
