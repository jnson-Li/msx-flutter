import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

class MSXFavEditListHeader extends StatelessWidget {
  const MSXFavEditListHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: MSXUIConstants.px_16,
        ),
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: Text(
                context.l10n().market,
                style: context.cvColors().textThird.s12W400,
              ),
            ),
            Expanded(
              flex: 1,
              child: Container(
                alignment: Alignment.centerLeft,
                child: Text(
                  context.l10n().topping,
                  style: context.cvColors().textThird.s12W400,
                  textAlign: TextAlign.start,
                ),
              ),
            ),
            Text(
              context.l10n().drag,
              style: context.cvColors().textThird.s12W400,
              textAlign: TextAlign.end,
            ),
          ],
        ),
      ),
    );
  }
}
