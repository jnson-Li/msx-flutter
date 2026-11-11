import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

Future<T?> _showSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: context.cvColors().bgMask,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: builder(sheetContext),
    ),
  );
}

/// 标签 + 数值的一行，左侧三级色标签、右侧一级色数值。
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: MSXUIConstants.spacing8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: colors.textThird.s14W400.copyWith(height: 1.3),
            ),
          ),
          const SizedBox(width: MSXUIConstants.spacing12),
          Flexible(
            child: Text(
              value.isEmpty ? MSXConsoleFormat.placeholder : value,
              textAlign: TextAlign.end,
              style: colors.textFirst.s14W500.copyWith(height: 1.3),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 查看余额
// ---------------------------------------------------------------------------

/// 查看余额：总资产、现货账户、合约账户（USDT），与 Web「余额详情」一致。
Future<void> showMSXUserBalanceSheet(
  BuildContext context, {
  required MSXConsolePerformanceOps ops,
  required String uid,
}) {
  return _showSheet<void>(
    context,
    (sheetContext) => MSXUserBalancePanel(
      load: () => ops.balance(uid),
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

class MSXUserBalancePanel extends StatefulWidget {
  const MSXUserBalancePanel({
    super.key,
    required this.load,
    required this.onClose,
  });

  final Future<MSXUserBalance> Function() load;
  final VoidCallback onClose;

  @override
  State<MSXUserBalancePanel> createState() => _MSXUserBalancePanelState();
}

class _MSXUserBalancePanelState extends State<MSXUserBalancePanel> {
  MSXConsoleLoadStatus _status = MSXConsoleLoadStatus.loading;
  MSXUserBalance? _balance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _status = MSXConsoleLoadStatus.loading);
    try {
      final balance = await widget.load();
      if (mounted) {
        setState(() {
          _balance = balance;
          _status = MSXConsoleLoadStatus.content;
        });
      }
    } catch (_) {
      // 失败原因已由数据层记录，这里展示错误状态并提供重试
      if (mounted) {
        setState(() => _status = MSXConsoleLoadStatus.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final balance = _balance;
    String usdt(String raw) =>
        MSXConsoleFormat.withUnit(MSXConsoleFormat.separated(raw), 'USDT');
    return MSXModal(
      title: l10n.partner_console_asset_detail,
      showClose: false,
      showDragHandle: true,
      confirmText: l10n.ok,
      onConfirm: widget.onClose,
      onClose: widget.onClose,
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
        child: _status != MSXConsoleLoadStatus.content || balance == null
            ? MSXConsoleStateView(status: _status, onRetry: _load)
            : Column(
                children: [
                  _InfoRow(
                    label: l10n.partner_console_total_asset_label,
                    value: usdt(balance.total),
                  ),
                  _InfoRow(
                    label: l10n.partner_console_spot_account,
                    value: usdt(balance.spot),
                  ),
                  _InfoRow(
                    label: l10n.partner_console_futures_account,
                    value: usdt(balance.futures),
                  ),
                ],
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 升级为合伙人 / 修改合伙人
// ---------------------------------------------------------------------------

/// 升级为合伙人或修改合伙人的表单：名称、现货 / 合约返佣比例，升级时可填备注。
///
/// 比例上限来自接口；修改时比例不能低于当前比例。提交成功返回 true。
Future<bool?> showMSXPartnerRateSheet(
  BuildContext context, {
  required String title,
  required String uid,
  required Future<MSXCommissionLimit> Function() loadLimit,
  required Future<bool> Function(MSXPartnerRateDraft draft) onSubmit,
  String initialName = '',
  String currentSpotRate = '0',
  String currentFuturesRate = '0',
  bool withRemark = true,
}) {
  return _showSheet<bool>(
    context,
    (sheetContext) => MSXPartnerRatePanel(
      title: title,
      uid: uid,
      loadLimit: loadLimit,
      onSubmit: onSubmit,
      initialName: initialName,
      currentSpotRate: currentSpotRate,
      currentFuturesRate: currentFuturesRate,
      withRemark: withRemark,
      onClose: (ok) => Navigator.of(sheetContext).pop(ok),
    ),
  );
}

class MSXPartnerRatePanel extends StatefulWidget {
  const MSXPartnerRatePanel({
    super.key,
    required this.title,
    required this.uid,
    required this.loadLimit,
    required this.onSubmit,
    required this.onClose,
    this.initialName = '',
    this.currentSpotRate = '0',
    this.currentFuturesRate = '0',
    this.withRemark = true,
  });

  final String title;
  final String uid;
  final Future<MSXCommissionLimit> Function() loadLimit;
  final Future<bool> Function(MSXPartnerRateDraft draft) onSubmit;
  final ValueChanged<bool> onClose;
  final String initialName;
  final String currentSpotRate;
  final String currentFuturesRate;
  final bool withRemark;

  static const nameKey = Key('partner_console_rate_name');
  static const spotKey = Key('partner_console_rate_spot');
  static const futuresKey = Key('partner_console_rate_futures');
  static const remarkKey = Key('partner_console_rate_remark');

  /// 名称和备注最长 20 个字符，与 Web 一致
  static const maxTextLength = 20;

  @override
  State<MSXPartnerRatePanel> createState() => _MSXPartnerRatePanelState();
}

class _MSXPartnerRatePanelState extends State<MSXPartnerRatePanel> {
  MSXConsoleLoadStatus _status = MSXConsoleLoadStatus.loading;
  MSXCommissionLimit? _limit;
  late String _name = widget.initialName;
  late String _spot = _initialPercent(widget.currentSpotRate);
  late String _futures = _initialPercent(widget.currentFuturesRate);
  String _remark = '';
  bool _submitted = false;
  bool _submitting = false;

  static final _percentInput =
      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'));

  /// 修改时预填当前比例（百分数），升级时为空
  static String _initialPercent(String rate) {
    final percent = MSXPartnerRateRules.percentOf(rate);
    return percent == Decimal.zero ? '' : percent.toString();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _status = MSXConsoleLoadStatus.loading);
    try {
      final limit = await widget.loadLimit();
      if (mounted) {
        setState(() {
          _limit = limit;
          _status = MSXConsoleLoadStatus.content;
        });
      }
    } catch (_) {
      // 失败原因已由数据层记录，这里展示错误状态并提供重试
      if (mounted) {
        setState(() => _status = MSXConsoleLoadStatus.error);
      }
    }
  }

  bool _isZero(String rate) =>
      MSXPartnerRateRules.percentOf(rate) == Decimal.zero;

  /// 可分配上限为 0 时该比例不可设置，提交 0，与 Web 一致
  MSXRateError? _error(
      String input, String maxRate, String minRate, String platformRate) {
    if (_isZero(maxRate)) {
      return null;
    }
    return MSXPartnerRateRules.validate(
      input,
      maxRate: maxRate,
      minRate: minRate,
      platformRate: platformRate,
    );
  }

  String? _errorText(
      Lt l10n, MSXRateError? error, String minRate, String maxRate) {
    switch (error) {
      case null:
        return null;
      case MSXRateError.required:
      case MSXRateError.invalid:
      case MSXRateError.belowMin:
        return l10n.partner_console_min_rebate(
            '${MSXPartnerRateRules.percentOf(minRate)}%');
      case MSXRateError.aboveMax:
        return l10n.partner_console_max_rebate(
            '${MSXPartnerRateRules.percentOf(maxRate)}%');
      case MSXRateError.unsupported:
        return l10n.partner_console_rebate_over_limit;
    }
  }

  Future<void> _confirm() async {
    final limit = _limit;
    if (limit == null || _submitting) {
      return;
    }
    setState(() => _submitted = true);
    final spotError =
        _error(_spot, limit.spot, widget.currentSpotRate, limit.platformSpot);
    final futuresError = _error(_futures, limit.futures,
        widget.currentFuturesRate, limit.platformFutures);
    if (_name.trim().isEmpty || spotError != null || futuresError != null) {
      return;
    }
    final l10n = context.l10n();
    setState(() => _submitting = true);
    final ok = await widget.onSubmit(MSXPartnerRateDraft(
      uid: widget.uid,
      name: _name.trim(),
      spotPercent: _isZero(limit.spot) ? '0' : _spot,
      futuresPercent: _isZero(limit.futures) ? '0' : _futures,
      remark: _remark.trim(),
    ));
    if (!mounted) {
      return;
    }
    setState(() => _submitting = false);
    if (ok) {
      XCMToast.success(l10n.jc_operation_successful);
      widget.onClose(true);
    } else {
      XCMToast.error(l10n.partner_console_operation_failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final limit = _limit;
    return MSXConsoleFormSheet(
      title: widget.title,
      confirmLabel: l10n.confirm,
      confirmEnabled: limit != null,
      loading: _submitting,
      onCancel: () => widget.onClose(false),
      onConfirm: _confirm,
      child: limit == null
          ? MSXConsoleStateView(status: _status, onRetry: _load)
          : _fields(l10n, limit),
    );
  }

  Widget _fields(Lt l10n, MSXCommissionLimit limit) {
    Widget rateField({
      required Key key,
      required String label,
      required String value,
      required String maxRate,
      required String minRate,
      required String platformRate,
      required ValueChanged<String> onChanged,
    }) {
      final disabled = _isZero(maxRate);
      final error =
          _submitted ? _error(value, maxRate, minRate, platformRate) : null;
      return MSXConsoleFilterField(
        label: '$label（<=${MSXPartnerRateRules.percentOf(maxRate)}%）',
        helper: _errorText(l10n, error, minRate, maxRate),
        helperIsError: error != null,
        child: disabled
            ? MSXConsoleFilterSelectBox(text: '0', hint: '0', onTap: () {})
            : MSXConsoleFilterInput(
                key: key,
                hint: '%',
                value: value,
                hasError: error != null,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [_percentInput],
                onChanged: onChanged,
              ),
      );
    }

    final nameError = _submitted && _name.trim().isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MSXConsoleFilterField(
          label: l10n.partner_console_partner_name,
          helper: nameError ? l10n.partner_console_partner_name_hint : null,
          helperIsError: nameError,
          child: MSXConsoleFilterInput(
            key: MSXPartnerRatePanel.nameKey,
            hint: l10n.partner_console_partner_name_hint,
            value: _name,
            maxLength: MSXPartnerRatePanel.maxTextLength,
            hasError: nameError,
            onChanged: (value) => setState(() => _name = value),
          ),
        ),
        rateField(
          key: MSXPartnerRatePanel.spotKey,
          label: l10n.partner_console_set_spot_rebate,
          value: _spot,
          maxRate: limit.spot,
          minRate: widget.currentSpotRate,
          platformRate: limit.platformSpot,
          onChanged: (value) => setState(() => _spot = value),
        ),
        rateField(
          key: MSXPartnerRatePanel.futuresKey,
          label: l10n.partner_console_set_futures_rebate,
          value: _futures,
          maxRate: limit.futures,
          minRate: widget.currentFuturesRate,
          platformRate: limit.platformFutures,
          onChanged: (value) => setState(() => _futures = value),
        ),
        if (widget.withRemark)
          MSXConsoleFilterField(
            label: l10n.partner_console_comment,
            child: MSXConsoleFilterInput(
              key: MSXPartnerRatePanel.remarkKey,
              hint: l10n.partner_console_comment_hint(
                MSXPartnerRatePanel.maxTextLength,
              ),
              value: _remark,
              maxLength: MSXPartnerRatePanel.maxTextLength,
              onChanged: (value) => setState(() => _remark = value),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 合伙人详情
// ---------------------------------------------------------------------------

/// 合伙人详情：基本信息、数据概览、返佣比例和用户备注，与 Web「查看」一致。
Future<void> showMSXPartnerDetailSheet(
  BuildContext context, {
  required MSXPartnerRow row,
}) {
  return _showSheet<void>(
    context,
    (sheetContext) => MSXPartnerDetailPanel(
      row: row,
      onClose: () => Navigator.of(sheetContext).pop(),
    ),
  );
}

class MSXPartnerDetailPanel extends StatelessWidget {
  const MSXPartnerDetailPanel({
    super.key,
    required this.row,
    required this.onClose,
  });

  final MSXPartnerRow row;
  final VoidCallback onClose;

  static final DateFormat _timeFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n();
    final colors = context.cvColors();
    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(
            top: MSXUIConstants.spacing12,
            bottom: MSXUIConstants.spacing4,
          ),
          child: Text(
            title,
            style: colors.textFirst.s16W500.copyWith(height: 1.3),
          ),
        );
    return MSXModal(
      title: l10n.partner_console_view_detail,
      showClose: false,
      showDragHandle: true,
      confirmText: l10n.ok,
      onConfirm: onClose,
      onClose: onClose,
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: MSXUIConstants.spacing16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            section(l10n.partner_console_base_info),
            _InfoRow(
                label: l10n.partner_console_partner_uid_label, value: row.uid),
            _InfoRow(label: l10n.partner_console_partner_name, value: row.name),
            if (row.level > 1)
              _InfoRow(
                label: l10n.partner_console_upline_partner,
                value: row.fatherName,
              ),
            _InfoRow(
              label: l10n.partner_console_register_time_label,
              value: _timeFormat.format(row.joinedAt),
            ),
            section(l10n.partner_console_data_overview),
            _InfoRow(
              label: l10n.partner_console_client_count,
              value: MSXConsoleFormat.plain(row.clientCount),
            ),
            _InfoRow(
              label: l10n.partner_console_sub_partner_count,
              value: MSXConsoleFormat.plain(row.subPartnerCount),
            ),
            _InfoRow(
              label: l10n.partner_console_sub_partner_client_count,
              value: MSXConsoleFormat.plain(row.subPartnerClientCount),
            ),
            section(l10n.partner_console_rebate_ratio),
            _InfoRow(
              label: l10n.partner_console_spot_rebate_ratio,
              value: MSXConsoleFormat.percentRounded(row.invitedSpotRate),
            ),
            _InfoRow(
              label: l10n.partner_console_contract_rebate_ratio,
              value: MSXConsoleFormat.percentRounded(row.invitedFuturesRate),
            ),
            section(l10n.partner_console_comment),
            Padding(
              padding: const EdgeInsets.only(bottom: MSXUIConstants.spacing8),
              child: Text(
                row.remark.isEmpty ? MSXConsoleFormat.placeholder : row.remark,
                style: colors.textSecond.s14W400.copyWith(height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
