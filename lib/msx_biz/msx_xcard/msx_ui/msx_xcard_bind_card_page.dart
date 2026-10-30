
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_activation_widget.dart';

class MSXXCardBindCardPage extends StatelessWidget {
  const MSXXCardBindCardPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.l10n().xcard_bind_card,
          style: context.font18().copyWith(
                fontWeight: FontWeight.w500,
                color: context.cvColors().textFirst,
              ),
        ),
        backgroundColor: context.cvColors().bgFirst,
        elevation: 0,
        iconTheme: IconThemeData(color: context.cvColors().textFirst),
      ),
      backgroundColor: context.cvColors().bgFirst,
      body: const SafeArea(
        child: MSXXCardActivationWidget(),
      ),
    );
  }
}
