import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range_sheet.dart';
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
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_cells.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_export_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_sheets.dart';

/// 我的表现 · 合伙人：顶部分段切换「合伙人 / 合伙人直客」，两个列表各自保留筛选和滚动状态。
class MSXConsolePartnerView extends StatefulWidget {
  const MSXConsolePartnerView({
    super.key,
    this.onViewOrders,
    this.createPartner,
    this.createClient,
  });

  /// 合伙人直客「查看订单」：跳转到数据查询 · 合约订单并预填 UID
  final ValueChanged<String>? onViewOrders;
  final MSXConsolePartnerController Function()? createPartner;
  final MSXConsolePartnerClientController Function()? createClient;

  @override
  State<MSXConsolePartnerView> createState() => _MSXConsolePartnerViewState();
}

class _MSXConsolePartnerViewState extends State<MSXConsolePartnerView> {
  static const partnerClientTipKey = Key('partner_console_partner_client_tip');

  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    // 「合伙人直客」分段文字右侧紧跟说明图标，与 Web 页签说明一致
    final header = MSXConsoleSegmented(
      labels: [
        l10n.partner_console_tab_partner,
        l10n.partner_console_partner_clients,
      ],
      selectedIndex: _segment,
      onChanged: (index) => setState(() => _segment = index),
      suffixes: {
        1: MSXConsoleInfoIcon(
          key: partnerClientTipKey,
          title: l10n.partner_console_partner_clients,
          content: l10n.partner_console_tip_partner_client,
        ),
      },
    );
    return IndexedStack(
      index: _segment,
      sizing: StackFit.expand,
      children: [
        _PartnerList(header: header, create: widget.createPartner),
        _PartnerClientList(
          header: header,
          onViewOrders: widget.onViewOrders ?? (_) {},
          create: widget.createClient,
        ),
      ],
    );
  }
}

/// 合伙人列表：名称 / UID 关键词、时间、筛选面板（名称、UID、代理级别）和导出。
class _PartnerList extends StatelessWidget {
  const _PartnerList({required this.header, this.create});

  final Widget header;
  final MSXConsolePartnerController Function()? create;

  static String _level(int level) => 'Lv.$level';

  /// 修改合伙人：预填名称和当前比例，新比例不能低于当前比例
  Future<void> _edit(
    BuildContext context,
    MSXConsolePartnerController controller,
    MSXPartnerRow row,
  ) {
    return showMSXPartnerRateSheet(
      context,
      title: context.l10n().partner_console_edit_partner,
      uid: row.uid,
      initialName: row.name,
      currentSpotRate: row.invitedSpotRate,
      currentFuturesRate: row.invitedFuturesRate,
      withRemark: false,
      loadLimit: controller.ops.commissionLimit,
      onSubmit: controller.updatePartner,
    );
  }

