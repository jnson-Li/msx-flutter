import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_chart/msx_sparkline_chart_view.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_quota/msx_quota_celebrity_controller.dart';
import 'package:msx/msx_quota/msx_quota_index.dart';
import 'package:msx/msx_quota/msx_quota_index_controller.dart';
import 'package:msx/msx_quota/msx_quota_index_socket.dart';
import 'package:msx/msx_quota/msx_quota_macro.dart';
import 'package:msx/msx_quota/msx_quota_macro_controller.dart';
import 'package:msx/msx_quota/msx_quota_text_tab_bar.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// 美股总览顶部展示三大指数、名人持仓和宏观数据。
/// 三大指数走公开概览和 index_ticker。名称只用概览返回的 name。
/// 名人持仓的头像、名称、250 日收益和收益曲线走接口。
/// 点标题或标题旁箭头打开 H5 列表，点某位名人打开对应详情。
/// 宏观数据走精选宏观接口，放在名人持仓和热门榜单之间。
class MSXQuotaOverviewSections extends StatefulWidget {
  const MSXQuotaOverviewSections({
    super.key,
    this.celebritySource,
    this.indexSource,
    this.indexSocket,
    this.macroSource,
    this.onOpenCelebrityPage,
  });

  /// 名人持仓数据源，测试时注入；为空时请求公开接口。
  final MSXQuotaCelebritySource? celebritySource;

  /// 三大指数概览。测试时注入；为空时请求公开接口。
  final MSXQuotaIndexSource? indexSource;

  /// 三大指数行情。测试时注入；只有没注入概览时才连接真实行情。
  final MSXQuotaIndexSocket? indexSocket;

  /// 精选宏观。测试时注入；为空时请求公开接口。
  final MSXQuotaMacroSource? macroSource;

  /// 打开名人持仓 H5 的完整地址。测试时注入；为空时走应用内 WebView。
  final void Function(String url)? onOpenCelebrityPage;

  @override
  State<MSXQuotaOverviewSections> createState() =>
      _MSXQuotaOverviewSectionsState();
}

