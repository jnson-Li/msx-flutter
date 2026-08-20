import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_common_export.dart';

class MSXFavSpotEmptyPopupWidget extends StatelessWidget {
  const MSXFavSpotEmptyPopupWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        context.push(
          MSXWalletMainRouters.homeSearchPage(fromPageName: 'markets_search'),
        );
      },
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        // SvgPicture.asset(context.asset("assets/quota/optional_empty_icon.svg")),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
          child: Text(
            context.l10n().add_optional,
            style: context.font16().copyWith(color: context.cvColors().main),
          ),
        ),
      ]),
    );
  }
}
