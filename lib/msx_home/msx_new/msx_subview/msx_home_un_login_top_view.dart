import 'package:flutter/foundation.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

/// 首页未登录促销入口：主图 + 奖励文案 + 登录/注册按钮。
class MSXHomeUnLoginTopView extends StatefulWidget {
  const MSXHomeUnLoginTopView({super.key, this.topInset = 0, this.externalBackground = false});

  /// 导航栏覆盖在媒体上的高度。
  final double topInset;

  final bool externalBackground;

  /// 新用户奖励金额暂时写死，后续可改为接口下发。
  static const String promoBonusAmount = '\$150+ USDT';

  static const String promoImageAsset =
      'assets/msxImage/msx_home_hero_figma_v2.png';

  /// 主图可见区域的宽高比，用于稳定占位高度。
  static const double promoImageAspectRatio = 780 / 662;

  /// 文案相对主图底边的上移量。
  /// 设计稿：文案顶 y=312、底 y=378，头图高 425 → 距底约 47；
  /// 导航下内容起始后，390 宽主图高约 290 时，等价 bottom inset ≈ 8，
  /// 使文案落在倒影下沿而非贴进硬币。
  static const double promoCopyBottomInset = 8;

  /// 主图底到登录按钮顶的间距。
  /// 文案底已相对主图底上移 [promoCopyBottomInset]，故用 20-8=12，
  /// 保证文案底到按钮仍为设计稿 gap 20。
  static const double promoImageToButtonGap = 12;

  @override
  State<MSXHomeUnLoginTopView> createState() => MSXHomeUnLoginTopViewState();
}

class MSXHomeUnLoginTopViewState extends State<MSXHomeUnLoginTopView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _trackSignUpHintExposure();
      _trackGuidedTasksSignupExposure();
    });
  }

  /// 注册提示曝光埋点
  void _trackSignUpHintExposure() {
    MSXHomeEventsTracker.trackSignUpHintShow();
  }

  /// 注册提示点击埋点
  void _trackSignUpHintClick() {
    MSXHomeEventsTracker.trackSignUpHintClick();
  }

  /// 引导注册任务曝光埋点
  void _trackGuidedTasksSignupExposure() {
    MSXHomeEventsTracker.trackGuidedTasksSignupShow();
  }

  /// 引导注册任务点击埋点
  void _trackGuidedTasksSignupClick(String buttonName) {
    MSXHomeEventsTracker.trackGuidedTasksSignupClick(buttonName: buttonName);
  }

  void _onLoginRegisterTap() {
    _trackSignUpHintClick();
    _trackGuidedTasksSignupClick('LogIn');
    pushToLogin();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final l10n = context.l10n();
    // 金额高亮：Up to get up to $150+ USDT
    const amountLabel = ' ${MSXHomeUnLoginTopView.promoBonusAmount}';
    final titleParts = l10n.home_unlogin_promo_title.split(r'%1$s');
    final titlePrefix = titleParts.isNotEmpty ? titleParts.first : '';
    final titleSuffix = titleParts.length > 1 ? titleParts[1] : '';

    // 双行促销文案：叠在主图倒影下沿，间距按设计稿 9676:225184。
    final promoCopy = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 普通文案用 Medium，避免整体偏粗；绿色金额用 Semibold，
          // 对齐设计稿 Switzer Semibold 的 $ 字形（贯通竖线）。
          Text.rich(
            TextSpan(
              style: colors.textFirst.s24W500.copyWith(height: 1.3),
              children: [
                TextSpan(text: titlePrefix),
                TextSpan(
                  text: amountLabel,
                  style: colors.textBrand.s24W600.copyWith(height: 1.3),
                ),
                if (titleSuffix.isNotEmpty) TextSpan(text: titleSuffix),
              ],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.home_unlogin_promo_subtitle,
            style: colors.textFirst.s24W500.copyWith(height: 1.3),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 主图 + 文案叠层：文案贴倒影下沿（bottom inset 8），避免过于靠上。
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            SizedBox(
              key: const ValueKey('home_promo_artwork_viewport'),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final canvasWidth = constraints.maxWidth;
                  return SizedBox(
                    height: (canvasWidth - 48).clamp(0.0, double.infinity) /
                            MSXHomeUnLoginTopView.promoImageAspectRatio +
                        8 + widget.topInset,
                    child: widget.externalBackground
                        ? const SizedBox.expand()
                        : const MSXHomePromoBackground(),
                  );
                },
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: MSXHomeUnLoginTopView.promoCopyBottomInset,
              child: promoCopy,
            ),
          ],
        ),
        const SizedBox(
          key: ValueKey('home_promo_transition'),
          height: MSXHomeUnLoginTopView.promoImageToButtonGap,
          width: double.infinity,
        ),
        // 登录/注册：全宽胶囊主按钮；底边不加额外 padding，
        // 与下方行情区间距交给行情区自身 top（设计稿共 16）。
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: _onLoginRegisterTap,
            child: Container(
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.main,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                l10n.home_login_regiser,
                style: colors.colorBlack.s16W500.copyWith(height: 1.3),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 头图区独立媒体层；后续可在此替换为视频背景。
class MSXHomePromoBackground extends StatelessWidget {
  const MSXHomePromoBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          context.asset(MSXHomeUnLoginTopView.promoImageAsset),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                context.cvColors().whiteBlack.withValues(alpha: 0),
                context.cvColors().whiteBlack,
              ],
              stops: const [0.72, 1],
            ),
          ),
        ),
      ],
    );
  }
}

/// 头图随首页上滚；下拉时保持覆盖顶部，避免露出空白。
class MSXHomeScrollingPromoBackground extends StatefulWidget {
  const MSXHomeScrollingPromoBackground({
    super.key,
    required this.scrollController,
    required this.userDragging,
    required this.topInset,
  });

  final ScrollController scrollController;
  final ValueListenable<bool> userDragging;
  final double topInset;

  @override
  State<MSXHomeScrollingPromoBackground> createState() =>
      _MSXHomeScrollingPromoBackgroundState();
}

class _MSXHomeScrollingPromoBackgroundState
    extends State<MSXHomeScrollingPromoBackground> {
  bool _returningFromOverscroll = false;

  @override
  void didUpdateWidget(covariant MSXHomeScrollingPromoBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scrollController != widget.scrollController) {
      _returningFromOverscroll = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final height = (constraints.maxWidth - 48).clamp(0.0, double.infinity) /
              MSXHomeUnLoginTopView.promoImageAspectRatio +
          8 + widget.topInset;
      return AnimatedBuilder(
        animation: Listenable.merge([widget.scrollController, widget.userDragging]),
        child: SizedBox(
          key: const ValueKey('home_promo_background'),
          height: height,
          child: const MSXHomePromoBackground(),
        ),
        builder: (context, child) {
          final controller = widget.scrollController;
          var offset = 0.0;
          if (controller.hasClients) {
            final position = controller.position;
            if (position.pixels < 0) {
              _returningFromOverscroll = true;
            } else if (widget.userDragging.value ||
                !position.isScrollingNotifier.value) {
              _returningFromOverscroll = false;
            }
            if (!_returningFromOverscroll) {
              offset = position.pixels.clamp(0.0, double.infinity);
            }
          }
          return IgnorePointer(
            child: Transform.translate(offset: Offset(0, -offset), child: child),
          );
        },
      );
    });
  }
}
