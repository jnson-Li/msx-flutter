import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// RWA 记录页先加载本市场币对配置，再挂载依赖精度与面值的订单列表。
class MSXFuturesHistoryConfigGate extends StatefulWidget {
  const MSXFuturesHistoryConfigGate({
    super.key,
    required this.market,
    required this.child,
    this.loadConfig,
  });

  final MSXKlineMarketType market;
  final Widget child;

  @visibleForTesting
  final Future<void> Function()? loadConfig;

  @override
  State<MSXFuturesHistoryConfigGate> createState() =>
      _MSXFuturesHistoryConfigGateState();
}

class _MSXFuturesHistoryConfigGateState
    extends State<MSXFuturesHistoryConfigGate> {
  Future<void>? _loading;

  @override
  void initState() {
    super.initState();
    _startLoading();
  }

  @override
  void didUpdateWidget(MSXFuturesHistoryConfigGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.market != widget.market) _startLoading();
  }

  // 只对 RWA 等待独立缓存，传统合约保持原有加载行为。FutureBuilder 隔离旧请求，
  // 失败时允许重试；Widget 销毁后不再触发 setState，也不在 build 中发起请求。
  void _startLoading() {
    _loading = widget.market == MSXKlineMarketType.rwaFutures ? _load() : null;
  }

  Future<void> _load() async {
    final loader = widget.loadConfig;
    if (loader != null) {
      await loader();
    } else {
      await MSXFuturesMarketDataRepository.instance.load(widget.market);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.market != MSXKlineMarketType.rwaFutures) return widget.child;
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, snapshot) {
        // 配置未准备好时不创建订单列表；失败信息仅显示本地化文案，不暴露请求数据。
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: MSXLogoLoadingIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.l10n().webview_load_fail,
                    style: context.cvColors().textFirst.s14W400),
                TextButton(
                  onPressed: () => setState(_startLoading),
                  child: Text(context.l10n().auth_retry),
                ),
              ],
            ),
          );
        }
        return widget.child;
      },
    );
  }
}

/// 配置缺失时仍保留订单标识和独立撤单入口，不用虚构面值或精度换算金额。
class MSXFuturesOrderConfigUnavailable extends StatelessWidget {
  const MSXFuturesOrderConfigUnavailable({
    super.key,
    required this.symbol,
    this.onCancel,
  });

  final String symbol;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(symbol.toUpperCase().replaceAll('_', ''),
                style: context.cvColors().textFirst.s14W600),
            const Text('--'),
            if (onCancel != null)
              TextButton(
                onPressed: onCancel,
                child: Text(context.l10n().spot_cancel_order),
              ),
          ],
        ),
      );
}