class _MSXQuotaOverviewSectionsState extends State<MSXQuotaOverviewSections>
    with SingleTickerProviderStateMixin {
  late final TabController _macroTabController;
  late final MSXQuotaCelebrityController _celebrityController;
  late final MSXQuotaMacroController _macroController;
  int _macroIndex = 0;

  @override
  void initState() {
    super.initState();
    _macroTabController = TabController(length: 4, vsync: this);
    _macroTabController.addListener(_onMacroTab);
    _celebrityController = MSXQuotaCelebrityController(
      source: widget.celebritySource ?? MSXQuotaCelebrityRepository(),
      onError: (message, stackTrace) =>
          logger.e(message, stackTrace: stackTrace),
    );
    _macroController = MSXQuotaMacroController(
      source: widget.macroSource ?? MSXQuotaMacroRepository(),
      onError: (message, stackTrace) =>
          logger.e(message, stackTrace: stackTrace),
    );
    _celebrityController.addListener(_rebuild);
    _macroController.addListener(_rebuild);
    // 首帧后再请求，避免加载状态回调发生在 initState 里。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      unawaited(_celebrityController.reload());
      unawaited(_macroController.reload());
    });
  }

  @override
  void dispose() {
    _macroTabController.removeListener(_onMacroTab);
    _macroTabController.dispose();
    _celebrityController.removeListener(_rebuild);
    _celebrityController.dispose();
    _macroController.removeListener(_rebuild);
    _macroController.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  /// 按当前线路和语言打开名人持仓 H5。path 不含语言段，避免把 /zh-CN 写死。
  void _openCelebrityH5(String path) {
    final url = MSXAppInfoManager().getBaseH5(path);
    final open = widget.onOpenCelebrityPage;
    if (open != null) {
      open(url);
      return;
    }
    pushToWebView(url: url);
  }

  void _onMacroTab() {
    final index = _macroTabController.index;
    if (!mounted || index == _macroIndex) {
      return;
    }
    // 点选当下就换图，不等 Tab 滑动动画结束。
    setState(() => _macroIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final kind = MSXQuotaMacroKind.values[_macroIndex];
    final macroPoints =
        _macroController.group?.series(kind) ?? const <MSXQuotaMacroPoint>[];
    final celebrities = _celebrityController.items;
    // 加载中或失败时保留两张 `--` 占位卡，避免布局跳动；接口明确返回空列表才隐藏整块。
    final showPlaceholder = celebrities.isEmpty &&
        (_celebrityController.loading || _celebrityController.failed);
    final showHoldings = celebrities.isNotEmpty || showPlaceholder;
    // 三大板块：距二级 Tab 16，块与块之间 24，底部 16 再接到热门榜单。
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 指数单独听行情，避免每条推送把名人持仓整块重绘。
          _MSXQuotaIndexSection(
            source: widget.indexSource,
            socket: widget.indexSocket,
          ),
          const SizedBox(height: 24),
          if (showHoldings) ...[
            _sectionTitle(
              context,
              l10n.quota_celebrity_holdings,
              showArrow: true,
              onTap: () => _openCelebrityH5(msxQuotaCelebrityListH5Path),
            ),
            const SizedBox(height: 12),
            _MSXQuotaHoldingList(
              items: showPlaceholder
                  ? List<MSXQuotaCelebrity?>.filled(
                      msxQuotaCelebrityPageSize, null)
                  : celebrities,
              sparks: _celebrityController.sparks,
              // 名单还在请求时，头像、名称、收益、说明和走势图都闪骨架。
              // 失败后没有数据可等，改回灰色圆和 `--`。
              contentPending: showPlaceholder && _celebrityController.loading,
              onOpen: (person) =>
                  _openCelebrityH5(msxQuotaCelebrityDetailH5Path(person.id)),
            ),
            const SizedBox(height: 24),
          ],
          // 宏观数据：四个指标共用一次精选接口，点 Tab 只换当前这组的图。
          _sectionTitle(context, l10n.quota_macro_data, showArrow: false),
          MSXQuotaTextTabBar(
            controller: _macroTabController,
            underlined: true,
            labels: [
              l10n.quota_macro_retail,
              l10n.quota_macro_cpi,
              l10n.quota_macro_nonfarm,
              l10n.quota_macro_pce,
            ],
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _macroBody(
              context,
              l10n,
              kind,
              macroPoints,
              waiting: _macroController.loading &&
                  _macroController.group == null,
            ),
          ),
        ],
      ),
    );
  }
}

/// 宏观图还在请求时用骨架。请求失败或这一组没有观测时，卡片里显示暂无数据。
Widget _macroBody(
  BuildContext context,
  Lt l10n,
  MSXQuotaMacroKind kind,
  List<MSXQuotaMacroPoint> points, {
  required bool waiting,
}) {
  if (waiting) {
    return const MSXQuotaMacroSkeleton();
  }
  if (points.isEmpty) {
    return const _MSXQuotaMacroEmpty();
  }
  final chart = msxQuotaMacroChartData(
    points: points,
    kind: kind,
    style: msxQuotaMacroAmountStyle(Localizations.localeOf(context)),
  );
  return _MSXQuotaMacroCard(
    data: chart,
    valueLabel: _macroValueLabel(l10n, kind),
    changeLabel: _macroChangeLabel(l10n, kind),
  );
}

Widget _sectionTitle(
  BuildContext context,
  String title, {
  required bool showArrow,
  VoidCallback? onTap,
}) {
  final header = Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SizedBox(
      height: 24,
      child: Row(
        children: [
          Text(title, style: context.cvColors().textFirst.s16W600),
          if (showArrow)
            SvgPicture.asset(
              ImagesIconAsset.assetSvgChevronRight,
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textFirst,
                BlendMode.srcIn,
              ),
            ),
        ],
      ),
    ),
  );
  if (onTap == null) {
    return header;
  }
  // 标题文字和右侧箭头共用这一行，点整行都打开同一个 H5。
  return GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: header,
  );
}

