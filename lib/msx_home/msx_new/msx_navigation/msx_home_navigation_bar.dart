import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/msx_home/msx_new/msx_navigation/msx_home_navigation_controller.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';

import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home/msx_new/msx_subview/msx_home_search_view.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_untils/msx_mmkv_prefrence.dart';

class MSXHomeNavigationBar extends StatefulWidget implements PreferredSizeWidget {
  static MSXHomeNavigationController? myController;

  const MSXHomeNavigationBar(
      {super.key,
      this.bgOpacity = 1,
      this.unreadNoticeNum,
      this.imUnreadImNum,
      this.onUser,
      this.onSearch,
      this.onScan,
      this.onHelp,
      this.onNotice,
      this.onChangedModel,
      required this.currentModeType});

  /// 背景色
  final double bgOpacity;

  /// 扫描
  final VoidCallback? onScan;

  /// 客服
  final VoidCallback? onHelp;

  /// 通知
  final VoidCallback? onNotice;

  /// 未读站内信条数
  final int? unreadNoticeNum;

  /// im 消息未读数量
  final int? imUnreadImNum;

  /// 用户中心
  final VoidCallback? onUser;

  // /// 搜索
  final VoidCallback? onSearch;

  /// change Home Mode
  final VoidCallback? onChangedModel;

  final MSXHomeModeSelectionType currentModeType;

  @override
  State<MSXHomeNavigationBar> createState() => MSXHomeBarState();

  @override
  Size get preferredSize {
    return Size.fromHeight(Platform.isAndroid ? 50.0 : 44.0);
  }
}

class MSXHomeBarState extends State<MSXHomeNavigationBar> {
  MSXMMKVPreferences _mmkv = kGlobalRef.read(mmkvPreferenceProvider);
  late final MSXHomeNavigationController controller;

  @override
  void initState() {
    super.initState();
    // 获取已初始化的控制器实例
    if (!Get.isRegistered<MSXHomeNavigationController>()) {
      controller = Get.put(MSXHomeNavigationController(), permanent: true);
    } else {
      controller = Get.find<MSXHomeNavigationController>();
    }
    controller.currentModeType.value = widget.currentModeType;
    MSXHomeNavigationBar.myController = controller;
  }

  @override
  Widget build(BuildContext context) {
    var resultDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    final navH = Platform.isAndroid ? 50.0 : 44.0;
    return Semantics(
      container: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: resultDark ? MSXJCThemeData.overlayStyleDark : MSXJCThemeData.overlayStyleLight,
        child: Material(
          color: resultDark
              ? const Color(0xFF070708).withValues(alpha: widget.bgOpacity) // 黑夜模式
              : context.cvColors().bgFirst.withValues(alpha: widget.bgOpacity), // 白天模式
          child: Semantics(
            explicitChildNodes: true,
            child: Column(
              children: [
                Container(
                  padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
                ),
                // const MSXWeb3SwitchButton(fromWeb3: false),
                SizedBox(
                  height: navH,
                  child: Padding(
                      padding: const EdgeInsets.only(left: 16 - 4, right: 16 - 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildUserIconWidget(context),
                          _buildSearchCard(context),
                          _buildTrailingWidgets(
                            widget.onNotice,
                          ), // 右
                        ],
                      )),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserIconWidget(BuildContext context) {
    return InkWell(
      onTap: widget.onUser,
      child: SizedBox(
        width: 30,
        height: 30,
        child: Align(
            alignment: Alignment.center,
            child: MSXUserHeadWidget(
              imageUrl: MSXUserInfoManager().getUserInfo()?.headImgUrl ?? '',
              size: 30,
            )),
      ),
    );
  }

  /// 搜索卡片
  Widget _buildSearchCard(BuildContext context) {
    // 搜索框点击埋点
    return Expanded(child: MSXHomeSearchView(
      onTap: () {
        MSXHomeEventsTracker.trackSearchBoxClick(
          subTab: MSXHomeEventProperties.subTabExchange,
        );
        context.push(MSXWalletMainRouters.homeSearchPage(fromPageName: 'home_search'));
      },
    ));
  }

  Widget _buildExchangeModeWidget(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return InkWell(
      onTap: widget.onChangedModel,
      borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 100,
          maxWidth: screenWidth - 32 - 72 * 2,
        ),
        child: IntrinsicWidth(
          child: Container(
            height: 32,
            margin: const EdgeInsets.symmetric(horizontal: MSXUIConstants.px_16),
            padding: const EdgeInsets.only(
              left: MSXUIConstants.px_15 + 16,
              right: 16,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
              color: context.cvColors().bgSecond,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Obx(() => Text(
                        getHomeModeLabelText(
                          context,
                          controller.currentModeType.value,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: context.cvColors().textFirst,
                          fontSize: 14,
                          height: 20 / 14,
                        ),
                      )),
                ),
                const SizedBox(width: 4),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxHomeNavigationDropdown, noDark: true),
                  height: 24,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcIn,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTrailingWidgets(VoidCallback? onNotice) {
    final navH = Platform.isAndroid ? 50.0 : 44.0;
    return SizedBox(
      width: 72,
      height: navH,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          InkWell(
            onTap: onNotice,
            child: SizedBox(
              height: 32,
              width: 32,
              child: Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxHomeNavigationNotify),
                        width: 24,
                        height: 24,
                      ),
                      Obx(() => Positioned(
                            top: 0,
                            right: 0,
                            child: Visibility(
                              visible: controller.haveUnReadNotify.value > 0,
                              child: _redPointView(context),
                            ),
                          )),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // 聊天按钮
          InkWell(
            onTap: () {
              //online customer service
              pushToHelp();
              //adjust 点击联系客服
              MSXAdjustManager()
                  .setAdjustEvent(MSXAdjustCode().customerSupport, MSXAdEventType.Other);
              MSXEventsTrackUtil.track(futuresSupportClick);
            },
            child: SizedBox(
              height: 32,
              width: 32,
              child: Align(
                alignment: Alignment.center,
                child: SvgPicture.asset(MsximageAsset.assetSvgMsxUserHelp,
                    width: 24,
                    height: 24,
                    colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop)),
              ),
            ),
          )
        ],
      ),
    );
  }
}

Widget _redPointView(BuildContext context) {
  return SizedBox(
    width: 8,
    height: 8,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            shape: BoxShape.circle,
          ),
        ),
        Align(
          alignment: Alignment.center,
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _redDotWithNumber(BuildContext context, int number) {
  // 如果数字 <= 0，就只显示普通红点
  if (number < 10 && number > 0) {
    return _redPointView(context);
  }

  String text = number > 99 ? '99+' : number.toString();

  // 根据数字长度调整圆角和宽度
  double width = text.length == 1 ? 16 : 20;

  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    // width: 15,
    // height: 10,
    // constraints: BoxConstraints(
    //   maxHeight: 10,
    //   maxWidth: 15,
    // ),
    decoration: BoxDecoration(
      color: Colors.red,
      borderRadius: BorderRadius.circular(19), // 圆角
    ),
    alignment: Alignment.center,
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 8,
        fontWeight: FontWeight.w500,
      ),
    ),
  );
}
