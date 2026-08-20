import 'package:qr_flutter/qr_flutter.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXTestCenterPage extends ConsumerStatefulWidget {
  const MSXTestCenterPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSXTestCenterPageState();
}

class MSXTestCenterPageState extends ConsumerState<MSXTestCenterPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MSXJCAppBar(
        title: "测试中心",
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: 260,
          height: 260,
          child: QrImageView(
            data: MSXUserInfoManager().isLogin() == true
                ? "&&tokenLogin:${MSXUserInfoManager().getUserInfo()?.token}"
                : "",
            backgroundColor: Colors.white,
          ),
        ),
      ),
    );
  }
}