/// 三大指数横排。位置固定，名称只用概览接口。走势图 90×28，贴在涨跌幅下面。
class _MSXQuotaIndexSection extends StatefulWidget {
  const _MSXQuotaIndexSection({this.source, this.socket});

  final MSXQuotaIndexSource? source;
  final MSXQuotaIndexSocket? socket;

  @override
  State<_MSXQuotaIndexSection> createState() => _MSXQuotaIndexSectionState();
}

class _MSXQuotaIndexSectionState extends State<_MSXQuotaIndexSection> {
  late final MSXQuotaIndexController _controller;
  StreamSubscription<MSXLanChangeNotify>? _languageSubscription;

  @override
  void initState() {
    super.initState();
    final source = widget.source ?? MSXQuotaIndexRepository();
    // 测试注入概览时默认不握手；要验证推送时再把 socket 一并注入。
    final socket = widget.socket ??
        (widget.source == null
            ? MSXQuotaIndexWsSession(onError: _report)
            : const MSXQuotaIndexNoopSocket());
    _controller = MSXQuotaIndexController(
      source: source,
      socket: socket,
      onError: _report,
    );
    _controller.addListener(_onIndex);
    _languageSubscription = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      // 指数名称随 my-stonks-lang 下发，切语言后重新要一次概览。
      unawaited(_controller.reload());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.start();
      }
    });
  }

  @override
  void dispose() {
    _languageSubscription?.cancel();
    _controller.removeListener(_onIndex);
    _controller.dispose();
    super.dispose();
  }

  void _report(String message, StackTrace stackTrace) {
    logger.e(message, stackTrace: stackTrace);
  }

  void _onIndex() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return _MSXQuotaIndexRow(controller: _controller);
  }
}

class _MSXQuotaIndexRow extends StatelessWidget {
  const _MSXQuotaIndexRow({required this.controller});

  final MSXQuotaIndexController controller;

  @override
  Widget build(BuildContext context) {
    final quotes = controller.quotes;
    // 第一条报价还没到时用骨架。失败或缺少某个代码时改成 `--`。
    final pending = controller.loading && quotes.every((quote) => quote == null);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < msxQuotaIndexSymbols.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: pending
                  ? const MSXQuotaIndexSkeleton()
                  : _MSXQuotaIndexCard(
                      quote: i < quotes.length ? quotes[i] : null,
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MSXQuotaIndexCard extends StatelessWidget {
  const _MSXQuotaIndexCard({required this.quote});

  final MSXQuotaIndexQuote? quote;

  @override
  Widget build(BuildContext context) {
    final rawName = quote?.name.trim() ?? '';
    final name = rawName.isEmpty ? '--' : rawName;
    final percent = quote?.changePercent;
    final color = _trendColor(context, percent?.toDouble() ?? 0);
    return Container(
      height: 136,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cvColors().layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.cvColors().textSecond.s12W500,
          ),
          const SizedBox(height: 8),
          Text(
            msxQuotaIndexPriceText(quote?.price),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: color.s16W600,
          ),
          Text(msxQuotaCelebrityRateText(percent), style: color.s12W500),
          const SizedBox(height: 8),
          MSXSparklineChartView(
            data: quote?.spark ?? const [],
            color: color,
            size: const Size(90, 28),
            strokeWidth: 1,
            fillOpacity: 0.12,
            showEndDot: true,
          ),
        ],
      ),
    );
  }
}

/// 三大指数加载骨架。和名人持仓骨条分开，避免两边的数量断言缠在一起。
class MSXQuotaIndexSkeleton extends StatelessWidget {
  const MSXQuotaIndexSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 136,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cvColors().layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MSXQuotaIndexBone(width: 48, height: 12),
          SizedBox(height: 8),
          _MSXQuotaIndexBone(width: 72, height: 16),
          SizedBox(height: 4),
          _MSXQuotaIndexBone(width: 48, height: 12),
          SizedBox(height: 8),
          _MSXQuotaIndexBone(width: 90, height: 28),
        ],
      ),
    );
  }
}

