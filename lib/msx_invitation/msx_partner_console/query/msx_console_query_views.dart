import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_file_share.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_bar.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_page.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_list_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';
import 'package:msx/msx_widgets/msx_button.dart';

final DateFormat _timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

/// 弹出用户选择浮层（可搜索），返回选中的 UID；选「全部」或重置后确定返回空字符串，关闭返回 null。
///
/// [includeAll] 为 false 时不展示「全部」，重置只清空当前选择。
Future<String?> pickConsoleQueryUser(
  BuildContext context, {
  required String title,
  required List<MSXQueryUser> users,
  String? selectedUid,
  bool includeAll = true,
}) {
  final l10n = context.l10n();
  return showMSXConsoleSelectSheet(
    context,
    title: title,
    searchHint: l10n.partner_console_uid_partner_hint,
    selectedId: selectedUid ?? '',
    defaultId: '',
    options: [
      if (includeAll) MSXConsoleOption(id: '', label: l10n.all),
      for (final user in users)
        MSXConsoleOption(id: user.uid, label: user.display),
    ],
  );
}

/// 数据查询 · 合约持仓：点搜索框选择用户，点「搜索」查询该用户持仓。
class MSXConsolePositionView extends StatelessWidget {
  const MSXConsolePositionView({super.key, this.create});

  final MSXConsolePositionController Function()? create;

  static const userFieldKey = Key('partner_console_position_user');
  static const searchKey = Key('partner_console_position_search');

  Future<void> _pickUser(
    BuildContext context,
    MSXConsolePositionController controller,
  ) async {
    final l10n = context.l10n();
    final users = await controller.users('');
    if (!context.mounted) {
      return;
    }
    // 与 Web 一致：持仓必须选定一个 UID 查询，不提供「全部」
    final uid = await pickConsoleQueryUser(
      context,
      title: l10n.partner_console_select_user,
      users: users,
      selectedUid: controller.pendingUser.value?.uid,
      includeAll: false,
    );
    if (uid == null) {
      return;
    }
    controller.pendingUser.value =
        uid.isEmpty ? null : users.firstWhere((u) => u.uid == uid);
  }

