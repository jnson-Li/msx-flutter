import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXFavEditListHeader extends StatelessWidget {
  const MSXFavEditListHeader({super.key});

  /// 右侧「置顶 / 排序」列宽，与列表 cell 操作区对齐
  static const double actionColumnWidth = 134;

  @override
  Widget build(BuildContext context) {
    // 表头：高 36、左右 16；左侧币种，右侧 134 内置顶/排序各半右对齐
    return SizedBox(
      height: MSXUIConstants.px_36,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_16,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                context.l10n().c2c_currency,
                style: context.cvColors().textThird.s12W400,
              ),
            ),
            SizedBox(
              width: actionColumnWidth,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n().topping,
                      style: context.cvColors().textThird.s12W400,
                      textAlign: TextAlign.end,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      context.l10n().copytrade_sort,
                      style: context.cvColors().textThird.s12W400,
                      textAlign: TextAlign.end,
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