class _MSXQuotaIndexBone extends StatelessWidget {
  const _MSXQuotaIndexBone({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final bone = colors.layerCard.computeLuminance() < 0.2
        ? MSXJCBaseColor.gray14
        : MSXJCBaseColor.gray5;
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: bone.withValues(alpha: 0.3),
        highlightColor: bone.withValues(alpha: 0.1),
        duration: const Duration(milliseconds: 1200),
      ),
      child: Skeleton.leaf(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: bone,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

/// 名人持仓通栏卡片，最多两张。箭头只在标题旁，卡片里不再重复。
/// `items` 中的 null 表示加载中或失败时的占位卡。
class _MSXQuotaHoldingList extends StatelessWidget {
  const _MSXQuotaHoldingList({
    required this.items,
    required this.sparks,
    required this.contentPending,
    required this.onOpen,
  });

  final List<MSXQuotaCelebrity?> items;
  final Map<int, List<double>> sparks;

  /// 名单还没返回。整张卡的头像、名称、收益和走势图都用骨架。
  final bool contentPending;

  /// 点开一位已返回的名人。占位卡没有 id，不触发。
  final ValueChanged<MSXQuotaCelebrity> onOpen;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _MSXQuotaHoldingCard(
              data: items[i],
              spark: _sparkOf(items[i]),
              contentPending: contentPending,
              // 名单已到、这条曲线还没回到 map 里，只闪右侧走势图。
              chartPending: !contentPending &&
                  items[i] != null &&
                  !sparks.containsKey(items[i]!.id),
              onOpen: onOpen,
            ),
          ],
        ],
      ),
    );
  }

  List<double> _sparkOf(MSXQuotaCelebrity? item) {
    final id = item?.id;
    if (id == null || !sparks.containsKey(id)) {
      return const [];
    }
    return sparks[id]!;
  }
}

class _MSXQuotaHoldingCard extends StatelessWidget {
  const _MSXQuotaHoldingCard({
    required this.data,
    required this.spark,
    required this.contentPending,
    required this.chartPending,
    required this.onOpen,
  });

  final MSXQuotaCelebrity? data;
  final List<double> spark;
  final ValueChanged<MSXQuotaCelebrity> onOpen;

  /// 名单请求还没结束。头像、名称、收益、说明和走势图都闪骨架。
  final bool contentPending;

  /// 名单已展示，这条 250 日曲线还没返回。
  final bool chartPending;

  @override
  Widget build(BuildContext context) {
    final rate = data?.rate250d;
    final color =
        _trendColor(context, (rate?.compareTo(Decimal.zero) ?? 0).toDouble());
    final colors = context.cvColors();
    final rawName = data?.name ?? '';
    final name = rawName.isEmpty ? '--' : rawName;
    // 亮色描边 #EBEDF1，暗色描边 #33373D。
    final avatarBorder = identical(colors, MSXColors.dark())
        ? colors.borderDefault
        : colors.borderBorder;
    final person = data;
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: Row(
              children: [
                _MSXQuotaHoldingAvatar(
                  avatar: data?.avatar ?? '',
                  pending: contentPending,
                  borderColor: avatarBorder,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: contentPending
                      ? const Align(
                          alignment: Alignment.centerLeft,
                          child: MSXQuotaCelebrityBone(width: 140, height: 21),
                        )
                      : Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: colors.textFirst.s16W500.copyWith(height: 1.3),
                        ),
                ),
                // 名称右侧箭头：贴在这一行最右，和标题用同一套 16 图标。
                const SizedBox(width: 12),
                SvgPicture.asset(
                  ImagesIconAsset.assetSvgChevronRight,
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(
                    colors.textFirst,
                    BlendMode.srcIn,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: contentPending
                    ? const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MSXQuotaCelebrityBone(width: 96, height: 26),
                          SizedBox(height: 4),
                          MSXQuotaCelebrityBone(width: 72, height: 18),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msxQuotaCelebrityRateText(rate),
                            style: color.s20W600.copyWith(height: 1.3),
                          ),
                          Text(
                            context.l10n().quota_holding_day_return,
                            style:
                                colors.textThird.s14W400.copyWith(height: 1.3),
                          ),
                        ],
                      ),
              ),
              const SizedBox(width: 16),
              // 名单或这条曲线还没到时，右侧用和行情列表一样的闪烁骨条占住 136×44。
              if (contentPending || chartPending)
                const MSXQuotaCelebrityBone(
                  width: 136,
                  height: 44,
                )
              else
                MSXSparklineChartView(
                  data: spark,
                  color: color,
                  size: const Size(136, 44),
                  strokeWidth: 1,
                  fillOpacity: 0.12,
                  showEndDot: true,
                ),
            ],
          ),
        ],
      ),
    );
    // 占位卡没有名人 id，不能拼详情地址，整张卡不可点。
    if (person == null) {
      return card;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onOpen(person),
      child: card,
    );
  }
}

