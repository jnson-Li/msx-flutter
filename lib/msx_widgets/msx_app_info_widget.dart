import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXAppInfoState extends StateNotifier<MSXAppInfo?> {
  MSXAppInfoState(super.state);

  void update(MSXAppInfo? info) {
    state = info;
  }
}

class MSXUserInfoState extends StateNotifier<MSXUserInfoModel?> {
  MSXUserInfoState(super.state);

  void update(MSXUserInfoModel? info) {
    state = info;
  }
}

class MSXAppInfoStatelessConsumer extends ConsumerWidget {
  const MSXAppInfoStatelessConsumer({super.key});

  _click() {
    MSXRequest().get(
        path: "/ex/spot/market/public/depth",
        queryParameters: {"limit": 50, "symbol": "btc_usdt"},
    ).then((value) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appInfo = ref.watch(appInfoProvider);
    final userInfo = ref.watch(appUserInfoProvider);

    return Column(
      children: [
        InkWell(
          onTap: _click,
          child: Text(appInfo?.themeMode ?? "null"),
        ),
        InkWell(child: Text(appInfo?.appChannel ?? "null")),
        Text(appInfo?.lang ?? "null"),
        Text(appInfo?.rootHost ?? "null"),
        Text(appInfo?.currency ?? "null"),
        Text(appInfo?.versionName ?? "null"),
        Text(appInfo?.versionCode ?? "null"),
        Text(appInfo?.packageId ?? "null"),
        Text(appInfo?.deviceId ?? "null"),
        Text(appInfo?.deviceName ?? "null"),
        Text(appInfo?.userAgent ?? "null"),
        Text(appInfo?.clientCode ?? "null"),
        Text(appInfo?.os ?? "null"),
        Text(
          appInfo?.envMode ?? "null",
          style: TextStyle(color: context.cvColors().textFirst),
        ),
        Text(context.l10n().red_packet),
        // Text(AppLocalizations.of(context)!.red_packet),
        Text(userInfo?.userId?.toString() ?? "null"),
        Text(userInfo?.userName ?? "null"),
        Text(userInfo?.token ?? "null"),
        const Text(kReleaseMode ? "release" : "Debug"),
        Image.asset(context.asset(MsximageAsset.assetPngMsxIconsMore))
      ],
    );
  }
}

class MSXNumberFormatTest extends StatelessWidget {
  const MSXNumberFormatTest({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Row(children: []);
  }
}
