import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

/// 交易页行情配置不可用时的顶部提示：固定 36 高度，图标与文字间距为 8。
class MSXTradeConnectionBanner extends StatelessWidget {
  const MSXTradeConnectionBanner({
    super.key,
    required this.isLoading,
    required this.onRetry,
  });

  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final warning = context.cvColors().warning;
    return Material(
      color: warning.withValues(alpha: 0.1),
      child: InkWell(
        onTap: isLoading ? null : onRetry,
        child: SizedBox(
          height: 36,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(isLoading ? Icons.hourglass_empty : Icons.info_outline,
                    size: 20, color: warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isLoading
                        ? context.l10n().k_line_data_loading
                        : context.l10n().connection_failed_try_again,
                    style: warning.s12W400,
                  ),
                ),
                if (!isLoading)
                  Icon(Icons.chevron_right, size: 20, color: warning),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 无可用行情配置时展示禁用的交易布局，不创建配置、行情订阅或下单回调。
class MSXSpotUnavailablePanel extends StatelessWidget {
  const MSXSpotUnavailablePanel({
    super.key,
    required this.height,
    this.isOrderBook = false,
    this.isRwa = false,
  });

  final double height;
  final bool isOrderBook;
  final bool isRwa;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: isOrderBook ? _book(context) : _form(context),
    );
  }

  Widget _field(BuildContext context, String label, String unit) {
    return Container(
      height: 40,
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: context.cvColors().bgSecond,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
              child: Text(label, style: context.cvColors().textThird.s12W400)),
          Text(unit, style: context.cvColors().textThird.s12W400),
        ],
      ),
    );
  }

  // 左侧保留买卖切换、价格/数量/成交额、滑杆和买入按钮的结构；控件均不可提交。
  Widget _form(BuildContext context) {
    final strings = context.l10n();
    final fallbackBaseUnit = isRwa ? '--' : 'BTC';
    return Column(
      children: [
        Container(
          height: 32,
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(children: [
            Expanded(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.cvColors().positive,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(strings.flutter_buy,
                    style: const TextStyle(color: Colors.white)),
              ),
            ),
            Expanded(
                child: Center(
                    child: Text(strings.flutter_sell,
                        style: context.cvColors().textThird.s14W500))),
          ]),
        ),
        _field(context, strings.limit_order, '⌄'),
        _field(context, strings.price, 'USDT'),
        _field(context, strings.count, fallbackBaseUnit),
        const SizedBox(height: 28, child: Slider(value: 0, onChanged: null)),
        _field(context, strings.spot_entrust_amount_title, 'USDT'),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: Text(strings.available,
                  style: context.cvColors().textThird.s12W400)),
          Text('-- USDT', style: context.cvColors().textFirst.s12W400),
        ]),
        const Spacer(),
        SizedBox(
          width: double.infinity,
          height: 40,
          child: ElevatedButton(
            onPressed: null,
            style: ElevatedButton.styleFrom(
              disabledBackgroundColor: context.cvColors().positiveA40,
              disabledForegroundColor: context.cvColors().textFirst,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('${strings.flutter_buy} $fallbackBaseUnit'),
          ),
        ),
      ],
    );
  }

  // 右侧保留价格/数量单位和买卖档位，用 -- 表示未知数据，不伪造价格或零余额。
  Widget _book(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(
                child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('${context.l10n().price}\n(USDT)',
                  textAlign: TextAlign.left,
                  style: context.cvColors().textThird.s10W400),
            )),
            Expanded(
                child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text('${context.l10n().count}\n(${isRwa ? '--' : 'BTC'})',
                  textAlign: TextAlign.right,
                  style: context.cvColors().textThird.s10W400),
            )),
          ]),
          const SizedBox(height: 8),
          for (var index = 0; index < 11; index++)
            Expanded(
              child: index == 5
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: Text('--',
                          style: context.cvColors().textFirst.s18W700))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                          Text('--',
                              style: (index < 5
                                      ? context.cvColors().negative
                                      : context.cvColors().positive)
                                  .s12W400),
                          Text('--',
                              style: context.cvColors().textThird.s12W400),
                        ]),
            ),
          _field(context, '--', '⌄'),
        ],
      ),
    );
  }
}

/// 当前委托位于 CustomScrollView.slivers 内，所有空态也必须返回 Sliver。
class MSXSpotUnavailableOrders extends StatelessWidget {
  const MSXSpotUnavailableOrders({
    super.key,
    required this.isLoading,
    required this.onRetry,
  });

  final bool isLoading;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const MSXLogoLoadingIndicator()
              else
                Icon(Icons.wifi_off,
                    size: 48, color: context.cvColors().textThird),
              const SizedBox(height: 12),
              Text(isLoading
                  ? context.l10n().k_line_data_loading
                  : context.l10n().LZ_REQUEST_ERR),
              if (!isLoading)
                TextButton(
                  onPressed: onRetry,
                  child: Text(context.l10n().webview_load_again),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