/// 名人持仓骨架条。颜色、扫光和圆角与行情列表骨条一致。
class MSXQuotaCelebrityBone extends StatelessWidget {
  const MSXQuotaCelebrityBone({
    super.key,
    required this.width,
    required this.height,
    this.radius = 4,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    // 行情列表骨条是 divideSecondLine。放在 layerCard 上时暗色几乎重合，
    // 亮色、暗色都再深一档：亮色 gray5，暗色 gray14。
    final colors = context.cvColors();
    final bone = colors.layerCard.computeLuminance() < 0.2
        ? MSXJCBaseColor.gray14
        : MSXJCBaseColor.gray5;
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: bone.withValues(alpha: 0.3),
        highlightColor: bone.withValues(alpha: 0.1),
        duration: const Duration(milliseconds: 1200),
      ),
      child: Skeleton.leaf(
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: bone,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}

/// 头像直接画在圆形容器上。图片未到时这个圆闪骨架，没有地址或加载失败时只留灰圆。
class _MSXQuotaHoldingAvatar extends StatelessWidget {
  const _MSXQuotaHoldingAvatar({
    required this.avatar,
    required this.pending,
    required this.borderColor,
  });

  final String avatar;

  /// 名单还没返回。此时还不知道有没有头像，先显示骨架。
  final bool pending;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    if (avatar.isEmpty) {
      return _circle(context, shimmer: pending);
    }
    return CachedNetworkImage(
      imageUrl: avatar,
      width: 40,
      height: 40,
      fadeInDuration: const Duration(milliseconds: 200),
      imageBuilder: (context, image) {
        return _circle(
          context,
          image: DecorationImage(image: image, fit: BoxFit.cover),
        );
      },
      placeholder: (_, __) => _circle(context, shimmer: true),
      errorWidget: (_, __, ___) => _circle(context),
    );
  }

  /// 圆形容器。头像是容器自己的背景图，不再对子组件做裁剪。
  Widget _circle(
    BuildContext context, {
    DecorationImage? image,
    bool shimmer = false,
  }) {
    final colors = context.cvColors();
    final circle = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.bgThird,
        border: Border.all(color: borderColor, width: 0.833),
        image: image,
      ),
    );
    if (!shimmer) {
      return circle;
    }
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: colors.blackWhiteA8,
        highlightColor: colors.inputBackground,
        duration: const Duration(milliseconds: 1200),
      ),
      child: circle,
    );
  }
}

/// 宏观数据通栏图。零售右轴是环比，CPI、PCE 和非农右轴是预测。左线固定用买入绿。
class _MSXQuotaMacroCard extends StatelessWidget {
  const _MSXQuotaMacroCard({
    required this.data,
    required this.valueLabel,
    required this.changeLabel,
  });

