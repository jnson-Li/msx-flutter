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
    this.indexSocketFactory,
    this.macroSource,
    this.onOpenCelebrityPage,
  });

  /// 名人持仓数据源，测试时注入；为空时请求公开接口。
  final MSXQuotaCelebritySource? celebritySource;

  /// 三大指数概览。测试时注入；为空时请求公开接口。
  final MSXQuotaIndexSource? indexSource;

  /// 三大指数行情。测试时注入；只有没注入概览时才连接真实行情。
  final MSXQuotaIndexSocket? indexSocket;

  /// 未传入 [indexSocket] 时创建行情连接。测试用来代替真实行情。
  /// 生产不传：没传概览数据源时仍建立真实行情连接，传了概览则不握手。
  final MSXQuotaIndexSocket Function(MSXQuotaIndexErrorReporter onError)?
      indexSocketFactory;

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
  StreamSubscription<MSXLanChangeNotify>? _languageSubscription;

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
    // 名人姓名等文案由服务端按请求语言返回，切换 App 语言后需重新请求，
    // 否则列表仍显示旧语言。订阅在 dispose 中取消。
    _languageSubscription = eventBus.on<MSXLanChangeNotify>().listen((_) {
      if (!mounted) {
        return;
      }
      unawaited(_celebrityController.reload());
    });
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
    _languageSubscription?.cancel();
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
            socketFactory: widget.indexSocketFactory,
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
            // 标签顺序跟枚举声明走，点第几个 Tab 就画同一组曲线。
            labels: [
              for (final kind in MSXQuotaMacroKind.values)
                _macroTabLabel(l10n, kind),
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
  const _MSXQuotaIndexSection({
    this.source,
    this.socket,
    this.socketFactory,
  });

  final MSXQuotaIndexSource? source;
  final MSXQuotaIndexSocket? socket;

  /// 没传入 [socket] 时创建行情连接。为空则按有没有概览数据源决定是否握手。
  final MSXQuotaIndexSocket Function(MSXQuotaIndexErrorReporter onError)?
      socketFactory;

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
    // 连接只在页面创建时建立。build 会反复执行，不能放在 build 里。
    // 测试可替换连接；生产没传概览数据源时才连真实行情。
    final socket = widget.socket ??
        widget.socketFactory?.call(_report) ??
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
    final color = _trendColor(context, percent);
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
    final color = _trendColor(context, rate);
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
                // 不足两个点时不留白，改画三级色平线；有走势时仍用涨跌色。
                MSXSparklineChartView(
                  data: spark,
                  color: spark.length < 2 ? colors.textThird : color,
                  size: const Size(136, 44),
                  strokeWidth: 1,
                  fillOpacity: 0.12,
                  showEndDot: true,
                  flatWhenShort: true,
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

/// 宏观数据通栏图。零售保留金额和环比两根轴。CPI、PCE 和非农只画左轴。左线固定用买入绿。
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
              valueLabel: valueLabel,
              changeLabel: changeLabel,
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

const double _msxQuotaMacroAxisGap = 8;

class _MSXQuotaMacroChart extends StatefulWidget {
  const _MSXQuotaMacroChart({
    required this.data,
    required this.axisColor,
    required this.gridColor,
    required this.valueColor,
    required this.changeColor,
    required this.valueLabel,
    required this.changeLabel,
  });

  final MSXQuotaMacroChartData data;
  final Color axisColor;
  final Color gridColor;
  final Color valueColor;
  final Color changeColor;
  final String valueLabel;
  final String changeLabel;

  @override
  State<_MSXQuotaMacroChart> createState() => _MSXQuotaMacroChartState();
}

class _MSXQuotaMacroChartState extends State<_MSXQuotaMacroChart> {
  /// 手指按住的数据点下标，为空表示没有按住。只刷新曲线浮层，不重建整张图。
  final ValueNotifier<int?> _selected = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _selected.dispose();
    super.dispose();
  }

  /// 把手指的横坐标换算成最近的数据点下标。
  /// 数据点在曲线区内等距分布，首尾贴齐左右边缘，和绘制规则一致。
  void _select(double dx, double width) {
    final count = widget.data.leftSeries.length;
    if (count == 0 || width <= 0) {
      return;
    }
    final index =
        count == 1 ? 0 : (dx / width * (count - 1)).round().clamp(0, count - 1);
    if (_selected.value != index) {
      _selected.value = index;
    }
  }

  void _clear() {
    _selected.value = null;
  }

  /// 按住时的弹窗：日期加每条有数据的线的数值。
  Widget _tooltip(int index) {
    final data = widget.data;
    if (index >= data.tips.length) {
      return const SizedBox.shrink();
    }
    final tip = data.tips[index];
    const textColor = Color(0xFF6B7078);
    const textStyle = TextStyle(
      color: textColor,
      fontSize: 14,
      height: 1.3,
      fontWeight: FontWeight.w400,
    );
    Widget row(Color color, String label, String value) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text('$label: $value', style: textStyle),
          ],
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tip.date, style: textStyle),
            if (tip.left != null)
              row(widget.valueColor, widget.valueLabel, tip.left!),
            if (tip.right != null)
              row(widget.changeColor, widget.changeLabel, tip.right!),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final axisColor = widget.axisColor;
    final gridColor = widget.gridColor;
    final valueColor = widget.valueColor;
    final changeColor = widget.changeColor;
    final lineColor = context.cvColors().textFirst;
    final style = axisColor.s12W400;
    final showRightAxis = data.rightTicks.isNotEmpty;
    // 刻度按文字宽度贴着折线：左轴靠右，右轴靠左，中间只留 8。
    final chart = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _tickColumn(
          data.leftTicks,
          style,
          CrossAxisAlignment.end,
        ),
        const SizedBox(width: _msxQuotaMacroAxisGap),
        Expanded(
          child: Column(
            children: [
              SizedBox(
                height: 184,
                // 曲线区：手指按下、左右滑动时选中最近的数据点并显示弹窗，
                // 抬起或取消时隐藏。Listener 不参与手势竞技，不影响页面纵向滚动。
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    return Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (e) => _select(e.localPosition.dx, width),
                      onPointerMove: (e) => _select(e.localPosition.dx, width),
                      onPointerUp: (_) => _clear(),
                      onPointerCancel: (_) => _clear(),
                      child: Stack(
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (final _ in data.leftTicks)
                                SizedBox(
                                  height: 16,
                                  child: Align(
                                    alignment: Alignment.center,
                                    child: _MSXQuotaDash(color: gridColor),
                                  ),
                                ),
                            ],
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 8,
                            bottom: 8,
                            child: ValueListenableBuilder<int?>(
                              valueListenable: _selected,
                              builder: (context, selected, _) {
                                return CustomPaint(
                                  painter: _MSXQuotaMacroSeriesPainter(
                                    data: data,
                                    valueColor: valueColor,
                                    changeColor: changeColor,
                                    lineColor: lineColor,
                                    selected: selected,
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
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
          ),
        ),
        if (showRightAxis) ...[
          const SizedBox(width: _msxQuotaMacroAxisGap),
          _tickColumn(
            data.rightTicks,
            style,
            CrossAxisAlignment.start,
          ),
        ],
      ],
    );
    // 弹窗铺在整张图（含左右纵轴）之上，宽度不受曲线区限制；
    // 放在与手指相反的一侧，避免挡住正在查看的点。
    return Stack(
      clipBehavior: Clip.none,
      children: [
        chart,
        Positioned.fill(
          child: IgnorePointer(
            child: ValueListenableBuilder<int?>(
              valueListenable: _selected,
              builder: (context, selected, _) {
                if (selected == null) {
                  return const SizedBox.shrink();
                }
                final half = data.leftSeries.length / 2;
                return Align(
                  alignment: selected >= half
                      ? Alignment.topLeft
                      : Alignment.topRight,
                  child: _tooltip(selected),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// 纵轴文字列。高度和折线区一致，短标签靠着图，不预留固定空列。
Widget _tickColumn(
  List<String> ticks,
  TextStyle style,
  CrossAxisAlignment alignment,
) {
  return SizedBox(
    height: 184,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: alignment,
      children: [
        for (final tick in ticks)
          SizedBox(
            height: 16,
            child: Text(tick, maxLines: 1, softWrap: false, style: style),
          ),
      ],
    ),
  );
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
    required this.lineColor,
    this.selected,
  });

  final MSXQuotaMacroChartData data;
  final Color valueColor;
  final Color changeColor;

  /// 选中点的竖向虚线颜色。
  final Color lineColor;

  /// 按住的数据点下标，为空不画指示线。
  final int? selected;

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
    _selection(canvas, size);
  }

  /// 按住时的指示：贯穿曲线区的竖向虚线，加每条线在该点的圆点。
  void _selection(Canvas canvas, Size size) {
    final index = selected;
    final count = data.leftSeries.length;
    if (index == null || index < 0 || index >= count || size.width <= 0) {
      return;
    }
    final x = count == 1 ? size.width / 2 : size.width * index / (count - 1);
    // 虚线上下各延伸 8，与外层网格的留白对齐。
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1;
    var y = -8.0;
    while (y < size.height + 8) {
      canvas.drawLine(
        Offset(x, y),
        Offset(x, (y + 3).clamp(-8.0, size.height + 8)),
        linePaint,
      );
      y += 6;
    }
    _dot(canvas, size, x, data.leftSeries[index], data.leftMin, data.leftMax,
        valueColor);
    _dot(canvas, size, x, data.rightSeries[index], data.rightMin,
        data.rightMax, changeColor);
  }

  void _dot(
    Canvas canvas,
    Size size,
    double x,
    double value,
    double minValue,
    double maxValue,
    Color color,
  ) {
    // 无数据的点（NaN）不画圆点。
    if (value.isNaN) {
      return;
    }
    final flat = maxValue == minValue;
    final y = flat
        ? size.height / 2
        : size.height - ((value - minValue) / (maxValue - minValue)) * size.height;
    canvas.drawCircle(Offset(x, y), 3.5, Paint()..color = color);
  }

  /// 用均匀刻度的上下界定位。最上一条虚线是最大刻度，最下一条是最小刻度。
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
    // NaN 表示该点无数据（如 PCE 为 0），按它把折线切成多段，
    // 每段单独画平滑曲线，避免曲线被拉到缺失位置。
    var segment = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      if (values[i].isNaN) {
        _smoothSegment(path, segment);
        segment = <Offset>[];
        continue;
      }
      final x = size.width * i / (values.length - 1);
      final y = flat
          ? size.height / 2
          : size.height - ((values[i] - minValue) / span) * size.height;
      segment.add(Offset(x, y));
    }
    _smoothSegment(path, segment);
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

  /// 把一段连续的点连成平滑曲线（单调三次插值）。
  /// 斜率按相邻割线计算并限幅，曲线不会冲出相邻点的高低范围，
  /// 因此不会越过最上、最下的刻度线。
  void _smoothSegment(Path path, List<Offset> points) {
    if (points.isEmpty) {
      return;
    }
    path.moveTo(points.first.dx, points.first.dy);
    if (points.length == 1) {
      return;
    }
    final count = points.length;
    final secants = <double>[
      for (var i = 0; i < count - 1; i++)
        (points[i + 1].dy - points[i].dy) /
            (points[i + 1].dx - points[i].dx),
    ];
    // 每个点的切线斜率：两侧割线同号取调和平均，异号（极值点）取 0。
    final tangents = List<double>.filled(count, 0);
    tangents[0] = secants.first;
    tangents[count - 1] = secants.last;
    for (var i = 1; i < count - 1; i++) {
      final a = secants[i - 1];
      final b = secants[i];
      if (a * b <= 0) {
        tangents[i] = 0;
      } else {
        tangents[i] = 2 * a * b / (a + b);
      }
    }
    for (var i = 0; i < count - 1; i++) {
      final dx = points[i + 1].dx - points[i].dx;
      path.cubicTo(
        points[i].dx + dx / 3,
        points[i].dy + tangents[i] * dx / 3,
        points[i + 1].dx - dx / 3,
        points[i + 1].dy - tangents[i + 1] * dx / 3,
        points[i + 1].dx,
        points[i + 1].dy,
      );
    }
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
        oldDelegate.changeColor != changeColor ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.selected != selected;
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

Color _trendColor(BuildContext context, Decimal? change) {
  // 用 Decimal 比较符号，不转 double：极小的非零值转 double 会下溢成 0，颜色就丢了。
  final sign = change?.compareTo(Decimal.zero) ?? 0;
  if (sign > 0) {
    return context.cvColors().positive;
  }
  if (sign < 0) {
    return context.cvColors().negative;
  }
  return context.cvColors().textFirst;
}

/// 宏观 Tab 文案。顺序由 [MSXQuotaMacroKind] 决定，不在这里另排。
String _macroTabLabel(Lt l10n, MSXQuotaMacroKind kind) {
  switch (kind) {
    case MSXQuotaMacroKind.cpi:
      return l10n.quota_macro_cpi;
    case MSXQuotaMacroKind.nonfarm:
      return l10n.quota_macro_nonfarm;
    case MSXQuotaMacroKind.pce:
      return l10n.quota_macro_pce;
    case MSXQuotaMacroKind.retail:
      return l10n.quota_macro_retail;
  }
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
