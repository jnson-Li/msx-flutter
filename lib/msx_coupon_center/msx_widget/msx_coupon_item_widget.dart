import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_coupon_center/msx_model/msx_coupon_model.dart';
import 'package:msx/msx_coupon_center/msx_utils/msx_coupon_center_utils.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_theme/msx_typography.dart';

// ──────────────────────────────────────────────
// 单张卡券卡片组件（锯齿票券样式）
// ──────────────────────────────────────────────

/// 卡券列表单项。按设计稿 358x128 锯齿票券样式渲染：
/// 左侧主体（标题、来源标签、有效期）+ 右侧票根（面值、单位、操作按钮）。
///
/// [item.status] 决定票根颜色与按钮状态：
/// - 待领取 / 去使用：绿色票根 + 可点击胶囊按钮；
/// - 其余状态（过期 / 发放失败 / 待生效）：灰色票根 + 失效印章 + 禁用按钮。
class MSXCouponItemWidget extends StatefulWidget {
  final MSXCouponModel item;

  /// 点击操作按钮（激活 / 去使用）
  final ValueChanged<MSXCouponModel>? onPressAction;

  /// 点击信息图标（打开详情 Sheet）
  final ValueChanged<MSXCouponModel>? onPressInfo;

  const MSXCouponItemWidget({
    super.key,
    required this.item,
    this.onPressAction,
    this.onPressInfo,
  });

  @override
  State<MSXCouponItemWidget> createState() => _MSXCouponItemWidgetState();
}

class _MSXCouponItemWidgetState extends State<MSXCouponItemWidget> {
  /// 已解析的多语言标题（异步加载）
  String? _resolvedTitle;

  @override
  void initState() {
    super.initState();
    _resolveTitle();
  }

