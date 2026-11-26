import 'package:decimal/decimal.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// C-1 `/corporate-actions/records` 返回的一条公司行动记录（接口原始字段）。
///
/// 金额、数量一律保留接口原始十进制字符串，时间戳为毫秒 UTC；
/// 转换为列表页使用的 [MSXCorporateActionItem] 时才做展示层格式化，不使用 double 运算。
class MSXCorporateActionApiRecord {
  const MSXCorporateActionApiRecord({
    required this.id,
    required this.symbol,
    required this.symbolCode,
    required this.type,
    required this.statusUser,
    this.ratioText,
    this.exDate,
    this.payDate,
    this.haltStartAt,
    this.haltEndAt,
    this.qtyBefore,
    this.qtyAfter,
    this.snapshotQty,
    this.dividendPerShare,
    this.taxRate,
    this.netAmountUsdt,
    this.cashInLieuUsdt,
    this.updatedAt,
  });

  final String id;

  /// 交易对名，例如「aapl_usdt」，用于查本地行情配置补公司名
  final String symbol;

  /// 展示码，例如「AAPL.M」
  final String symbolCode;

  /// `SPLIT` / `REVERSE_SPLIT` / `DIVIDEND`
  final String type;

  /// `HALTING` / `PENDING_PAYOUT` / `PAYOUT_DELAYED` / `COMPLETED` / `CANCELLED`
  final String statusUser;
  final String? ratioText;
  final String? exDate;
  final String? payDate;
  final int? haltStartAt;
  final int? haltEndAt;
  final String? qtyBefore;
  final String? qtyAfter;
  final String? snapshotQty;
  final String? dividendPerShare;

  /// 派息预扣税率小数（0.3 表示 30%）；非派息为 null
  final String? taxRate;
  final String? netAmountUsdt;
  final String? cashInLieuUsdt;
  final int? updatedAt;

  /// 缺少 id、类型或状态的记录无法展示，返回 null 由调用方丢弃。
  static MSXCorporateActionApiRecord? tryParse(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final type = json['type']?.toString() ?? '';
    final status = json['statusUser']?.toString() ?? '';
    if (id.isEmpty || type.isEmpty || status.isEmpty) return null;
    final symbol = json['symbol']?.toString().trim() ?? '';
    final symbolCode = json['symbolCode']?.toString().trim() ?? '';
    // 展示码缺失时回退到交易对名（aapl_usdt → AAPL）
    final fallback = symbol.split('_').first;
    return MSXCorporateActionApiRecord(
      id: id,
      symbol: symbol,
      symbolCode: symbolCode.isNotEmpty ? symbolCode : fallback.toUpperCase(),
      type: type,
      statusUser: status,
      ratioText: _text(json['ratioText']),
      exDate: _text(json['exDate']),
      payDate: _text(json['payDate']),
      haltStartAt: _millis(json['haltStartAt']),
      haltEndAt: _millis(json['haltEndAt']),
      qtyBefore: _text(json['qtyBefore']),
      qtyAfter: _text(json['qtyAfter']),
      snapshotQty: _text(json['snapshotQty']),
      dividendPerShare: _text(json['dividendPerShare']),
      taxRate: _text(json['taxRate']),
      netAmountUsdt: _text(json['netAmountUsdt']),
      cashInLieuUsdt: _text(json['cashInLieuUsdt']),
      updatedAt: _millis(json['updatedAt']),
    );
  }

