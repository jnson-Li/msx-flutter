import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_api_record.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';

/// C-2 `/corporate-actions/records/{id}` 返回的公司行动详情（接口原始字段）。
///
/// 金额、数量保留接口原始十进制字符串，时间戳为毫秒 UTC；
/// 转换为详情页使用的 [MSXCorporateActionItem] 时才做展示层格式化，不使用 double 运算。
class MSXCorporateActionApiDetail {
  const MSXCorporateActionApiDetail({
    required this.record,
    this.snapshotAt,
    this.avgPriceBefore,
    this.avgPriceAfter,
    this.fractionQty,
    this.refPrice,
    this.taxRate,
    this.taxAmountUsd,
    this.grossAmountUsd,
    this.estimatedNetUsdt,
    this.actualNetUsdt,
    this.payoutAt,
    this.notice,
  });

  /// 与列表同一套字段（类型、状态、比例、日期、数量、金额等），复用同一份转换
  final MSXCorporateActionApiRecord record;

  final int? snapshotAt;
  final String? avgPriceBefore;
  final String? avgPriceAfter;
  final String? fractionQty;
  final String? refPrice;
  final String? taxRate;
  final String? taxAmountUsd;
  final String? grossAmountUsd;
  final String? estimatedNetUsdt;
  final String? actualNetUsdt;
  final int? payoutAt;

  /// 服务端生成的提示文案；详情页现有设计稿没有这一项，目前不展示
  final String? notice;

  /// 缺少 id、类型或状态时无法展示，返回 null，由调用方按失败处理。
  static MSXCorporateActionApiDetail? tryParse(Object? data) {
    if (data is! Map) return null;
    final json = Map<String, dynamic>.from(data);
    final record = MSXCorporateActionApiRecord.tryParse(json);
    if (record == null) return null;
    return MSXCorporateActionApiDetail(
      record: record,
      snapshotAt: _millis(json['snapshotAt']),
      avgPriceBefore: _text(json['avgPriceBefore']),
      avgPriceAfter: _text(json['avgPriceAfter']),
      fractionQty: _text(json['fractionQty']),
      refPrice: _text(json['refPrice']),
      taxRate: _text(json['taxRate']),
      taxAmountUsd: _text(json['taxAmountUsd']),
      grossAmountUsd: _text(json['grossAmountUsd']),
      estimatedNetUsdt: _text(json['estimatedNetUsdt']),
      actualNetUsdt: _text(json['actualNetUsdt']),
      payoutAt: _millis(json['payoutAt']),
      notice: _text(json['notice']),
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

  /// 转成详情页使用的展示模型。
  ///
  /// 在列表转换的基础上补齐详情字段；[companyName] 由调用方按本地行情配置补充。
  /// 类型或状态客户端不认识时返回 null。接口没有的字段保持为空，页面不展示该行。
  MSXCorporateActionItem? toItem({String companyName = ''}) {
    final base = record.toItem(companyName: companyName);
    if (base == null) return null;
    final r = record;
    final isDividend = base.type == MSXCorporateActionType.cashDividend;
    final isCompleted = base.status == MSXCorporateActionStatus.completed;

    // 现金派息：已完成取实际到账，其余取预计到账
    final payout = isDividend && isCompleted
        ? (actualNetUsdt ?? estimatedNetUsdt)
        : estimatedNetUsdt;

    return MSXCorporateActionItem(
      id: base.id,
      companyName: base.companyName,
      symbol: base.symbol,
      type: base.type,
      status: base.status,
      ratio: base.ratio,
      suspendWindow: base.suspendWindow,
      snapshotShares: base.snapshotShares,
      dividendPerShare: base.dividendPerShare,
      originalPayDate: base.originalPayDate,
      noteTone: base.noteTone,
      positionBefore: base.positionBefore,
      positionAfter: base.positionAfter,
      expectedPayout: base.expectedPayout,
      expectedPayoutCurrency: base.expectedPayoutCurrency,
      expectedArrivalDate: base.expectedArrivalDate,
      endDate: base.endDate,
      resultSharesBefore: base.resultSharesBefore,
      resultSharesAfter: base.resultSharesAfter,
      fractionalCompensation: base.fractionalCompensation,
      fractionalCompensationCurrency: base.fractionalCompensationCurrency,
      actualPayout: base.actualPayout,
      actualPayoutCurrency: base.actualPayoutCurrency,
      // 预扣税比例：仅现金派息展示，由接口 taxRate（小数）精确换算成百分比
      withholdingTaxPercent: isDividend
          ? MSXCorporateActionApiRecord.taxPercentText(taxRate)
          : null,
      cancelReason: base.cancelReason,
      detail: MSXCorporateActionDetail(
        snapshotTime: snapshotAt == null
            ? null
            : MSXCorporateActionApiRecord.easternDateTime(snapshotAt!),
        sharesBefore: r.qtyBefore,
        sharesAfter: r.qtyAfter,
        avgCostBefore: avgPriceBefore,
        avgCostAfter: avgPriceAfter,
        exDate: r.exDate,
        suspendWindow: MSXCorporateActionApiRecord.easternWindow(
            r.haltStartAt, r.haltEndAt),
        // 合股：接口没有单独的整股字段，合股后的持仓数量就是整股数，碎股单独由 fractionQty 给出
        wholeSharesAfter: base.type == MSXCorporateActionType.reverseSplit
            ? r.qtyAfter
            : null,
        fractionalShares: fractionQty,
        fractionalReferencePrice: refPrice,
        fractionalCompensation: r.cashInLieuUsdt,
        fractionalCompensationCurrency:
            r.cashInLieuUsdt == null ? null : 'USDT',
        snapshotShares: r.snapshotQty,
        dividendPerShare: r.dividendPerShare,
        grossDividend: grossAmountUsd,
        withholdingTaxAmount: taxAmountUsd,
        expectedPayout: payout,
        expectedPayoutCurrency: payout == null ? null : 'USDT',
        payDate: r.payDate,
        // 到账时间：仅已完成的现金派息有值，按系统（本地）时区展示到秒
        arrivedAt: isDividend && isCompleted && payoutAt != null
            ? _localDateTime(payoutAt!)
            : null,
      ),
    );
  }

  /// 毫秒时间戳按系统本地时区格式化为 `yyyy-MM-dd HH:mm:ss`
  static String _localDateTime(int millis) {
    final t = DateTime.fromMillisecondsSinceEpoch(millis);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}-${two(t.month)}-${two(t.day)} '
        '${two(t.hour)}:${two(t.minute)}:${two(t.second)}';
  }
}
