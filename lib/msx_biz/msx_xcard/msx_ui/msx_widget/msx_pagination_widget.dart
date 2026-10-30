import 'package:msx/msx_common/msx_common_export.dart';

class MSXPaginationWidget extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final ValueChanged<int> onPageChanged;

  const MSXPaginationWidget({
    Key? key,
    required this.currentPage,
    required this.totalPages,
    required this.onPageChanged,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (totalPages <= 0) return const SizedBox();

    List<Widget> pageItems = [];

    // Left Arrow
    pageItems.add(_buildArrow(
      context,
      icon: Icons.chevron_left,
      enabled: currentPage > 1,
      onTap: () {
        if (currentPage > 1) {
          onPageChanged(currentPage - 1);
        }
      },
    ));

    // Page Numbers logic
    // Show 1, 2, 3, ..., N
    // Max 5 visible items before/after ellipses
    List<int> pagesToShow = [];
    if (totalPages <= 5) {
      for (int i = 1; i <= totalPages; i++) {
        pagesToShow.add(i);
      }
    } else {
      if (currentPage <= 3) {
        pagesToShow = [1, 2, 3, 4, -1, totalPages];
      } else if (currentPage >= totalPages - 2) {
        pagesToShow = [
          1,
          -1,
          totalPages - 3,
          totalPages - 2,
          totalPages - 1,
          totalPages
        ];
      } else {
        pagesToShow = [
          1,
          -1,
          currentPage - 1,
          currentPage,
          currentPage + 1,
          -1,
          totalPages
        ];
      }
    }

    for (int p in pagesToShow) {
      if (p == -1) {
        pageItems.add(_buildEllipsis(context));
      } else {
        pageItems.add(_buildPageItem(context, p));
      }
    }

    // Right Arrow
    pageItems.add(_buildArrow(
      context,
      icon: Icons.chevron_right,
      enabled: currentPage < totalPages,
      onTap: () {
        if (currentPage < totalPages) {
          onPageChanged(currentPage + 1);
        }
      },
    ));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: pageItems,
      ),
    );
  }

  Widget _buildArrow(BuildContext context,
      {required IconData icon,
      required bool enabled,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 32,
        height: 32,
        margin: const EdgeInsets.symmetric(horizontal: 4.0),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 20,
          color: enabled
              ? context.cvColors().textFirst
              : context.cvColors().textThird,
        ),
      ),
    );
  }

  /// 构建底部分页器页码项：当前选中页码圆形背景色在浅色模式下为 #F2F4F6、深色模式下为 #2B2E33，文字颜色统一使用默认黑白色（textFirst）
  Widget _buildPageItem(BuildContext context, int page) {
    final bool isActive = page == currentPage;
    final bool isDark =
        Theme.of(context).brightness == Brightness.dark || Get.isDarkMode;
    final Color activeBgColor =
        isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6);

    return GestureDetector(
      onTap: () {
        if (!isActive) onPageChanged(page);
      },
      child: Container(
        width: 32,
        height: 32,
        margin: const EdgeInsets.symmetric(horizontal: 4.0),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? activeBgColor : Colors.transparent,
          shape: BoxShape.circle,
        ),
        child: Text(
          page.toString(),
          style: context.font14().copyWith(
                color: context.cvColors().textFirst,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
        ),
      ),
    );
  }

  Widget _buildEllipsis(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      child: Text(
        '...',
        style: context.font14().copyWith(
              color: context.cvColors().textSecond,
            ),
      ),
    );
  }
}
