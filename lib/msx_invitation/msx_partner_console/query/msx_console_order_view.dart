import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_file_share.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_bar.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_page.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_views.dart';

/// 数据查询 · 合约订单 / 现货订单：UID 搜索、时间、筛选面板（UID、交易类型、交易对、日期）。
///
/// 合约订单的数量为后端原始「张」数，表头标注单位，不做面值换算。
class MSXConsoleOrderView extends StatefulWidget {
  const MSXConsoleOrderView({
    super.key,
    required this.market,
    this.keywordSource,
    this.create,
  });

  final MSXOrderMarket market;

  /// 例如直属直客「查看订单」带入的 UID
  final MSXConsoleKeywordSource? keywordSource;
  final MSXConsoleOrderController Function(String initialKeyword)? create;

  static const uidBoxKey = Key('partner_console_order_uid');
  static const symbolBoxKey = Key('partner_console_order_symbol');

  @override
  State<MSXConsoleOrderView> createState() => _MSXConsoleOrderViewState();
}

class _MSXConsoleOrderViewState extends State<MSXConsoleOrderView> {
  static final DateFormat _timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  late final String _initialKeyword = widget.keywordSource?.takeKeyword() ?? '';
  MSXConsoleOrderController? _controller;
  void Function()? _cancelListen;

  @override
  void initState() {
    super.initState();
    // 页面已存在时再次从其他页跳转过来，替换关键词并重新查询
    _cancelListen = widget.keywordSource?.listen(() {
      final keyword = widget.keywordSource?.takeKeyword();
      if (keyword != null && mounted) {
        _controller?.applyKeyword(keyword);
      }
    });
  }

  @override
  void dispose() {
    _cancelListen?.call();
    super.dispose();
  }

