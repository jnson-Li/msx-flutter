import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXResetTitleWidget extends StatelessWidget {
  const MSXResetTitleWidget({super.key, this.isMainPage = false});

  final bool isMainPage;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 20, vertical: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isMainPage
                ? context.l10n().reset_main_title
                : context.l10n().tfa_reset_auth,
            style: context.font28().copyWith(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 12),
          Text(
            isMainPage
                ? context.l10n().reset_main_tip
                : context.l10n().tfa_reset_auth_tip2,
            style: context.cvColors().textSecond.s14W400,
          ),
        ],
      ),
    );
  }
}
