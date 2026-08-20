import 'package:flutter/material.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_search_service.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';

import '../../../msx_manager/msx_user_info_manager.dart';

class MSXHomeSearchView extends StatefulWidget {
  const MSXHomeSearchView({
    Key? key,
    required this.onTap,
  }) : super(key: key);
  final VoidCallback onTap;

  @override
  State<MSXHomeSearchView> createState() => MSXHomeSearchViewState();
}

class MSXHomeSearchViewState extends State<MSXHomeSearchView> {
  late MSXHomeSearchService controller;

  void initState() {
    super.initState();
    try {
      if (!Get.isRegistered<MSXHomeSearchService>()) {
        controller = Get.put(MSXHomeSearchService(), permanent: true);
      } else {
        controller = Get.find<MSXHomeSearchService>();
      }
    } catch (e) {
      controller = Get.put(MSXHomeSearchService(), permanent: true);
    }
    _setup();
  }

  void dispose() {
    super.dispose();
    Get.delete<MSXHomeSearchService>();
  }

  void _setup() {}

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      margin: const EdgeInsets.only(
        // top: 16,
        left: 16 - 4,
        right: 20 - 4,
      ),
      padding: const EdgeInsets.only(left: 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        color:
            MSXUserInfoManager().isLogin() ? context.cvColors().bgInput : context.cvColors().bgInput.withValues(alpha: 0.5),
        // color: context.cvColors().red,
      ),
      child: InkWell(
        onTap: () {
          // 添加搜索首页埋点
          MSXHomeEventsTracker.trackSearchBoxClick(
            subTab: MSXHomeEventProperties.subTabExchange,
          );
          widget.onTap();
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxHomeSearch, noDark: true),
              height: 16,
              colorFilter: ColorFilter.mode(
                context.cvColors().textThird,
                BlendMode.srcATop,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.l10n().wallet_search_market,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MSXUserInfoManager().isLogin()
                    ? context.cvColors().textDisable.s14W500.copyWith(height: 1.3)
                    : context.cvColors().textFirst.s14W500.copyWith(height: 1.3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/*
Obx(() => Text(
controller.searchHitText.value.length > 0
    ? controller.searchHitText.value
    : context.l10n().wallet_search_market,
maxLines: 1,
overflow: TextOverflow.ellipsis,
style: TextStyle(
  color: context.cvColors().textDisable,
  fontSize: 14,
),
)),*/