  Future<void> _openFilter(MSXConsoleOrderController controller) async {
    final l10n = context.l10n();
    final users = await controller.users('');
    final symbols = await controller.symbols();
    if (!mounted) {
      return;
    }
    final names = {for (final u in users) u.uid: u.display};
    final title = widget.market == MSXOrderMarket.contract
        ? l10n.partner_console_contract_order_filter_title
        : l10n.partner_console_spot_order_filter_title;
    final next = await showMSXConsoleFilterSheet<MSXOrderFilter>(
      context,
      title: title,
      initial: controller.filter.value,
      defaultValue: const MSXOrderFilter(),
      builder: (context, value, onChanged) => Column(
        children: [
          MSXConsoleFilterField(
            label: 'UID',
            child: MSXConsoleFilterSelectBox(
              key: MSXConsoleOrderView.uidBoxKey,
              text: value.keyword.isEmpty
                  ? null
                  : names[value.keyword] ?? value.keyword,
              hint: l10n.partner_console_uid_partner_hint,
              onTap: () async {
                final uid = await pickConsoleQueryUser(
                  context,
                  title: l10n.partner_console_select_user,
                  users: users,
                  selectedUid: value.keyword,
                );
                if (uid != null) {
                  onChanged(value.copyWith(keyword: uid));
                }
              },
            ),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_symbol,
            child: MSXConsoleFilterSelectBox(
              key: MSXConsoleOrderView.symbolBoxKey,
              text: value.symbol,
              hint: l10n.all,
              onTap: () async {
                final id = await showMSXConsoleSelectSheet(
                  context,
                  title: l10n.partner_console_symbol,
                  searchHint: l10n.partner_console_search_symbol_hint,
                  selectedId: value.symbol ?? '',
                  defaultId: '',
                  options: [
                    MSXConsoleOption(id: '', label: l10n.all),
                    for (final symbol in symbols)
                      MSXConsoleOption(id: symbol, label: symbol),
                  ],
                );
                if (id != null) {
                  onChanged(
                      value.copyWith(symbol: () => id.isEmpty ? null : id));
                }
              },
            ),
          ),
          MSXConsoleRangeFields(
            range: value.range,
            onChanged: (range) => onChanged(value.copyWith(range: range)),
          ),
        ],
      ),
    );
    if (next != null) {
      controller.applyFilter(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    final isContract = widget.market == MSXOrderMarket.contract;
    return MSXConsoleControllerScope<MSXConsoleOrderController>(
      create: () {
        final controller = widget.create?.call(_initialKeyword) ??
            MSXConsoleOrderController(
              market: widget.market,
              initialKeyword: _initialKeyword,
            );
        _controller = controller;
        return controller;
      },
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        filterBar: Obx(() {
          final filter = controller.filter.value;
          return MSXConsoleFilterBar(
            searchHint: l10n.partner_console_uid_partner_hint,
            keyword: filter.keyword,
            onSearch: (keyword) =>
                controller.applyFilter(filter.copyWith(keyword: keyword)),
            timeLabel: filter.range.label(l10n),
            onTimeTap: () async {
              final range =
                  await pickMSXConsoleDateRange(context, current: filter.range);
              if (range != null) {
                controller.applyFilter(
                  controller.filter.value.copyWith(range: range),
                );
              }
            },
            onReset: controller.resetFilter,
            onFilter: () => _openFilter(controller),
          );
        }),
        // 导出：与 Web 一致必须先指定 UID，未指定时提示输入 UID，不发起请求
        exportButton: MSXConsoleExportButton(
          exporter: controller.exporter,
          beforeExport: () async {
            if (controller.canExportOrders) {
              return true;
            }
            XCMToast.error(l10n.partner_console_uid_hint);
            return false;
          },
          task: () => MSXConsoleFileShare.downloadAndShare(
            context,
            download: controller.exportOrders,
            title: isContract
                ? l10n.partner_console_tab_contract_order
                : l10n.partner_console_tab_spot_order,
          ),
        ),
        table: MSXConsoleListTable<MSXOrderRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: [
            MSXConsoleTableColumn(
              title: l10n.partner_console_order_id,
              width: 120,
              text: (r) => r.orderId,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_trade_id,
              width: 112,
              text: (r) => r.tradeId,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_symbol,
              width: 112,
              text: (r) => r.symbol,
            ),
            // 合约订单的交易类型：Web 端目前只有永续合约
            if (isContract)
              MSXConsoleTableColumn(
                title: l10n.partner_console_trade_type,
                width: 120,
                text: (r) => l10n.partner_console_perpetual,
              ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_direction,
              width: 88,
              builder: (context, r) {
                final buySide = r.side == MSXOrderSide.openLong ||
                    r.side == MSXOrderSide.closeShort ||
                    r.side == MSXOrderSide.buy;
                return Text(
                  r.side.label(l10n),
                  style: (buySide ? colors.tradeBuy : colors.tradeSell)
                      .s14W400
                      .copyWith(height: 1.3),
                );
              },
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_price,
              width: 112,
              // 与 Web 一致：成交价按接口原值，数量最多 4 位小数截断，合约张数同样保留小数
              text: (r) => MSXConsoleFormat.plain(r.price),
            ),
            MSXConsoleTableColumn(
              title: isContract
                  ? l10n.partner_console_quantity_contracts
                  : l10n.partner_console_quantity,
              width: 112,
              text: (r) => MSXConsoleFormat.truncated(r.quantity, 4),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_fee_coin,
              width: 104,
              text: (r) =>
                  r.feeCoin.isEmpty ? MSXConsoleFormat.placeholder : r.feeCoin,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_fee_amount,
              width: 120,
              text: (r) => MSXConsoleFormat.truncated(r.fee, 8),
            ),
            // 合约订单返佣：命中风控时与 Web 一致展示 0 并附说明
            if (isContract)
              MSXConsoleTableColumn(
                title: l10n.partner_console_rebate_amount_usdt,
                width: 140,
                builder: (context, r) => r.isRisk
                    ? Row(
                        children: [
                          Text(
                            '0',
                            style:
                                colors.textFirst.s14W400.copyWith(height: 1.3),
                          ),
                          MSXConsoleInfoIcon(
                            title: l10n.partner_console_rebate_amount_usdt,
                            content: l10n.partner_console_risk_tip,
                          ),
                        ],
                      )
                    : Text(
                        MSXConsoleFormat.truncated(r.rebate, 8),
                        style: colors.textFirst.s14W400.copyWith(height: 1.3),
                      ),
              ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_trade_time,
              width: 184,
              text: (r) => _timeFormat.format(r.time),
            ),
            MSXConsoleTableColumn(title: 'UID', width: 132, text: (r) => r.uid),
          ],
        ),
      ),
    );
  }
}
