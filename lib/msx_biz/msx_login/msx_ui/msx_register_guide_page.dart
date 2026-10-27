import 'dart:async';
import 'dart:io';

import 'package:msx/msx_widgets/msx_app_logo_name.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_third_party_register_event.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:mmkv/mmkv.dart';

import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_untils/msx_gt4_utils.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';

/// 注册引导页面
class MSXRegisterGuidePagePage extends StatefulWidget {
  const MSXRegisterGuidePagePage({super.key});

  @override
  MSXRegisterGuidePagePageState createState() =>
      MSXRegisterGuidePagePageState();
}

class MSXRegisterGuidePagePageState extends State<MSXRegisterGuidePagePage> {
  MMKV mmkvStorage = MMKV.defaultMMKV();
  StreamSubscription? _registerSuccessSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).unfocus();
    });
    _registerSuccessSub =
        eventBus.on<MSXThirdPartyRegisterSuccessEvent>().listen((event) {
      if (!mounted) return;
      final currentTime = DateTime.now().millisecondsSinceEpoch;
      mmkvStorage.encodeInt(kRegisterGuideTimestamp, currentTime);
      context.go(MSXRouterManifest.mainPage);
    });
  }

  @override
  void dispose() {
    MSXDioWrapper.hasInLoginPage = false;
    MSXLoginRouters.hasInLoginPage = false;
    _registerSuccessSub?.cancel();
    MSXGt4Utils().close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      extendBodyBehindAppBar: true,
      backgroundColor: context.cvColors().bgStaticTertiaryBlack,
      body: _getBody(context),
    );
  }

  Widget _getBody(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    return Stack(
      children: [
        const Align(
          // alignment: const Alignment(0, -0.3),
          alignment: Alignment.center,
          child: MSXAppLogoName(darkBackground: true),
        ),
        SafeArea(
          child: Stack(
            children: [
              Positioned(
                  bottom: Platform.isIOS ? 50 : 16,
                  child: InkWell(
                    onTap: () {
                      int currentTime = DateTime.now().millisecondsSinceEpoch;
                      mmkvStorage.encodeInt(
                          kRegisterGuideTimestamp, currentTime);
                      mmkvStorage.encodeInt(
                          kIsFromRegisterGuideKey, 1);
                      context.go(MSXRouterManifest.mainPage);
                    },
                    child: SizedBox(
                      width: screenSize.width,
                      child: Text(context.l10n().register_guide_skip,
                          textAlign: TextAlign.center,
                          style: context
                              .cvColors()
                              .textThird
                              .s14W500
                              .copyWith(decoration: TextDecoration.underline)),
                    ),
                  )),
              Positioned(
                bottom: Platform.isIOS ? 94 : 60,
                child: Container(
                  width: screenSize.width - 40,
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  child: MSXCommonButton(
                    context.l10n().login,
                    enableBackgroundColor: const Color(0XFF38393D),
                    textStyle: context.cvColors().white.s16W500,
                    onTap: () {
                      MSXLoginRouters.startLoginPage(context);
                    },
                  ),
                ),
              ),
              Positioned(
                bottom: Platform.isIOS ? 154 : 120,
                child: Container(
                  width: screenSize.width - 40,
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  child: MSXCommonButton(
                    context.l10n().jc_register,
                    // enableBackgroundColor: context.cvColors().main,
                    // textStyle: context.cvColors().white.s16W500,
                    onTap: () {
                      MSXLoginRouters.startRegisterPage(context);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