  final MSXQuotaMacroChartData data;
  final String valueLabel;
  final String changeLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final valueColor = colors.tradeBuy;
    final changeColor = colors.textSecond;
    return Container(
      height: 288,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 212,
            child: _MSXQuotaMacroChart(
              data: data,
              axisColor: colors.textThird,
              gridColor: colors.borderDefault,
              valueColor: valueColor,
              changeColor: changeColor,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 32,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _legend(context, valueColor, valueLabel),
                  const SizedBox(width: 12),
                  _legend(context, changeColor, changeLabel),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(BuildContext context, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: context.cvColors().textSecond.s12W400),
      ],
    );
  }
}

const double _msxQuotaMacroLeftAxis = 76;
const double _msxQuotaMacroRightAxis = 64;
const double _msxQuotaMacroAxisGap = 8;

class _MSXQuotaMacroChart extends StatelessWidget {
  const _MSXQuotaMacroChart({
    required this.data,
    required this.axisColor,
    required this.gridColor,
    required this.valueColor,
    required this.changeColor,
  });

  final MSXQuotaMacroChartData data;
  final Color axisColor;
  final Color gridColor;
  final Color valueColor;
  final Color changeColor;

  @override
  Widget build(BuildContext context) {
    final style = axisColor.s12W400;
    final ticks = data.leftTicks.length;
    return Column(
      children: [
        SizedBox(
          height: 184,
          child: Stack(
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < ticks; i++)
                    SizedBox(
                      height: 16,
                      child: Row(
                        children: [
                          _axisLabel(
                            data.leftTicks[i],
                            _msxQuotaMacroLeftAxis,
                            style,
                            Alignment.centerLeft,
                          ),
                          const SizedBox(width: _msxQuotaMacroAxisGap),
                          Expanded(child: _MSXQuotaDash(color: gridColor)),
                          const SizedBox(width: _msxQuotaMacroAxisGap),
                          _axisLabel(
                            i < data.rightTicks.length
                                ? data.rightTicks[i]
                                : '',
                            _msxQuotaMacroRightAxis,
                            style,
                            Alignment.centerRight,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              Positioned(
                left: _msxQuotaMacroLeftAxis + _msxQuotaMacroAxisGap,
                right: _msxQuotaMacroRightAxis + _msxQuotaMacroAxisGap,
                top: 8,
                bottom: 8,
                child: CustomPaint(
                  painter: _MSXQuotaMacroSeriesPainter(
                    data: data,
                    valueColor: valueColor,
                    changeColor: changeColor,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: _msxQuotaMacroLeftAxis + _msxQuotaMacroAxisGap,
            right: _msxQuotaMacroRightAxis + _msxQuotaMacroAxisGap,
            top: 12,
          ),
          child: Row(
            children: [
              for (var i = 0; i < data.marks.length; i++)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: _macroMarkAlignment(i, data.marks.length),
                    child: Text(
                      data.marks[i],
                      maxLines: 1,
                      softWrap: false,
                      style: style,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 横轴首尾贴齐曲线两端，中间居中。只有一个日期时放在中间。
Alignment _macroMarkAlignment(int index, int count) {
  if (count <= 1) {
    return Alignment.center;
  }
  if (index == 0) {
    return Alignment.centerLeft;
  }
  if (index == count - 1) {
    return Alignment.centerRight;
  }
  return Alignment.center;
}

/// 刻度比固定宽度长时缩小，避免金额和百分比把虚线挤出卡片。
Widget _axisLabel(
  String text,
  double width,
  TextStyle style,
  Alignment alignment,
) {
  return SizedBox(
    width: width,
    height: 16,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(text, maxLines: 1, softWrap: false, style: style),
    ),
  );
}

class _MSXQuotaDash extends StatelessWidget {
  const _MSXQuotaDash({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 1,
      width: double.infinity,
      child: CustomPaint(painter: _MSXQuotaDashPainter(color)),
    );
  }
}

class _MSXQuotaDashPainter extends CustomPainter {
  const _MSXQuotaDashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dash = 2.0;
    const gap = 2.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y = size.height / 2;
    var x = 0.0;
    while (x < size.width) {
      final next = (x + dash).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, y), Offset(next, y), paint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _MSXQuotaDashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _MSXQuotaMacroSeriesPainter extends CustomPainter {
  const _MSXQuotaMacroSeriesPainter({
    required this.data,
    required this.valueColor,
    required this.changeColor,
  });

  final MSXQuotaMacroChartData data;
  final Color valueColor;
  final Color changeColor;

  @override
  void paint(Canvas canvas, Size size) {
    _series(
      canvas,
      size,
      data.leftSeries,
      data.leftMin,
      data.leftMax,
      valueColor,
    );
    _series(
      canvas,
      size,
      data.rightSeries,
      data.rightMin,
      data.rightMax,
      changeColor,
    );
  }

  /// 用刻度的最小最大值定位，最大值贴在最上一条虚线，最小值贴在最下一条。
  void _series(
    Canvas canvas,
    Size size,
    List<double> values,
    double minValue,
    double maxValue,
    Color color,
  ) {
    if (values.length < 2 || size.width <= 0 || size.height <= 0) {
      return;
    }
    final flat = maxValue == minValue;
    final span = flat ? 1.0 : maxValue - minValue;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = flat
          ? size.height / 2
          : size.height - ((values[i] - minValue) / span) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MSXQuotaMacroSeriesPainter oldDelegate) {
    return !listEquals(oldDelegate.data.leftSeries, data.leftSeries) ||
        !listEquals(oldDelegate.data.rightSeries, data.rightSeries) ||
        oldDelegate.data.leftMin != data.leftMin ||
        oldDelegate.data.leftMax != data.leftMax ||
        oldDelegate.data.rightMin != data.rightMin ||
        oldDelegate.data.rightMax != data.rightMax ||
        oldDelegate.valueColor != valueColor ||
        oldDelegate.changeColor != changeColor;
  }
}

/// 宏观数据加载中的通栏占位，高度和正式卡片一致。
class MSXQuotaMacroSkeleton extends StatelessWidget {
  const MSXQuotaMacroSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Skeletonizer(
      enabled: true,
      effect: ShimmerEffect(
        baseColor: colors.blackWhiteA8,
        highlightColor: colors.inputBackground,
        duration: const Duration(milliseconds: 1200),
      ),
      child: Container(
        height: 288,
        decoration: BoxDecoration(
          color: colors.layerCard,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

class _MSXQuotaMacroEmpty extends StatelessWidget {
  const _MSXQuotaMacroEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 288,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().layerCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        context.l10n().no_data,
        style: context.cvColors().textSecond.s14W400,
      ),
    );
  }
}

Color _trendColor(BuildContext context, double changePercent) {
  if (changePercent > 0) {
    return context.cvColors().positive;
  }
  if (changePercent < 0) {
    return context.cvColors().negative;
  }
  return context.cvColors().textFirst;
}

String _macroValueLabel(Lt l10n, MSXQuotaMacroKind kind) {
  switch (kind) {
    case MSXQuotaMacroKind.retail:
      return l10n.quota_macro_retail_value;
    case MSXQuotaMacroKind.cpi:
      return l10n.quota_macro_cpi_value;
    case MSXQuotaMacroKind.nonfarm:
      return l10n.quota_macro_nonfarm_value;
    case MSXQuotaMacroKind.pce:
      return l10n.quota_macro_pce_value;
  }
}

String _macroChangeLabel(Lt l10n, MSXQuotaMacroKind kind) {
  switch (kind) {
    case MSXQuotaMacroKind.retail:
      return l10n.quota_macro_retail_mom;
    case MSXQuotaMacroKind.cpi:
      return l10n.quota_macro_cpi_forecast;
    case MSXQuotaMacroKind.nonfarm:
      return l10n.quota_macro_nonfarm_forecast;
    case MSXQuotaMacroKind.pce:
      return l10n.quota_macro_pce_forecast;
  }
}
