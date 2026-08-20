import 'dart:io';

import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_dialog/msx_mode_selection_dialog.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';


import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_navigation/msx_pay_home_navigation_controller.dart';

class MSXPayHomeNavigationBar extends StatefulWidget implements PreferredSizeWidget {
  static MSXPayHomeNavigationController? myController;

  const MSXPayHomeNavigationBar(
      {super.key,
      this.onUser,
      this.onSearch,
      this.onScan,
      this.onHelp,
      this.onNotice,
      this.onChangedModel,
      this.topBgColor,
      this.topSwitchColor,
      required this.currentModeType});

  /// 扫描
  final VoidCallback? onScan;

  /// 客服
  final VoidCallback? onHelp;

  /// 通知
  final VoidCallback? onNotice;

  /// 用户中心
  final VoidCallback? onUser;

  // /// 搜索
  final VoidCallback? onSearch;

  /// change Home Mode
  final VoidCallback? onChangedModel;

  final MSXHomeModeSelectionType currentModeType;

  final Color? topBgColor;
  final Color? topSwitchColor;

  @override
  State<MSXPayHomeNavigationBar> createState() => MSX_JuPayHomeNavigationBarState();

  @override
  Size get preferredSize {
    return Size.fromHeight(Platform.isAndroid ? 50.0 : 44.0);
  }
}

class MSX_JuPayHomeNavigationBarState extends State<MSXPayHomeNavigationBar> {
  // SharedPreferences prefs = kGlobalRef.read(sharedPreferencesProvider);
  late MSXPayHomeNavigationController controller;

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<MSXPayHomeNavigationController>()) {
      controller = Get.find<MSXPayHomeNavigationController>();
    } else {
      controller = Get.put(MSXPayHomeNavigationController());
    }
    MSXPayHomeNavigationBar.myController = controller;
  }

  dispose() {
    Get.delete<MSXPayHomeNavigationController>();
    MSXPayHomeNavigationBar.myController = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var isDark = MSXAppInfoManager().appInfo?.themeMode == 'dark';
    final navH = Platform.isAndroid ? 50.0 : 44.0;
    return Semantics(
      container: true,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Material(
            color: context.cvColors().grayBg,
            child: Obx(
              () => Container(
                color: context
                    .cvColors()
                    .bgFirst
                    .withAlpha(controller.navigationBarColorAlpha.value.clamp(0, 255)),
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
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _buildUserIconWidget(context),
                                    _buildTrailingWidgets(context), // 右
                                  ],
                                ),
                                _buildExchangeModeWidget(context), // 永远居中
                              ],
                            )),
                      ),
                    ],
                  ),
                ),
              ),
            )),
      ),
    );
  }

  Widget _buildUserIconWidget(BuildContext context) {
    return InkWell(
      onTap: widget.onUser,
      child: SizedBox(
        width: 36,
        height: 36,
        child: Align(
            alignment: Alignment.center,
            child: MSXUserHeadWidget(
              imageUrl: MSXUserInfoManager().getUserInfo()?.headImgUrl ?? '',
              size: 28,
            )),
      ),
    );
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
            padding: EdgeInsets.only(
              left: MSXUIConstants.px_15 + 16,
              right: 16,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(MSXUIConstants.px_16),
              color: context.cvColors().bgFirst,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    context.l10n().home_pay,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textFirst,
                      fontSize: 14,
                      height: 20 / 14,
                    ),
                  ),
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

  Widget _buildTrailingWidgets(BuildContext context) {
    return InkWell(
      onTap: () {
        context.push(MSXPayRouterManifest.MSXPayOrderRecordPage);
      },
      child: Container(
          width: 36,
          height: 36,
          // decoration: BoxDecoration(
          //   color: context.cvColors().bgFirst,
          //   shape: BoxShape.circle,
          // ),
          child: Align(
            alignment: Alignment.center,
            child: SvgPicture.asset(
              width: 19,
              height: 20,
              context.assetNoDark(MsximageAsset.assetSvgMsxJupaySavoDepositRecord),
              colorFilter: ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcIn),
            ),
          )),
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
            decoration: BoxDecoration(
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
