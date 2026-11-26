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
// 【RN 卡券中心】单张卡券卡片组件（锯齿票券样式，对应 RN 项目 src/views/card-center 的 CardCouponItem）
// 与原生「我的卡券」页（本目录 MSXCouponCenterMainPage 系列）为两套独立实现，请勿混淆。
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 标题依赖本地化，需在依赖可读取后解析，并响应语言切换。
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
    final colors = context.cvColors();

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
        // 领取态：主按钮随主题切换深浅色
        actionLabel = context.l10n().coupon_center_activate_btn;
        actionEnabled = true;
        actionBgColor = colors.btnPrimary;
        actionTextColor = colors.btnTextPrimary;
        break;
      case MSXCouponStatus.usable:
        // 去使用态：次按钮与领取态形成层级区分
        actionLabel = context.l10n().coupon_center_to_use;
        actionEnabled = true;
        actionBgColor = colors.btnSoft;
        actionTextColor = colors.textFirst;
        break;
      default:
        // 过期 / 发放失败 / 待生效等不可操作状态：禁用胶囊按钮
        actionLabel = item.status == MSXCouponStatus.distributeFailed
            ? context.l10n().coupon_center_distribute_failed_btn
            : context.l10n().coupon_center_expired_btn;
        actionEnabled = false;
        actionBgColor = colors.btnSoft;
        actionTextColor = colors.textDisable;
    }

    // 面值 / 单位颜色：过期样式下弱化为灰色
    final Color amountColor =
        isExpiredStyle ? colors.textSecond : colors.colorBlack;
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
                                // 标题与主体底色共同随主题切换。
                                style: colors.textFirst.s14W500,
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
                                      colors.textSecond,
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

/// 左右底图与内容共用 212:2:144 比例，分隔缝始终透出页面背景。
/// 有效票根保持品牌绿；失效票根与主体底色随主题切换，并保留装饰层次。
class _CouponCardBackground extends StatelessWidget {
  final bool isExpiredStyle;

  const _CouponCardBackground({required this.isExpiredStyle});

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 212,
          child: SvgPicture.asset(
            'assets/images/coupon_center/coupon_left.svg',
            fit: BoxFit.fill,
            colorFilter: ColorFilter.mode(
                colors.containerDisable, BlendMode.srcIn),
          ),
        ),
        const Spacer(flex: 2),
        Expanded(
          flex: 144,
          child: SvgPicture.asset(
            'assets/images/coupon_center/coupon_right.svg',
            fit: BoxFit.fill,
            colorMapper: isExpiredStyle
                ? _CouponStubColorMapper(
                    background: colors.containerDisable,
                    circle: colors.container,
                    diamond: colors.containerDisable,
                  )
                : null,
          ),
        ),
      ],
    );
  }
}

/// 分别映射失效票根的底色、圆形和菱形，避免整体染色抹掉装饰。
class _CouponStubColorMapper extends ColorMapper {
  const _CouponStubColorMapper({
    required this.background,
    required this.circle,
    required this.diamond,
  });

  final Color background;
  final Color circle;
  final Color diamond;

  @override
  Color substitute(String? id, String elementName, String attributeName,
      Color color) {
    switch (id) {
      case 'coupon-background':
        return background;
      case 'coupon-circle':
        return circle;
      case 'coupon-diamond':
        return diamond;
      default:
        return color;
    }
  }
}

// ──────────────────────────────────────────────
// Skeleton 加载占位
// ──────────────────────────────────────────────

/// 卡券卡片骨架屏，加载数据时展示。
///
/// 与正式卡片同构：锯齿底形使用主题卡片色，内容位用 shimmer 占位块。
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
            Positioned.fill(
              // SVG 原始填充为浅色，仅骨架底图统一映射为当前主题的卡片色。
              child: ColorFiltered(
                colorFilter: ColorFilter.mode(
                    context.cvColors().containerDisable, BlendMode.srcIn),
                child: const _CouponCardBackground(isExpiredStyle: true),
              ),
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