  @override
  void didUpdateWidget(MSXCouponItemWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.rewardId != widget.item.rewardId) {
      _resolveTitle();
    }
  }

  /// 异步解析多语言标题，解析后刷新 UI
  Future<void> _resolveTitle() async {
    if (!mounted) return;
    final title = await resolveCouponTypeLabelAsync(widget.item, context);
    if (mounted) {
      setState(() => _resolvedTitle = title);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;

    // 可用态（待领取 / 去使用）票根为绿色，其余状态统一按过期样式展示（灰票根 + 印章）
    final bool isGreenStub = item.status == MSXCouponStatus.toActivate ||
        item.status == MSXCouponStatus.usable;
    final bool isExpiredStyle = !isGreenStub;

    // ── 按状态映射操作按钮文案与配色 ────────────
    final String actionLabel;
    final bool actionEnabled;
    final Color actionBgColor;
    final Color actionTextColor;

    switch (item.status) {
      case MSXCouponStatus.toActivate:
        // 领取态：深色胶囊按钮
        actionLabel = context.l10n().coupon_center_activate_btn;
        actionEnabled = true;
        actionBgColor = const Color(0xFF18191C);
        actionTextColor = const Color(0xFFF2F4F6);
        break;
      case MSXCouponStatus.usable:
        // 去使用态：浅灰胶囊按钮
        actionLabel = context.l10n().coupon_center_to_use;
        actionEnabled = true;
        actionBgColor = const Color(0xFFF2F4F6);
        actionTextColor = const Color(0xFF0D0E0F);
        break;
      default:
        // 过期 / 发放失败 / 待生效等不可操作状态：禁用胶囊按钮
        actionLabel = item.status == MSXCouponStatus.distributeFailed
            ? context.l10n().coupon_center_distribute_failed_btn
            : context.l10n().coupon_center_expired_btn;
        actionEnabled = false;
        actionBgColor = const Color(0xFFF0F2F5);
        actionTextColor = const Color(0xFF87909F);
    }

    // 面值 / 单位颜色：过期样式下弱化为灰色
    final Color amountColor =
        isExpiredStyle ? const Color(0xFF87909F) : const Color(0xFF000000);
    // 是否展示货币单位
    final bool hasUnit = item.rewardUnit != null && item.rewardUnit!.isNotEmpty;

    // 来源标签 / 有效期 / 卡券类型标题（同步兜底 + 异步更新）
    final sourceLabel = resolveSourceLabel(item, context);
    final expireText = formatCouponTimestamp(item.expireAt);
    final typeLabel =
        _resolvedTitle ?? resolveCouponTypeLabelSync(item, context);

    // 卡片整体：固定 358:128 宽高比，SVG 资源提供锯齿票券底形，
    // 内容按 主体 212 : 分隔缝 2 : 票根 144 三栏分布
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: AspectRatio(
        aspectRatio: 358 / 128,
        child: Stack(
          children: [
            Positioned.fill(
              child: _CouponCardBackground(isExpiredStyle: isExpiredStyle),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // ── 主体内容区：标题行、来源标签、有效期，整列垂直居中 ──
                Expanded(
                  flex: 212,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12, right: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 标题行：单行截断 + 信息图标（打开详情 Sheet）
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                typeLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.cvColors().textFirst.s14W500,
                              ),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => widget.onPressInfo?.call(item),
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: SvgPicture.asset(
                                  context.asset(
                                      MsximageAsset
                                          .assetSvgMsxIdentityAddressCirclefilledInfo,
                                      noDark: true),
                                  width: 16,
                                  height: 16,
                                  colorFilter: ColorFilter.mode(
                                      context.cvColors().textThird,
                                      BlendMode.srcIn),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        // 来源标签：纯文本，单行截断
                        Text(
                          sourceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.cvColors().textSecond.s12W400,
                        ),
                        const SizedBox(height: 9),
                        // 有效期：标签与日期同色，单行截断
                        Text(
                          context.l10n().coupon_center_validity_label +
                              expireText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.cvColors().textSecond.s12W400,
                        ),
                      ],
                    ),
                  ),
                ),
                // 分隔缝：透出页面背景，形成撕裂线效果
                const Spacer(flex: 2),
                // ── 票根区：面值、货币单位、操作胶囊按钮，水平垂直居中 ──
                Expanded(
                  flex: 144,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 面值数字
                      Text(
                        formatFaceValue(item.faceValue),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 22,
                          height: 1.2,
                          fontWeight: MSXFontWeightXT.medium2,
                          color: amountColor,
                        ),
                      ),
                      // 货币单位（仅当有 rewardUnit 时显示）
                      if (hasUnit) ...[
                        const SizedBox(height: 7),
                        Text(
                          item.rewardUnit!.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.2,
                            fontWeight: MSXFontWeightXT.medium,
                            color: amountColor,
                          ),
                        ),
                      ],
                      const SizedBox(height: 5),
                      // 操作按钮：97x31 胶囊，禁用态不响应点击
                      GestureDetector(
                        onTap: actionEnabled
                            ? () => widget.onPressAction?.call(item)
                            : null,
                        child: Container(
                          width: 97,
                          height: 31,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: actionBgColor,
                            borderRadius: BorderRadius.circular(15.5),
                          ),
                          child: Text(
                            actionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: MSXFontWeightXT.medium,
                              color: actionTextColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────
// 卡券 SVG 底图
// ──────────────────────────────────────────────

/// 用设计提供的左右 SVG 拼出票券底图，失效态仅替换右侧票根颜色。
class _CouponCardBackground extends StatelessWidget {
  final bool isExpiredStyle;

  const _CouponCardBackground({required this.isExpiredStyle});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 212,
          child: SvgPicture.asset(
            'assets/images/coupon_center/coupon_left.svg',
            fit: BoxFit.fill,
          ),
        ),
        Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          child: ColorFiltered(
            colorFilter: isExpiredStyle
                ? const ColorFilter.mode(Color(0xFFF0F2F5), BlendMode.srcIn)
                : const ColorFilter.mode(Colors.transparent, BlendMode.dst),
            child: SvgPicture.asset(
              'assets/images/coupon_center/coupon_right.svg',
              width: 144,
              fit: BoxFit.fill,
            ),
          ),
        ),
      ],
    );
  }
}

// ──────────────────────────────────────────────
// Skeleton 加载占位
// ──────────────────────────────────────────────

/// 卡券卡片骨架屏，加载数据时展示。
///
/// 与正式卡片同构：同一锯齿底形（灰票根），内容位用 shimmer 占位块。
class MSXCouponItemSkeleton extends StatelessWidget {
  const MSXCouponItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: AspectRatio(
        aspectRatio: 358 / 128,
        child: Stack(
          children: [
            const Positioned.fill(
              child: _CouponCardBackground(isExpiredStyle: true),
            ),
            Row(
              children: [
                // 主体内容骨架：标题行、来源标签、有效期占位
                Expanded(
                  flex: 212,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12, right: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(width: 140, height: 16)
                            .intoShimmer(context),
                        const SizedBox(height: 9),
                        const SizedBox(width: 64, height: 12)
                            .intoShimmer(context),
                        const SizedBox(height: 9),
                        const SizedBox(width: 120, height: 12)
                            .intoShimmer(context),
                      ],
                    ),
                  ),
                ),
                // 分隔缝与正式卡片保持一致
                const Spacer(flex: 2),
                // 票根骨架：面值与操作按钮占位
                Expanded(
                  flex: 144,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(width: 60, height: 24)
                          .intoShimmer(context),
                      const SizedBox(height: 10),
                      const SizedBox(width: 97, height: 31)
                          .intoShimmer(context),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
