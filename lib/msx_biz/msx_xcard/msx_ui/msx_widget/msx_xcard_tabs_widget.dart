import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_auth_transactions_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_records_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_transaction_preview.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_cashback_records_widget.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_tabs_indicator.dart';

class MSXXCardTabsWidget extends StatelessWidget {
  const MSXXCardTabsWidget({Key? key}) : super(key: key);

  static const Key tabsContainerKey = Key('xcard_tabs_container');
  static const Color lightBottomBorderColor = Color(0xFFEBEDF1);
  static const Color darkBottomBorderColor = Color(0xFF2B2E33);

  /// 解析当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness、MSXAppInfoManager 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    final themeBrightness = Theme.of(context).brightness;
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return themeBrightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  /// 解析当前上下文对应的双主题色板
  MSXColors _resolveThemeColors(BuildContext context, {required bool isDark}) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return isDark ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDarkTheme(context);
    final colors = _resolveThemeColors(context, isDark: isDark);

    return Container(
      key: tabsContainerKey,
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? darkBottomBorderColor : lightBottomBorderColor,
            width: 1.0,
          ),
        ),
      ),
      child: TabBar(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        isScrollable: true,
        labelPadding: const EdgeInsets.symmetric(horizontal: 8.0),
        indicator: FixedUnderlineTabIndicator(
          width: 16.0,
          height: 3.0,
          color: colors.textFirst, // match text color
        ),
        labelColor: colors.textFirst,
        unselectedLabelColor: colors.textSecond,
        labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        unselectedLabelStyle:
            const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        dividerColor: Colors.transparent,
        tabAlignment: TabAlignment.start,
        tabs: [
          Tab(text: context.l10n().xcard_auth_transactions),
          Tab(text: context.l10n().xcard_transaction_records),
          Tab(text: context.l10n().xcard_card_cashback),
        ],
      ),
    );
  }
}

class MSXXCardTabsViewWidget extends StatelessWidget {
  const MSXXCardTabsViewWidget({Key? key, this.onTransactionSelected})
      : super(key: key);

  final ValueChanged<MSXXCardTransactionPreviewData>? onTransactionSelected;

  @override
  Widget build(BuildContext context) {
    return TabBarView(
      children: [
        _buildAuthTransactionsContent(context),
        _buildTransactionRecordsContent(context),
        _buildCardCashbackContent(context),
      ],
    );
  }

  Widget _buildAuthTransactionsContent(BuildContext context) {
    return Obx(() {
      final controller = Get.find<MSXXcardController>();
      if (controller.cardList.isEmpty) {
        return MSXXCardEmptyListPlaceholder(title: context.l10n().no_data);
      }
      final activeCard = controller.cardList[controller.activeCardIndex.value];
      final cardNo = activeCard['card_no']?.toString();
      if (cardNo == null || cardNo.isEmpty) {
        return MSXXCardEmptyListPlaceholder(title: context.l10n().no_data);
      }
      return MSXXCardAuthTransactionsWidget(
        key: ValueKey('auth_transactions_$cardNo'),
        cardNo: cardNo,
      );
    });
  }

  Widget _buildTransactionRecordsContent(BuildContext context) {
    return Obx(() {
      final controller = Get.find<MSXXcardController>();
      if (controller.cardList.isEmpty) {
        return MSXXCardEmptyListPlaceholder(title: context.l10n().no_data);
      }
      final activeCard = controller.cardList[controller.activeCardIndex.value];
      final cardNo = activeCard['card_no']?.toString();
      if (cardNo == null || cardNo.isEmpty) {
        return MSXXCardEmptyListPlaceholder(title: context.l10n().no_data);
      }
      return MSXXCardTransactionRecordsWidget(
        key: ValueKey('transaction_records_$cardNo'),
        cardNo: cardNo,
        onTransactionSelected: onTransactionSelected,
      );
    });
  }

  Widget _buildCardCashbackContent(BuildContext context) {
    return Obx(() {
      final controller = Get.find<MSXXcardController>();
      if (controller.cardList.isEmpty) {
        return MSXXCardEmptyListPlaceholder(title: context.l10n().no_data);
      }
      final activeCard = controller.cardList[controller.activeCardIndex.value];
      final cardNo = activeCard['card_no']?.toString();
      if (cardNo == null || cardNo.isEmpty) {
        return MSXXCardEmptyListPlaceholder(title: context.l10n().no_data);
      }
      return MSXXCardCashbackRecordsWidget(
        key: ValueKey('cashback_records_$cardNo'),
        cardNo: cardNo,
      );
    });
  }
}

/// XCard 与全球速汇底部 Tab 列表统一空数据占位组件：
/// - 大小与位置对齐全球速汇底部列表（高度 220 居中容器 + 56x56 图标 + 10px 间距 + 14px 提示文案）；
/// - 图标颜色对齐 XCard 空状态规范（通过 MSXEmptyColorMapper 动态映射浅色/深色主题线条、纸面、底纹与品牌色）。
class MSXXCardEmptyListPlaceholder extends StatelessWidget {
  final String title;

  const MSXXCardEmptyListPlaceholder({
    Key? key,
    required this.title,
  }) : super(key: key);

  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return Theme.of(context).brightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  MSXColors _resolveColors(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    if (inherited != null) {
      return inherited.theme.colors;
    }
    return _isDarkTheme(context) ? MSXColors.dark() : MSXColors.light();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _resolveColors(context);
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        height: 220,
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/images/empty/order.svg',
              width: 56,
              height: 56,
              colorMapper: MSXEmptyColorMapper(
                ink: colors.textFirst,
                paper: colors.bgFirst,
                mark: colors.layerCard,
                brand: colors.primary,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: context.font14().copyWith(
                    color: colors.textDisable,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
