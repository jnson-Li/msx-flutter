
import 'package:go_router/go_router.dart';

import 'package:msx/msx_application/msx_application_main_page.dart';

class MSXApplicationRouters {
  //跟单广场
  static const applicationMain = "/application_main";

  static final routersList = [
    GoRoute(
        path: applicationMain,
        builder: (context, state) {
          return const MSXJCApplicationPage();
        }),
  ];
}