  static String? _text(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static int? _millis(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  /// 毫秒 UTC 换成美东钟面时间（夏令时 UTC-4，冬令时 UTC-5），规则与交易时段组件一致。
  static DateTime _eastern(int millis) {
    final utc = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
    final offset = MSXMarketSessionSchedule.isUsDaylightSaving(utc) ? 4 : 5;
    return utc.subtract(Duration(hours: offset));
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// 美东日期，格式 yyyy-MM-dd
  static String easternDate(int millis) {
    final t = _eastern(millis);
    return '${t.year}-${_two(t.month)}-${_two(t.day)}';
  }

  static String _easternClock(int millis) {
    final t = _eastern(millis);
    return '${_two(t.hour)}:${_two(t.minute)}';
  }

  /// 美东日期时间，格式 yyyy-MM-dd HH:mm；[withSeconds] 为 true 时带秒。
  static String easternDateTime(int millis, {bool withSeconds = false}) {
    final t = _eastern(millis);
    final base =
        '${t.year}-${_two(t.month)}-${_two(t.day)} ${_two(t.hour)}:${_two(t.minute)}';
    return withSeconds ? '$base:${_two(t.second)}' : base;
  }

  /// 缺失的一端使用的占位横线
  static const missingMark = '—';

  /// 停牌窗口（美东钟面）的统一写法，列表卡片和详情页共用，不含 `ET` 后缀。
  ///
  /// 开始、结束各写成「日期 时间」，缺失的一端用 [missingMark]：
  /// - 起止在同一天：`2026-11-24 10:23 - 15:23`（日期只写一次）
  /// - 结束跨天：`2026-11-24 10:23 - 2026-11-25 02:00`（结束端也带日期，避免误读成同一天）
  /// - 只有开始：`2026-11-24 10:23 - —`
  /// - 只有结束：`— - 2026-11-24 15:23`
  /// - 两端都缺失：`— - —`
  ///
  /// 日期按美东自然日比较，不是按 UTC，夏令时和冬令时都按各自的钟面换算。
  static String easternWindow(int? start, int? end) {
    final startText = start == null ? missingMark : easternDateTime(start);
    if (end == null) return '$startText - $missingMark';
    // 起止都有且同一美东日期时，结束端只写时间
    final sameDay = start != null && easternDate(start) == easternDate(end);
    final endText = sameDay ? _easternClock(end) : easternDateTime(end);
    return '$startText - $endText';
  }

  /// 预扣税比例的整数百分比文本：接口 `taxRate` 为小数（0.3 表示 30%），
  /// 用 Decimal 精确乘 100，不经过浮点；非法、负数或为 0 时返回 null（不展示扣税行）。
  /// 结果去掉无意义的小数尾零，例如 0.3 → 30、0.125 → 12.5。
  static String? taxPercentText(String? taxRate) {
    final rate = Decimal.tryParse(taxRate?.trim() ?? '');
    if (rate == null || rate <= Decimal.zero) return null;
    final percent = rate * Decimal.fromInt(100);
    return percent.toString();
  }

  MSXCorporateActionType? get _actionType {
    switch (type) {
      case 'SPLIT':
        return MSXCorporateActionType.split;
      case 'REVERSE_SPLIT':
        return MSXCorporateActionType.reverseSplit;
      case 'DIVIDEND':
        return MSXCorporateActionType.cashDividend;
    }
    return null;
  }

  MSXCorporateActionStatus? get _actionStatus {
    switch (statusUser) {
      case 'HALTING':
        return MSXCorporateActionStatus.executing;
      case 'PENDING_PAYOUT':
        return MSXCorporateActionStatus.pendingDividend;
      case 'PAYOUT_DELAYED':
        return MSXCorporateActionStatus.processing;
      case 'COMPLETED':
        return MSXCorporateActionStatus.completed;
      case 'CANCELLED':
        return MSXCorporateActionStatus.cancelled;
    }
    return null;
  }

  /// 转成列表卡片使用的模型；类型或状态是客户端不认识的新枚举时返回 null，
  /// 避免把未知状态误显示成其他状态。
  ///
  /// [companyName] 由调用方按本地行情配置和当前语言补充，查不到时传空，
  /// 卡片标题此时只展示代码。接口列表不返回预扣税比例和详情字段，对应展示项留空。
  MSXCorporateActionItem? toItem({String companyName = ''}) {
    final actionType = _actionType;
    final status = _actionStatus;
    if (actionType == null || status == null) return null;
    final isDividend = actionType == MSXCorporateActionType.cashDividend;
    final isEnded = status == MSXCorporateActionStatus.completed ||
        status == MSXCorporateActionStatus.cancelled;
    final isCompleted = status == MSXCorporateActionStatus.completed;
    final isExecuting = status == MSXCorporateActionStatus.executing;
    final isPending = status == MSXCorporateActionStatus.pendingDividend;
    final showDividendBasis =
        isDividend && status != MSXCorporateActionStatus.processing && !isEnded;
    // 卡片标题会自行追加 `.M`，这里去掉接口展示码里的后缀
    final code = symbolCode.toUpperCase().replaceFirst(RegExp(r'\.M$'), '');
    final start = haltStartAt;
    final end = haltEndAt;
    final updated = updatedAt;
    final pay = payDate;

    return MSXCorporateActionItem(
      id: id,
      companyName: companyName,
      symbol: code,
      type: actionType,
      status: status,
      ratio: isDividend ? null : ratioText,
      // 停牌窗口：只有拆股、合股的进行中记录展示（设计稿现金派息卡片没有这一行）。
      // 起止各写成「日期 时间」，缺失的一端用 —，两端都缺失显示「— - —」
      suspendWindow: isEnded || isDividend ? null : easternWindow(start, end),
      // 快照持仓和每股派息只在执行中、待派息的派息卡片展示；
      // 派息延迟处理中只展示类型和原定派息日（设计稿），已结束也不展示
      snapshotShares: showDividendBasis ? snapshotQty : null,
      dividendPerShare: showDividendBasis ? dividendPerShare : null,
      originalPayDate:
          status == MSXCorporateActionStatus.processing ? pay : null,
      noteTone: _noteTone(status),
      // 拆合股执行中：展示持仓变动提示
      positionBefore: isExecuting && !isDividend ? qtyBefore : null,
      positionAfter: isExecuting && !isDividend ? qtyAfter : null,
      // 待派息：展示预计实发和到账日。金额、到账日缺失时由卡片显示 -，提示条始终展示
      expectedPayout: isPending ? netAmountUsdt : null,
      expectedPayoutCurrency: isPending ? 'USDT' : null,
      expectedArrivalDate: isPending ? _arrivalDate(pay) : null,
      // 已结束：结束日期取记录最后更新时间（美东），拆合股展示变动结果
      endDate: isEnded && updated != null ? easternDate(updated) : null,
      resultSharesBefore: isCompleted && !isDividend ? qtyBefore : null,
      resultSharesAfter: isCompleted && !isDividend ? qtyAfter : null,
      fractionalCompensation:
          isCompleted && actionType == MSXCorporateActionType.reverseSplit
              ? cashInLieuUsdt
              : null,
      fractionalCompensationCurrency: isCompleted &&
              actionType == MSXCorporateActionType.reverseSplit &&
              cashInLieuUsdt != null
          ? 'USDT'
          : null,
      actualPayout: isCompleted && isDividend ? netAmountUsdt : null,
      actualPayoutCurrency: isCompleted && isDividend ? 'USDT' : null,
      // 已完成派息的「已扣 xx% 预扣税」说明读取接口 taxRate；
      // taxRate 为空、非法或 0 时为 null，卡片不展示该文案
      withholdingTaxPercent:
          isCompleted && isDividend ? taxPercentText(taxRate) : null,
      cancelReason: status == MSXCorporateActionStatus.cancelled
          ? MSXCorporateActionCancelReason.upstreamCancelled
          : null,
    );
  }

  /// 预计到账日（MM-dd，取 payDate 的 yyyy-MM-dd 后 5 位）；payDate 缺失或格式不对时为空，
  /// 由卡片显示 -。
  static String? _arrivalDate(String? payDate) {
    if (payDate == null) return null;
    final match = RegExp(r'^\d{4}-(\d{2}-\d{2})$').firstMatch(payDate);
    return match?.group(1);
  }

  static MSXCorporateActionNoteTone _noteTone(MSXCorporateActionStatus s) {
    switch (s) {
      case MSXCorporateActionStatus.executing:
        return MSXCorporateActionNoteTone.warning;
      case MSXCorporateActionStatus.processing:
        return MSXCorporateActionNoteTone.error;
      default:
        return MSXCorporateActionNoteTone.neutral;
    }
  }
}