  /// 盈亏：与 Web 一致按 thousandSeparator 规则展示，正数涨色、负数跌色。
  static Widget _pnlText(BuildContext context, String raw) {
    final colors = context.cvColors();
    final value = Decimal.tryParse(raw.trim());
    final color = value == null || value == Decimal.zero
        ? colors.textFirst
        : (value > Decimal.zero ? colors.tradeBuy : colors.tradeSell);
    return Text(
      MSXConsoleFormat.withUnit(MSXConsoleFormat.separated(raw), 'USDT'),
      style: color.s14W400.copyWith(height: 1.3),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    String usdt(String raw) =>
        MSXConsoleFormat.withUnit(MSXConsoleFormat.separated(raw), 'USDT');
    return MSXConsoleControllerScope<MSXConsolePositionController>(
      create: create ?? MSXConsolePositionController.new,
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        filterBar: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: MSXUIConstants.spacing16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 只读的搜索样式入口：点击打开选择用户浮层
              GestureDetector(
                key: userFieldKey,
                behavior: HitTestBehavior.opaque,
                onTap: () => _pickUser(context, controller),
                child: Container(
                  height: MSXUIConstants.px_40,
                  padding: const EdgeInsets.symmetric(
                    horizontal: MSXUIConstants.spacing12,
                  ),
                  decoration: BoxDecoration(
                    color: colors.bgInput,
                    borderRadius:
                        BorderRadius.circular(MSXUIConstants.radius999),
                  ),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        MSXConsoleSearchField.searchIcon,
                        width: MSXUIConstants.px_20,
                        height: MSXUIConstants.px_20,
                        theme: SvgTheme(currentColor: colors.textThird),
                      ),
                      const SizedBox(width: MSXUIConstants.spacing6),
                      Expanded(
                        child: Obx(() {
                          final user = controller.pendingUser.value;
                          return Text(
                            user?.display ??
                                l10n.partner_console_uid_partner_hint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: (user == null
                                    ? colors.textThird
                                    : colors.textFirst)
                                .s14W400
                                .copyWith(height: 1.3),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: MSXUIConstants.spacing16),
              KeyedSubtree(
                key: searchKey,
                child: MSXGeneralButton(
                  label: l10n.jc_search,
                  size: MSXGeneralButtonSize.s40,
                  expanded: true,
                  onTap: controller.search,
                ),
              ),
            ],
          ),
        ),
        table: MSXConsoleListTable<MSXPositionRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: [
            MSXConsoleTableColumn(
              title: 'UID',
              width: 132,
              text: (row) => row.uid,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_contract_name,
              width: 112,
              text: (row) => row.symbol,
            ),
            // 类型：全仓 / 逐仓 + 多空方向，与 Web「全仓(多)」一致
            MSXConsoleTableColumn(
              title: l10n.partner_console_type,
              width: 112,
              builder: (context, row) => Text(
                '${row.isCross ? l10n.partner_console_crossed : l10n.partner_console_isolated}'
                '(${row.isLong ? l10n.partner_console_long : l10n.partner_console_short})',
                style: (row.isLong ? colors.tradeBuy : colors.tradeSell)
                    .s14W400
                    .copyWith(height: 1.3),
              ),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_entry_price,
              width: 120,
              text: (row) => MSXConsoleFormat.separated(row.entryPrice),
            ),
            // 持仓量 / 可平量均为后端原始张数，按 thousandSeparator 规则展示不截断小数
            MSXConsoleTableColumn(
              title: l10n.partner_console_position_size_close,
              width: 160,
              text: (row) => '${MSXConsoleFormat.separated(row.contracts)} / '
                  '${MSXConsoleFormat.separated(row.closable)}',
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_position_value,
              width: 132,
              text: (row) => usdt(row.value),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_leverage,
              width: 80,
              text: (row) => '${row.leverage}x',
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_mark_price,
              width: 120,
              text: (row) => MSXConsoleFormat.separated(row.markPrice),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_margin,
              width: 132,
              text: (row) => usdt(row.margin),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_total_position,
              width: 120,
              text: (row) => MSXConsoleFormat.separated(row.totalPosition),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_liquidation_price,
              width: 132,
              text: (row) => MSXConsoleFormat.separated(row.liquidationPrice),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_bankruptcy_price,
              width: 132,
              text: (row) => MSXConsoleFormat.separated(row.bankruptcyPrice),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_unrealized_pnl,
              width: 132,
              builder: (context, row) => _pnlText(context, row.unrealizedPnl),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_realized_pnl,
              width: 132,
              builder: (context, row) => _pnlText(context, row.realizedPnl),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_pnl,
              width: 132,
              builder: (context, row) => _pnlText(context, row.pnl),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_update_time,
              width: 160,
              text: (row) => row.updatedAt == null
                  ? MSXConsoleFormat.placeholder
                  : _timeFormat.format(row.updatedAt!),
            ),
          ],
        ),
      ),
    );
  }
}

/// 数据查询 · 充提查询：UID / 昵称搜索、时间、筛选面板，汇总卡片 + 记录表格。
class MSXConsoleTransferView extends StatelessWidget {
  const MSXConsoleTransferView({super.key, this.create});

  final MSXConsoleTransferController Function()? create;

  static const summaryKey = Key('partner_console_transfer_summary');
  static const typeBoxKey = Key('partner_console_transfer_type');

