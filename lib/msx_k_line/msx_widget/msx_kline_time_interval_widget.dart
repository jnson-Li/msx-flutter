import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_interval_enum.dart';
import 'package:msx/msx_k_line/msx_widget/msx_k_line_more_interval_widget.dart';
import 'package:msx/msx_widgets/msx_multi_selector_tab_widget.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXKlineTimeIntervalWidget extends ConsumerStatefulWidget {
  const MSXKlineTimeIntervalWidget({
    super.key,
    required this.marketType,
    this.isCompact = true,
    this.allIntervals,
    this.showSelectedInterval = true,
    this.showCount = 5,
    this.onEnableSelectInterval,
    this.onSelectedInterval,
    this.onSortIntervals,
    this.selectedInterval,
    this.height = 30,
  });

  /// 市场类型
  final MSXKlineMarketType marketType;

  /// UI是否紧凑
  final bool isCompact;

  /// 全部时间间隔
  final List<MSXKlineInterval>? allIntervals;

  /// 是否展示选中的时间间隔
  final bool showSelectedInterval;

  /// 默认时间间隔的显示数量，为 null 时显示全部
  final int? showCount;

  /// 选择的时间间隔
  final MSXKlineInterval? selectedInterval;

  /// 时间周期轴高度；迷你 K 线使用 24，完整 K 线保持默认 30。
  final double height;

  /// 是否允许选择时间间隔
  final ValueGetter<bool>? onEnableSelectInterval;

  /// 时间间隔选择
  final ValueChanged<MSXKlineInterval>? onSelectedInterval;

  /// 时间间隔排序
  final VoidCallback? onSortIntervals;

  @override
  ConsumerState<MSXKlineTimeIntervalWidget> createState() =>
      MSX_KlineTimeIntervalWidgetState();
}

class MSX_KlineTimeIntervalWidgetState
    extends ConsumerState<MSXKlineTimeIntervalWidget> {
  final GlobalKey _timeItemKey = GlobalKey();

  /// 是否打开更多
  bool _isMoreFilter = false;


  @override
  Widget build(BuildContext context) {
    final mKlineDataParamsWatcher = ref.watch(klineDataParamsProvider);
    MSXKlineInterval selectedInterval;
    List<MSXKlineInterval> sortIntervals;

    switch (widget.marketType) {
      case MSXKlineMarketType.onChainType:
        selectedInterval = widget.selectedInterval ?? mKlineDataParamsWatcher?.onChainSelectedInterval ??
            MSXKlineInterval.minute15;
        sortIntervals = mKlineDataParamsWatcher?.onChainSortIntervals ??
            MSXKlineInterval.onChainDefaultSortedCases();
        break;
      case MSXKlineMarketType.stock:
        selectedInterval = widget.selectedInterval ?? mKlineDataParamsWatcher?.stockSelectedInterval ??
            MSXKlineInterval.minute15;
        sortIntervals = mKlineDataParamsWatcher?.stockSortIntervals ??
            MSXKlineInterval.stockDefaultSortedCases();
        break;
      case MSXKlineMarketType.spot:
      case MSXKlineMarketType.margin:
        selectedInterval = mKlineDataParamsWatcher?.spotSelectedInterval ??
            MSXKlineInterval.minute15;
        sortIntervals = mKlineDataParamsWatcher?.spotSortIntervals ??
            MSXKlineInterval.spotDefaultSortedCases();
        break;
      default:
        selectedInterval = mKlineDataParamsWatcher?.futuresSelectedInterval ??
            MSXKlineInterval.minute15;
        sortIntervals = mKlineDataParamsWatcher?.futuresSortIntervals ??
            MSXKlineInterval.futuresDefaultSortedCases();
        break;
    }

    final allIntervals = widget.allIntervals ?? sortIntervals;

    // 显示的 interval
    List<MSXKlineInterval> defaultTimeIntervals;
    // 更多 interval
    List<MSXKlineInterval> moreIntervals;

    final showCount = widget.showCount;
    if (showCount != null) {
      defaultTimeIntervals = allIntervals.take(showCount).toList();
      moreIntervals = allIntervals.sublist(showCount);
    } else {
      defaultTimeIntervals = allIntervals;
      moreIntervals = [];
    }

    final defaultIntervalNames =
        defaultTimeIntervals.map((e) => e.l10n(context)).toList();
    bool isShowMore = defaultTimeIntervals.contains(selectedInterval);
    List<String> timeTitles;
    if (isShowMore) {
      timeTitles = [...defaultIntervalNames, context.l10n().flutter_more];
    } else {
      timeTitles = [...defaultIntervalNames, selectedInterval.l10n(context)];
    }
    if (moreIntervals.isEmpty) {
      timeTitles = defaultIntervalNames;
    }

    return SizedBox(
      key: _timeItemKey,
      height: widget.height,
      child: MSXMultiSelectorTabWidget(
        isCompact: widget.isCompact,
        normalTextStyle: context.cvColors().textThird.s12W400,
        selectedTextStyle: context.cvColors().textFirst.s12W600,
        options: timeTitles,
        builder: (context, item, index) {
          if (index == defaultTimeIntervals.length) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isShowMore
                      ? context.l10n().flutter_more
                      : _isMoreFilter
                          ? context.l10n().flutter_more
                          : selectedInterval.l10n(context),
                  style: isShowMore
                      ? _isMoreFilter
                      ? context.cvColors().textFirst.s12W600
                      : context.cvColors().textThird.s12W400
                      : context.cvColors().textFirst.s12W600,
                ),
                const SizedBox(width: 3),
                SvgPicture.asset(
                  _isMoreFilter
                      ? context.asset(MsximageAsset.assetSvgMsxIconsArrowUp, noDark: true)
                      : context.asset(MsximageAsset.assetSvgMsxIconsArrowDown,
                          noDark: true),
                  width: 8,
                  height: 4,
                  colorFilter: ColorFilter.mode(
                      isShowMore
                          ? _isMoreFilter
                              ? context.cvColors().textFirst
                              : context.cvColors().textThird
                          : context.cvColors().textFirst,
                      BlendMode.srcATop),
                ),
              ],
            );
          }
          return null;
        },
        isMulti: false,
        selectedOptions: widget.showSelectedInterval
            ? [selectedInterval.l10n(context)]
            : null,
        onSelectOptionIndexs: (items) {
          final enable = widget.onEnableSelectInterval?.call() ?? true;
          if (!enable) return;

          final index = items.first;
          if (index == defaultTimeIntervals.length) {
            setState(() {
              _isMoreFilter = true;
            });

            /// 是否是竖屏
            final isPortrait =
                MediaQuery.of(context).orientation == Orientation.portrait;

            showIntervalSelectDialog(
              context: context,
              top: _timeItemKey.globalPaintBounds?.bottom,
              selectInterval: selectedInterval,
              intervals: moreIntervals,
              crossAxisCount: isPortrait ? 4 : 6,
              childAspectRatio: isPortrait ? 3 : 4,
              onSelect: widget.onSelectedInterval,
              onSortIntervals: widget.onSortIntervals,
            ).then((value) {
              setState(() {
                _isMoreFilter = false;
              });
            });
          } else {
            final interval = defaultTimeIntervals.elementAtOrNull(index);
            if (interval != null) {
              widget.onSelectedInterval?.call(interval);
            }
          }
        },
      ),
    );
  }
}
