import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:text_scroll/text_scroll.dart';

/// 公司行动类型。目前横幅仅覆盖拆股与合股，派息等类型后续按需扩展。
enum MSXCorporateActionNoticeType {
  /// 拆股，例如 1:10
  split,

  /// 合股，例如 10:1
  reverseSplit,
}

/// 公司行动提醒横幅（Figma「Alert 吸顶警示」）。
///
/// 拆股与合股共用同一组件：高度 32（上下内边距 8 + 单行 16），左右内边距 16，
/// 12 号常规字体单行跑马灯展示（超出宽度时循环滚动，不显示省略号）。背景色、文字色取自主题，
/// 自动适配亮暗色；文案由本地化资源按类型选择，公司名、代码、时间和比例均由调用方传入。
class MSXCorporateActionNoticeBanner extends StatelessWidget {
  const MSXCorporateActionNoticeBanner({
    super.key,
    required MSXCorporateActionNoticeType this.type,
    required String this.companyName,
    required String this.symbol,
    required String this.executeTime,
    required String this.ratio,
  }) : text = null;

  /// 直接展示服务端已生成的完整文案（C-4 的 `banner.text`），不再按类型拼接本地化模板。
  /// 样式、高度和跑马灯行为与模板用法完全一致。
  const MSXCorporateActionNoticeBanner.text({
    super.key,
    required String this.text,
  })  : type = null,
        companyName = null,
        symbol = null,
        executeTime = null,
        ratio = null;

  /// 服务端下发的完整文案；非空时优先于模板参数
  final String? text;

  /// 公司行动类型，决定使用拆股还是合股文案
  final MSXCorporateActionNoticeType? type;

  /// 公司名称，例如「苹果」
  final String? companyName;

  /// 股票代码，例如「AAPL」
  final String? symbol;

  /// 美东时间的执行时间，由调用方按当前语言格式化，例如「2026年10月13日 04:00」
  final String? executeTime;

  /// 拆合股比例，例如「1:10」「10:1」，由调用方传入完整展示文本
  final String? ratio;

  /// 完整提醒文案：优先使用服务端文案，否则按类型从本地化资源拼接
  String _message(BuildContext context) {
    final direct = text;
    if (direct != null) return direct;
    final l10n = context.l10n();
    switch (type!) {
      case MSXCorporateActionNoticeType.split:
        return l10n.corporate_action_split_notice(
          companyName!,
          symbol!,
          executeTime!,
          ratio!,
        );
      case MSXCorporateActionNoticeType.reverseSplit:
        return l10n.corporate_action_reverse_split_notice(
          companyName!,
          symbol!,
          executeTime!,
          ratio!,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    // 横幅容器：通栏浅橙（暗色为深橙）底色，内容区左右 16、上下 8
    return Container(
      width: double.infinity,
      color: colors.bgOrange,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      // 提醒文案：单行跑马灯。文案超出可用宽度时自动循环向左滚动，
      // 放得下时保持静止；不使用省略号，也不做渐隐边（设计稿无此效果）。
      child: TextScroll(
        _message(context),
        mode: TextScrollMode.endless,
        velocity: const Velocity(pixelsPerSecond: Offset(30, 0)),
        delayBefore: const Duration(seconds: 1),
        pauseBetween: const Duration(milliseconds: 600),
        intervalSpaces: 10,
        style: colors.textFirst.s12W400,
        textAlign: TextAlign.left,
        selectable: false,
      ),
    );
  }
}
