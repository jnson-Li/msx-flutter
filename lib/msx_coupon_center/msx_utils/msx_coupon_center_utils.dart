import 'package:flutter/material.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';

// ──────────────────────────────────────────────
// 【RN 卡券中心】多语言内容解析工具（对应 RN 项目 src/views/card-center/utils）
// 与原生「我的卡券」页（本目录 MSXCouponCenterMainPage 系列）为两套独立实现，请勿混淆。
// ──────────────────────────────────────────────

/// 获取当前应用语言码（与 RN 的 getCurrentLang 对应）
Future<String> _getCurrentLang() async {
  final lang = await MSXLocalizationUtils().getCurrentLan();
  return lang;
}

/// 从多语言条目列表中，按优先级取出当前语言的文本。
/// 优先匹配当前语言 → 英语兜底 → 任意有内容条目
String? resolveLocalizedContent(
    List<MSXCouponLocalizedEntry> entries, String lang) {
  if (entries.isEmpty) return null;

  final matched =
      entries.where((e) => e.langKey == lang && e.content.isNotEmpty);
  if (matched.isNotEmpty) return matched.first.content;

  final enMatched =
      entries.where((e) => e.langKey == 'en' && e.content.isNotEmpty);
  if (enMatched.isNotEmpty) return enMatched.first.content;

  final any = entries.where((e) => e.content.isNotEmpty);
  return any.isNotEmpty ? any.first.content : null;
}

// ──────────────────────────────────────────────
// 卡券类型标题解析（对应 RN 的 resolveCardTypeLabel）
// ──────────────────────────────────────────────

/// 解析卡券显示标题。
/// 优先使用服务端多语言字段，否则按 couponType / trialFundType 返回本地文案。
/// 多语言取值（MMKV 存储的当前语言）异常时降级为本地文案，避免卡片标题渲染失败。
Future<String> resolveCouponTypeLabelAsync(
    MSXCouponModel item, BuildContext context) async {
  if (item.displayTitleLangs.isNotEmpty) {
    try {
      final lang = await _getCurrentLang();
      final localized = resolveLocalizedContent(item.displayTitleLangs, lang);
      if (localized != null && localized.isNotEmpty) return localized;
    } catch (error, stackTrace) {
      // 记录上下文后降级到本地文案，不影响列表渲染
      debugPrint(
          'resolveCouponTypeLabelAsync failed, rewardId=${item.rewardId}: '
          '$error\n$stackTrace');
    }
  }
  return resolveCouponTypeLabelSync(item, context);
}

/// 同步版本（lang 已获取时使用）
String resolveCouponTypeLabelWithLang(
    MSXCouponModel item, String lang, BuildContext context) {
  if (item.displayTitleLangs.isNotEmpty) {
    final localized = resolveLocalizedContent(item.displayTitleLangs, lang);
    if (localized != null && localized.isNotEmpty) return localized;
  }
  return resolveCouponTypeLabelSync(item, context);
}

/// 仅用本地化文案（不含多语言查找，用于快速渲染兜底）
String resolveCouponTypeLabelSync(MSXCouponModel item, BuildContext context) {
  // trialFundType 优先级更高
  final trialType = item.trialFundType ?? 0;
  if (trialType == 1) return context.l10n().coupon_center_type_contract_trial;
  if (trialType == 2)
    return context.l10n().coupon_center_type_contract_trial_agent;

  switch (item.couponType) {
    case MSXCouponType.spotFee:
      return context.l10n().coupon_center_type_spot_fee;
    case MSXCouponType.contractFee:
      return context.l10n().coupon_center_type_contract_fee;
    case MSXCouponType.contractTrial:
      return context.l10n().coupon_center_type_contract_trial;
    default:
      return '--';
  }
}

// ──────────────────────────────────────────────
// 来源标签解析（对应 RN 的 resolveSourceLabel）
// ──────────────────────────────────────────────

/// 解析卡券来源标签文案。
/// 3 = 活动，4 = 空投，其他用 sourceName 兜底。
String resolveSourceLabel(MSXCouponModel item, BuildContext context) {
  final sourceType = item.sourceType ?? 0;
  if (sourceType == MSXCouponSourceType.activity.value) {
    return context.l10n().coupon_center_source_activity;
  }
  if (sourceType == MSXCouponSourceType.airdrop.value) {
    return context.l10n().coupon_center_source_airdrop;
  }
  return item.sourceName ?? '--';
}

// ──────────────────────────────────────────────
// 时间戳格式化
// ──────────────────────────────────────────────

/// 将时间戳（秒或毫秒）格式化为 YYYY-MM-DD HH:mm，无效时返回 '--'
String formatCouponTimestamp(num? value) {
  if (value == null || value <= 0) return '--';
  final ms = value < 1e12 ? (value * 1000).toInt() : value.toInt();
  final dt = DateTime.fromMillisecondsSinceEpoch(ms);
  // 格式化：YYYY-MM-DD HH:mm
  final y = dt.year.toString().padLeft(4, '0');
  final mo = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  final h = dt.hour.toString().padLeft(2, '0');
  final mi = dt.minute.toString().padLeft(2, '0');
  return '$y-$mo-$d $h:$mi';
}

// ──────────────────────────────────────────────
// 面值格式化
// ──────────────────────────────────────────────

/// 截断小数（最多保留2位，去除尾部0）
String formatFaceValue(num? value) {
  if (value == null) return '--';
  // 保留最多2位小数，去尾零
  final str = value.toStringAsFixed(2);
  final d = double.tryParse(str) ?? value.toDouble();
  // 去除尾部 .0 或 .00
  if (d == d.truncateToDouble()) return d.toInt().toString();
  final parts = str.split('.');
  if (parts.length == 2) {
    final trimmed = parts[1].replaceAll(RegExp(r'0+$'), '');
    return trimmed.isEmpty ? parts[0] : '${parts[0]}.$trimmed';
  }
  return str;
}

// ──────────────────────────────────────────────
// 亏损抵扣比例格式化
// ──────────────────────────────────────────────

/// 将小数比例格式化为百分比字符串（如 0.5 → 50%）
String formatLossDeductRatio(num? value) {
  if (value == null) return '--';
  final n = value.toDouble();
  if (n > 0 && n <= 1) return '${(n * 100).toStringAsFixed(0)}%';
  return '${n.toStringAsFixed(0)}%';
}