  Future<void> _openFilter(
    BuildContext context,
    MSXConsoleTransferController controller,
  ) async {
    final l10n = context.l10n();
    final next = await showMSXConsoleFilterSheet<MSXTransferFilter>(
      context,
      title: l10n.partner_console_transfer_filter_title,
      initial: controller.filter.value,
      defaultValue: const MSXTransferFilter(),
      builder: (context, value, onChanged) => Column(
        children: [
          MSXConsoleFilterField(
            label: 'UID',
            child: MSXConsoleFilterInput(
              hint: l10n.partner_console_uid_hint,
              value: value.uid,
              onChanged: (uid) => onChanged(value.copyWith(uid: uid.trim())),
            ),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_operation_type,
            child: MSXConsoleFilterSelectBox(
              key: typeBoxKey,
              text: MSXTransferLabels.operationOf(l10n, value.opType),
              hint: l10n.all,
              onTap: () async {
                // 与 Web operateList 一致：全部 + 7 种操作类型，按 opType 原值提交
                final id = await showMSXConsoleSelectSheet(
                  context,
                  title: l10n.partner_console_operation_type,
                  selectedId: value.opType?.toString() ?? '',
                  defaultId: '',
                  options: [
                    MSXConsoleOption(id: '', label: l10n.all),
                    for (final opType in MSXTransferLabels.opTypes)
                      MSXConsoleOption(
                        id: '$opType',
                        label: MSXTransferLabels.operationOf(l10n, opType)!,
                      ),
                  ],
                );
                if (id != null) {
                  onChanged(value.copyWith(opType: () => int.tryParse(id)));
                }
              },
            ),
          ),
          MSXConsoleRangeFields(
            range: value.range,
            onChanged: (range) => onChanged(value.copyWith(range: range)),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_nickname,
            child: MSXConsoleFilterInput(
              hint: l10n.partner_console_nickname_hint,
              value: value.nickname,
              onChanged: (name) =>
                  onChanged(value.copyWith(nickname: name.trim())),
            ),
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
    return MSXConsoleControllerScope<MSXConsoleTransferController>(
      create: create ?? MSXConsoleTransferController.new,
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        filterBar: Column(
          children: [
            Obx(() {
              final filter = controller.filter.value;
              return MSXConsoleFilterBar(
                searchHint: l10n.partner_console_uid_nickname_hint,
                keyword: filter.keyword,
                onSearch: (keyword) =>
                    controller.applyFilter(filter.copyWith(keyword: keyword)),
                timeLabel: filter.range.label(l10n),
                onTimeTap: () async {
                  final range = await pickMSXConsoleDateRange(
                    context,
                    current: filter.range,
                  );
                  if (range != null) {
                    controller.applyFilter(
                      controller.filter.value.copyWith(range: range),
                    );
                  }
                },
                onReset: controller.resetFilter,
                onFilter: () => _openFilter(context, controller),
              );
            }),
            const SizedBox(height: MSXUIConstants.spacing16),
            // 充提汇总：跟随当前筛选条件，与 Web 一致按接口原值展示
            MSXConsoleSectionCard(
              key: summaryKey,
              child: Obx(() {
                final summary = controller.summary.value;
                return MSXConsoleTwoColumnGrid(
                  children: [
                    MSXConsoleMetricCard(
                      label: l10n.partner_console_total_deposit,
                      value: MSXConsoleFormat.plain(summary?.deposit),
                      tip: l10n.partner_console_tip_total_deposit,
                    ),
                    MSXConsoleMetricCard(
                      label: l10n.partner_console_total_withdraw,
                      value: MSXConsoleFormat.plain(summary?.withdraw),
                      tip: l10n.partner_console_tip_total_withdraw,
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
        table: MSXConsoleListTable<MSXTransferRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: [
            MSXConsoleTableColumn(title: 'UID', width: 132, text: (r) => r.uid),
            MSXConsoleTableColumn(
              title: l10n.partner_console_nickname,
              width: 104,
              text: (r) => r.nickname,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_user_type,
              width: 96,
              text: (r) => r.userType.isEmpty
                  ? MSXConsoleFormat.placeholder
                  : r.userType,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_operation_type,
              width: 104,
              text: (r) => MSXTransferLabels.operation(l10n, r),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_coin,
              width: 88,
              text: (r) => r.coin,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_amount,
              width: 120,
              text: (r) => MSXConsoleFormat.plain(r.amount),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_time,
              width: 184,
              text: (r) => _timeFormat.format(r.time),
              tip: l10n.partner_console_tip_utc_time(msxConsoleUtcHourLabel()),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_type,
              width: 132,
              text: (r) => MSXTransferLabels.category(l10n, r),
            ),
          ],
        ),
      ),
    );
  }
}

/// 数据查询 · 资产查询：筛选条左侧为「用户类型」下拉，筛选面板含 UID、昵称、上级合伙人。
class MSXConsoleAssetView extends StatelessWidget {
  const MSXConsoleAssetView({super.key, this.create});

  final MSXConsoleAssetController Function()? create;

  static const parentBoxKey = Key('partner_console_asset_parent');

  Future<void> _pickUserType(
    BuildContext context,
    MSXQueryUserType? current, {
    required ValueChanged<MSXQueryUserType?> onPicked,
  }) async {
    final l10n = context.l10n();
    final id = await showMSXConsoleSelectSheet(
      context,
      title: l10n.partner_console_user_type,
      selectedId: current?.name ?? '',
      defaultId: '',
      options: [
        MSXConsoleOption(id: '', label: l10n.partner_console_all_users),
        for (final type in MSXQueryUserType.values)
          MSXConsoleOption(id: type.name, label: type.label(l10n)),
      ],
    );
    if (id != null) {
      onPicked(id.isEmpty ? null : MSXQueryUserType.values.byName(id));
    }
  }

  Future<void> _openFilter(
    BuildContext context,
    MSXConsoleAssetController controller,
  ) async {
    final l10n = context.l10n();
    // 与 Web 一致：上级合伙人选项不包含自己
    final users = (await controller.users('')).where((u) => !u.isSelf).toList();
    if (!context.mounted) {
      return;
    }
    final names = {for (final u in users) u.uid: u.display};
    final next = await showMSXConsoleFilterSheet<MSXAssetFilter>(
      context,
      title: l10n.partner_console_asset_filter_title,
      initial: controller.filter.value,
      defaultValue: const MSXAssetFilter(),
      builder: (context, value, onChanged) => Column(
        children: [
          MSXConsoleFilterField(
            label: 'UID',
            child: MSXConsoleFilterInput(
              hint: l10n.partner_console_uid_hint,
              value: value.uid,
              onChanged: (uid) => onChanged(value.copyWith(uid: uid.trim())),
            ),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_nickname,
            child: MSXConsoleFilterInput(
              hint: l10n.partner_console_nickname_hint,
              value: value.nickname,
              onChanged: (name) =>
                  onChanged(value.copyWith(nickname: name.trim())),
            ),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_parent_partner,
            child: MSXConsoleFilterSelectBox(
              key: parentBoxKey,
              text: value.parentUid == null ? null : names[value.parentUid],
              hint: l10n.partner_console_uid_partner_hint,
              onTap: () async {
                final uid = await pickConsoleQueryUser(
                  context,
                  title: l10n.partner_console_parent_partner,
                  users: users,
                  selectedUid: value.parentUid,
                );
                if (uid != null) {
                  onChanged(
                    value.copyWith(parentUid: () => uid.isEmpty ? null : uid),
                  );
                }
              },
            ),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_user_type,
            child: MSXConsoleFilterSelectBox(
              text: value.userType?.label(l10n),
              hint: l10n.all,
              onTap: () => _pickUserType(
                context,
                value.userType,
                onPicked: (type) =>
                    onChanged(value.copyWith(userType: () => type)),
              ),
            ),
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
    // 与 Web 资产查询一致：最多 4 位小数，截断不补零
    String usdt(String raw) => MSXConsoleFormat.truncated(raw, 4);
    return MSXConsoleControllerScope<MSXConsoleAssetController>(
      create: create ?? MSXConsoleAssetController.new,
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        filterBar: Obx(() {
          final filter = controller.filter.value;
          return MSXConsoleFilterBar(
            searchHint: l10n.partner_console_uid_nickname_hint,
            keyword: filter.keyword,
            onSearch: (keyword) =>
                controller.applyFilter(filter.copyWith(keyword: keyword)),
            timeLabel:
                filter.userType?.label(l10n) ?? l10n.partner_console_all_users,
            onTimeTap: () => _pickUserType(
              context,
              filter.userType,
              onPicked: (type) => controller.applyFilter(
                controller.filter.value.copyWith(userType: () => type),
              ),
            ),
            onReset: controller.resetFilter,
            onFilter: () => _openFilter(context, controller),
          );
        }),
        // 导出：与 Web 一致先二次确认（仅导出当前分页最多 100 条），再下载 xlsx 并分享
        exportButton: MSXConsoleExportButton(
          exporter: controller.exporter,
          beforeExport: () => showMSXConsoleConfirmSheet(
            context,
            title: l10n.tips,
            content: l10n.partner_console_export_asset_confirm,
            confirmLabel: l10n.confirm,
          ),
          task: () => MSXConsoleFileShare.downloadAndShare(
            context,
            download: controller.exportAssets,
            title: l10n.partner_console_tab_asset,
          ),
        ),
        table: MSXConsoleListTable<MSXAssetRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: [
            MSXConsoleTableColumn(title: 'UID', width: 132, text: (r) => r.uid),
            MSXConsoleTableColumn(
              title: l10n.partner_console_nickname,
              width: 104,
              text: (r) => r.nickname,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_total_asset,
              width: 132,
              text: (r) => usdt(r.total),
              tip: l10n.partner_console_tip_total_asset,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_spot_asset,
              width: 132,
              text: (r) => usdt(r.spot),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_futures_asset,
              width: 132,
              text: (r) => usdt(r.futures),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_wealth_account,
              width: 132,
              text: (r) => usdt(r.wealth),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_user_type,
              width: 96,
              // 优先展示接口下发的用户类型描述，与 Web 一致
              text: (r) => r.userTypeLabel.isNotEmpty
                  ? r.userTypeLabel
                  : r.userType.label(l10n),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_parent_partner,
              width: 184,
              text: (r) => r.parentPartner,
            ),
          ],
        ),
      ),
    );
  }
}