  Future<void> _openFilter(
    BuildContext context,
    MSXConsolePartnerController controller,
  ) async {
    final l10n = context.l10n();
    final next = await showMSXConsoleFilterSheet<MSXPartnerFilter>(
      context,
      title: l10n.partner_console_partner_filter_title,
      initial: controller.filter.value,
      defaultValue: const MSXPartnerFilter(),
      builder: (context, value, onChanged) => Column(
        children: [
          MSXConsoleRangeFields(
            range: value.range,
            tip: l10n.partner_console_tip_date_range,
            onChanged: (range) => onChanged(value.copyWith(range: range)),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_partner_name,
            child: MSXConsoleFilterInput(
              hint: l10n.partner_console_partner_name_hint,
              value: value.name,
              onChanged: (name) => onChanged(value.copyWith(name: name.trim())),
            ),
          ),
          MSXConsoleFilterField(
            label: 'UID',
            child: MSXConsoleFilterInput(
              hint: l10n.partner_console_uid_hint,
              value: value.uid,
              onChanged: (uid) => onChanged(value.copyWith(uid: uid.trim())),
            ),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_agent_level,
            child: MSXConsoleFilterSelectBox(
              key: MSXConsolePartnerViewKeys.levelBox,
              text: value.level == null
                  ? null
                  : msxConsoleAgentLevelLabel(l10n, value.level!),
              hint: l10n.all,
              onTap: () async {
                final id = await showMSXConsoleSelectSheet(
                  context,
                  title: l10n.partner_console_agent_level,
                  selectedId: '${value.level ?? 0}',
                  defaultId: '0',
                  options: [
                    MSXConsoleOption(id: '0', label: l10n.all),
                    for (final level in msxConsoleAgentLevels)
                      MSXConsoleOption(
                        id: '$level',
                        label: msxConsoleAgentLevelLabel(l10n, level),
                      ),
                  ],
                );
                final level = int.tryParse(id ?? '');
                if (level != null) {
                  onChanged(
                      value.copyWith(level: () => level == 0 ? null : level));
                }
              },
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
    // 与 Web 合伙人列表一致：充提 2 位、交易量 4 位、佣金 8 位小数，截断不补零
    const usdt = MSXPerformanceColumns.truncatedUsdt;
    return MSXConsoleControllerScope<MSXConsolePartnerController>(
      create: create ?? MSXConsolePartnerController.new,
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        header: header,
        filterBar: Obx(() {
          final filter = controller.filter.value;
          return MSXConsoleFilterBar(
            searchHint: l10n.partner_console_partner_name_uid_hint,
            keyword: filter.keyword,
            onSearch: (keyword) =>
                controller.applyFilter(filter.copyWith(keyword: keyword)),
            timeLabel: filter.range.label(l10n),
            onTimeTap: () => _pickRange(
              context,
              filter.range,
              (range) => controller.applyFilter(filter.copyWith(range: range)),
            ),
            onReset: controller.resetFilter,
            onFilter: () => _openFilter(context, controller),
          );
        }),
        exportButton: MSXPerformanceExportButton(tasks: controller.exportTasks),
        table: MSXConsoleListTable<MSXPartnerRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: [
            MSXConsoleTableColumn(
              title: l10n.partner_console_partner_uid,
              width: 120,
              text: (row) => row.uid,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_partner_name,
              width: 132,
              text: (row) => row.name,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_my_commission,
              width: 140,
              text: (row) => usdt(row.myCommission, 8),
              tip: l10n.partner_console_tip_commission_usdt,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_partner_level,
              width: 104,
              text: (row) => _level(row.level),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_parent_partner_name,
              width: 140,
              text: (row) => row.fatherName.isEmpty
                  ? MSXConsoleFormat.placeholder
                  : row.fatherName,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_country,
              width: 120,
              text: (row) => row.country.isEmpty
                  ? MSXConsoleFormat.placeholder
                  : row.country,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_joined_at,
              width: 172,
              text: (row) => MSXPerformanceColumns.time(row.joinedAt),
              tip: l10n.partner_console_tip_utc_time(msxConsoleUtcHourLabel()),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_kyc_level,
              width: 112,
              text: (row) => MSXPerformanceColumns.kyc(l10n, row.kycLevel),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_contract_rebate_ratio,
              width: 120,
              text: (row) =>
                  MSXConsoleFormat.percentRounded(row.invitedFuturesRate),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_spot_rebate_ratio,
              width: 120,
              text: (row) =>
                  MSXConsoleFormat.percentRounded(row.invitedSpotRate),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_client_count,
              width: 96,
              text: (row) => MSXConsoleFormat.separated(row.clientCount),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_deposit_count,
              width: 112,
              text: (row) => MSXConsoleFormat.plain(row.depositCount),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_recharge_amount,
              width: 132,
              text: (row) => usdt(row.depositAmount, 2),
              tip: l10n.partner_console_tip_usdt,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_withdraw_amount,
              width: 132,
              text: (row) => usdt(row.withdrawAmount, 2),
              tip: l10n.partner_console_tip_usdt,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_direct_spot_volume,
              width: 160,
              text: (row) => usdt(row.directSpotVolume, 4),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_direct_futures_volume,
              width: 160,
              text: (row) => usdt(row.directFuturesVolume, 4),
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_team_spot_volume,
              width: 160,
              text: (row) => usdt(row.teamSpotVolume, 4),
              tip: l10n.partner_console_tip_team_spot_volume,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_team_futures_volume,
              width: 160,
              text: (row) => usdt(row.teamFuturesVolume, 4),
              tip: l10n.partner_console_tip_team_futures_volume,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_remark,
              width: 160,
              builder: (context, row) => MSXConsoleRemarkCell(
                remark: row.remark,
                onSave: (remark) => controller.saveRemark(row.uid, remark),
              ),
            ),
            // 操作：修改（仅一级合伙人）、查看、查看下级、返回上级（下钻后首行）、查看余额（不是自己）
            MSXConsoleTableColumn(
              title: l10n.partner_console_action,
              width: 500,
              builder: (context, row) => Obx(
                () => MSXConsoleActionLinks(
                  actions: [
                    MSXConsoleAction(
                      key: MSXConsolePartnerViewKeys.edit(row.uid),
                      label: l10n.partner_console_edit_partner,
                      enabled: row.canEdit,
                      onTap: () => _edit(context, controller, row),
                    ),
                    MSXConsoleAction(
                      key: MSXConsolePartnerViewKeys.detail(row.uid),
                      label: l10n.partner_console_view_detail,
                      onTap: () => showMSXPartnerDetailSheet(context, row: row),
                    ),
                    MSXConsoleAction(
                      key: MSXConsolePartnerViewKeys.lower(row.uid),
                      label: l10n.partner_console_view_lower,
                      onTap: () => controller.viewLower(row.uid),
                    ),
                    if (controller.superiors.isNotEmpty &&
                        controller.items.isNotEmpty &&
                        controller.items.first.uid == row.uid)
                      MSXConsoleAction(
                        key: MSXConsolePartnerViewKeys.back,
                        label: l10n.partner_console_back_superior,
                        onTap: controller.backToSuperior,
                      ),
                    if (!controller.ops.isSelf(row.uid))
                      MSXConsoleAction(
                        key: MSXConsolePartnerViewKeys.asset(row.uid),
                        label: l10n.partner_console_view_asset,
                        onTap: () => showMSXUserBalanceSheet(
                          context,
                          ops: controller.ops,
                          uid: row.uid,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 合伙人直客列表：直客 UID、时间、筛选面板（所属合伙人、UID）和导出。
class _PartnerClientList extends StatelessWidget {
  const _PartnerClientList({
    required this.header,
    required this.onViewOrders,
    this.create,
  });

  final Widget header;
  final ValueChanged<String> onViewOrders;
  final MSXConsolePartnerClientController Function()? create;

  Future<void> _openFilter(
    BuildContext context,
    MSXConsolePartnerClientController controller,
  ) async {
    final l10n = context.l10n();
    final partners = await controller.partnerOptions();
    if (!context.mounted) {
      return;
    }
    final names = {for (final p in partners) p.uid: '${p.name} · ${p.uid}'};
    final next = await showMSXConsoleFilterSheet<MSXPartnerClientFilter>(
      context,
      title: l10n.partner_console_partner_client_filter_title,
      initial: controller.filter.value,
      defaultValue: const MSXPartnerClientFilter(),
      builder: (context, value, onChanged) => Column(
        children: [
          MSXConsoleRangeFields(
            range: value.range,
            tip: l10n.partner_console_tip_date_range,
            onChanged: (range) => onChanged(value.copyWith(range: range)),
          ),
          MSXConsoleFilterField(
            label: l10n.partner_console_partner_name_uid_hint,
            child: MSXConsoleFilterSelectBox(
              key: MSXConsolePartnerViewKeys.partnerBox,
              text: value.partnerUid == null ? null : names[value.partnerUid],
              hint: l10n.all,
              onTap: () async {
                final id = await showMSXConsoleSelectSheet(
                  context,
                  title: l10n.partner_console_partner_name_uid_hint,
                  searchHint: l10n.partner_console_search_partner_hint,
                  selectedId: value.partnerUid ?? '',
                  defaultId: '',
                  options: [
                    MSXConsoleOption(id: '', label: l10n.all),
                    for (final entry in names.entries)
                      MSXConsoleOption(id: entry.key, label: entry.value),
                  ],
                );
                if (id != null) {
                  onChanged(
                    value.copyWith(partnerUid: () => id.isEmpty ? null : id),
                  );
                }
              },
            ),
          ),
          MSXConsoleFilterField(
            label: 'UID',
            child: MSXConsoleFilterInput(
              hint: l10n.partner_console_uid_hint,
              value: value.keyword,
              onChanged: (uid) =>
                  onChanged(value.copyWith(keyword: uid.trim())),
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
    // 与 Web 合伙人直客列表一致（thousandSeparator）：四舍五入并补齐，充值 2 位、交易量 4 位、佣金和手续费 8 位
    const usdt = MSXPerformanceColumns.separatedUsdt;
    final utcTip = l10n.partner_console_tip_utc_time(msxConsoleUtcHourLabel());
    return MSXConsoleControllerScope<MSXConsolePartnerClientController>(
      create: create ?? MSXConsolePartnerClientController.new,
      builder: (context, controller) => MSXConsoleListPageLayout(
        onRefresh: controller.refreshList,
        onLoadMore: controller.loadMoreOnScroll,
        header: header,
        filterBar: Obx(() {
          final filter = controller.filter.value;
          return MSXConsoleFilterBar(
            searchHint: l10n.partner_console_uid_hint,
            keyword: filter.keyword,
            onSearch: (keyword) =>
                controller.applyFilter(filter.copyWith(keyword: keyword)),
            timeLabel: filter.range.label(l10n),
            onTimeTap: () => _pickRange(
              context,
              filter.range,
              (range) => controller.applyFilter(filter.copyWith(range: range)),
            ),
            onReset: controller.resetFilter,
            onFilter: () => _openFilter(context, controller),
          );
        }),
        exportButton: MSXPerformanceExportButton(tasks: controller.exportTasks),
        table: MSXConsoleListTable<MSXPartnerClientRow>(
          controller: controller,
          fixedColumnCount: 1,
          columns: [
            MSXConsoleTableColumn(
              title: l10n.partner_console_direct_client_uid,
              width: 120,
              text: (row) => row.uid,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_my_commission,
              width: 152,
              text: (row) => usdt(row.myCommission, 8),
              tip: l10n.partner_console_tip_commission_usdt,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_parent_partner_name,
              width: 140,
              text: (row) => row.partnerName,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_parent_partner_uid,
              width: 132,
              text: (row) => row.partnerUid,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_join_ju,
              width: 172,
              text: (row) => MSXPerformanceColumns.time(row.registeredAt),
              tip: utcTip,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_recharge_amount,
              width: 132,
              text: (row) => usdt(row.depositAmount, 2),
              tip: l10n.partner_console_tip_usdt,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_volume,
              width: 152,
              text: (row) => usdt(row.volume, 4),
              tip: l10n.partner_console_tip_volume_usdt,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_fee,
              width: 152,
              text: (row) => usdt(row.fee, 8),
              tip: l10n.partner_console_tip_usdt,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_first_futures_trade_time,
              width: 172,
              text: (row) =>
                  MSXPerformanceColumns.time(row.firstFuturesTradeAt),
              tip: utcTip,
            ),
            MSXConsoleTableColumn(
              title: l10n.partner_console_first_spot_trade_time,
              width: 172,
              text: (row) => MSXPerformanceColumns.time(row.firstSpotTradeAt),
              tip: utcTip,
            ),
            ...MSXPerformanceColumns.breakdown<MSXPartnerClientRow>(
              l10n,
              (row) => row.breakdown,
              usdt,
            ),
            // 操作：查看订单、查看余额（不是自己）
            MSXConsoleTableColumn(
              title: l10n.partner_console_action,
              width: 260,
              builder: (context, row) => MSXConsoleActionLinks(
                actions: [
                  MSXConsoleAction(
                    key: MSXConsolePartnerViewKeys.clientOrders(row.uid),
                    label: l10n.partner_console_view_orders,
                    onTap: () => onViewOrders(row.uid),
                  ),
                  if (!controller.ops.isSelf(row.uid))
                    MSXConsoleAction(
                      key: MSXConsolePartnerViewKeys.clientAsset(row.uid),
                      label: l10n.partner_console_view_asset,
                      onTap: () => showMSXUserBalanceSheet(
                        context,
                        ops: controller.ops,
                        uid: row.uid,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _pickRange(
  BuildContext context,
  MSXConsoleDateRange current,
  ValueChanged<MSXConsoleDateRange> onPicked,
) async {
  final range = await pickMSXConsoleDateRange(context, current: current);
  if (range != null) {
    onPicked(range);
  }
}

/// 合伙人页面里控件的测试定位键。
class MSXConsolePartnerViewKeys {
  MSXConsolePartnerViewKeys._();

  static const levelBox = Key('partner_console_partner_level_box');
  static const partnerBox = Key('partner_console_partner_select_box');
  static const back = Key('partner_console_partner_back');

  static Key edit(String uid) => Key('partner_console_partner_edit_$uid');
  static Key detail(String uid) => Key('partner_console_partner_detail_$uid');
  static Key lower(String uid) => Key('partner_console_partner_lower_$uid');
  static Key asset(String uid) => Key('partner_console_partner_asset_$uid');
  static Key clientOrders(String uid) =>
      Key('partner_console_partner_client_orders_$uid');
  static Key clientAsset(String uid) =>
      Key('partner_console_partner_client_asset_$uid');
}
