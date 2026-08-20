import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_biz/msx_user_center/msx_test_centre_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version.dart';
import 'package:msx/msx_biz/msx_user_center/msx_utils/msx_check_version_enum.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_untils/msx_zendesk_helper.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:get/get_utils/src/extensions/widget_extensions.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:msx/msx_apis/msx_user_center/msx_user_center_repository.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_tracker/msx_user_tracker.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

/// 关于我们
class MSXAboutJCPage extends StatefulWidget {
  const MSXAboutJCPage({super.key});

  @override
  State<MSXAboutJCPage> createState() => MSXAboutJCPageState();
}

class MSXAboutJCPageState extends State<MSXAboutJCPage> {

  //
  late int _tapCount = 0;

  //
  static const int _tapThreshold = 20;

  //
  final _controller = TextEditingController();

  late int _tapTestCount = 0;

  //
  static const int _tapTestThreshold = 10;

  late int _sendTrackCount = 0;

  String currentVersion = "";
  String? bottomVersionTip;
  bool isShowUpgradeRed = false; //小红点

  @override
  void initState() {
    super.initState();
    checkVersion();
  }

  Future<void> checkVersion() async {
    PackageInfo packageInfo = await PackageInfo.fromPlatform();
    currentVersion = 'V${packageInfo.version}';
    MSXUserCenterRepository().getAppVersion().then((value) {
      setState(() {
        currentVersion = 'V${MSXAppInfoManager().appInfo?.versionName}';
        int versionCode =
        (MSXAppInfoManager().appInfo?.versionCode ?? "0").toInt();
        isShowUpgradeRed = (value?.build ?? 0) > versionCode;
        if (isShowUpgradeRed) {
          bottomVersionTip = context.l10n().new_version_tip;
        } else {
          /// 最新版本
          bottomVersionTip = context.l10n().the_laster_version_tip;
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().about_us),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: _body(),
            ),
          ),
        ],
      ),
    );
  }


  Widget _body() {
    return Column(
      children: [
        _listWidget(),
      ],
    );
  }

  Widget _listWidget() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      children: [
        InkWell(
          onTap: () {
            // _goToTest();
          },
          child: SizedBox(
            // height: 255,
            child: Center(
              child: Column(
                children: [
                  const SizedBox(height: 44),
                  GestureDetector(
                    onTap: () {
                      //开启上传日志页面
                      _goToSendFile();
                    },
                    child:                     ClipOval(
                      child: Image.asset(
                        context.assetNoDark(
                          MsximageAsset.assetPngMsxUserAppLogo,
                        ),
                        width: 72,
                        height: 72,
                        fit: BoxFit.fill,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Builder(builder: (context) {
                    final versionName = MSXAppInfoManager().appInfo?.versionName ?? '';
                    return Text(
                      'V$versionName',
                      style: context.cvColors().textFirst.s12W400,
                    );
                  }),
                  const SizedBox(height: 44),
                ],
              ),
            ),
          ),
        ),
        MSXCommonDividerLine(
          color: context.cvColors().borderSubtle, lineHeight: 0.5).marginSymmetric(horizontal: MSXUIConstants.px_16),
        _rowWidget(
          title: context.l10n().about_jc_user_agreement,
          onTap: () {
            final url = MSXZendeskHelper.getZendeskPathUrlWith(MSXZendeskHelper.userProtocol);
            pushToWebView(url: url);
          },
        ),
        _rowWidget(
          title: context.l10n().about_jc_privacy,
          onTap: () {
            final url = MSXZendeskHelper.getZendeskPathUrlWith(MSXZendeskHelper.userPrivateProtocol);
            pushToWebView(url: url);
          },
        ),
        Container(
          height: 56,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                  child: Text(
                    context.l10n().about_jc_advice,
                    style: context.font16(),
                  )
              ),
              Expanded(
                  child: InkWell(
                    onTap: () {
                      Clipboard.setData(const ClipboardData(text: "support@mxcm.com"));
                      XCMToast.success(context.l10n().copy_success);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            "support@mxcm.com",
                            style: context.font12(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SvgPicture.asset(
                          context.asset(MsximageAsset.assetSvgMsxUserCopyIcon, noDark: true),
                          colorFilter:
                          ColorFilter.mode(context.cvColors().textThird, BlendMode.srcIn),
                        ),
                      ],
                    ),
                  )
              ),
            ],
          ),
        ),
        _buildItem(context,
            leftTitle: context.l10n().about_jc_check_download,
            bottomText: bottomVersionTip,
            isShowUpgradeRed: isShowUpgradeRed,
            rightText: currentVersion, onTap: () {
          EasyThrottle.throttle('app-check-version', const Duration(milliseconds: 1000), () {
            MSXLoading.show();
            MSXCheckVersionUtils().checkVersion(context, MSXCheckVersionType.other).then((value) {
              MSXLoading.dismiss();
            }).catchError((err) {
              MSXLoading.dismiss();
            });
          });
        }),
        InkWell(
          onTap: _onTap,
          child: Container(
            width: double.infinity,
            height: 200,
            color: Colors.transparent,
          ),
        ),
      ],
    );
  }

  Widget _rowWidget({
    required String title,
    String? value,
    GestureTapCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        height: MSXUIConstants.px_56,
        padding: EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Text(
              title,
              style: context.cvColors().textFirst.s15W400,
            ),
            const Spacer(),
            if (value != null) Text(value),
            const SizedBox(width: 12),
            SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight, noDark: true),
                width: MSXUIConstants.px_18,
                height: MSXUIConstants.px_18,
                colorFilter: ColorFilter.mode(
                    context.cvColors().textThird, BlendMode.srcATop))
          ],
        ),
      ),
    );
  }

  Widget _buildItem(
      BuildContext context, {
        required String leftTitle,
        String? rightText,
        String? bottomText,
        String? rightSvg,
        VoidCallback? onTap,
        bool? isShowUpgradeRed,
        bool? isRightTextRegular,
      }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 56,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  leftTitle,
                  style: context.cvColors().textFirst.s15W400,
                ),
                if (bottomText?.isNotEmpty == true) ...[
                  Text(
                    bottomText ?? '',
                    style: context.cvColors().textSecond.s12W400,
                  ),
                ]
              ],
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (isShowUpgradeRed == true) ...[
                Container(
                  width: 6,
                  height: 6,
                  padding: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    color: context.cvColors().textError,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                rightSvg != null
                    ? SvgPicture.asset(context.assetNoDark(rightSvg), width: 18, height: 18)
                    : Text(
                        rightText ?? '',
                        textAlign: TextAlign.end,
                        style: context.cvColors().textSecond.s14W400.copyWith(height: 18 / 14),
                      ),
              ]
            ],
          ),
          const SizedBox(width: 4),
          SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight, noDark: true),
              width: MSXUIConstants.px_18,
              height: MSXUIConstants.px_18,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcATop))
        ]),
      ),
    );
  }

  void _onTap() {
    setState(() {
      _tapCount++;
      if (_tapCount == _tapThreshold) {
        _onTapThresholdReached();
        _tapCount = 0; // 重置计数器
      }
    });
  }

  // ignore: unused_element
  void _goToTest() {
    setState(() {
      _tapTestCount++;
      if (_tapTestCount == _tapTestThreshold) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MSXTestCenterPage()),
        );
        _tapTestCount = 0; // 重置计数器
      }
    });
  }

  // 触发连续点击十次的事件
  void _onTapThresholdReached() {
    _controller.text = "";
    showBasicDialog(
        title: "输入或者粘贴网址(WEB测试)",
        negativeText: "取消",
        positiveText: "确认",
        barrierDismissible: false,
        customContent: Container(
          width: kJCScreenUtil.screenWidth,
          height: 46,
          margin: const EdgeInsets.only(top: 14),
          child: MSXJCFuturesInputView(
            hintText: "请输入或者粘贴网址",
            controller: _controller,
            keyboardType: TextInputType.url,
          ),
        ),
        context: context,
        positiveOnPressed: () {
          Navigator.of(context).pop();
          final url = _controller.text;
          if (url.startsWith('http')) {
            pushToWebView(url: url);
          } else {
            XCMToast.error("请输入或者粘贴正确的网址");
          }
        });
  }

  void _goToSendFile() {
    setState(() {
      _sendTrackCount++;
    });

    if (_sendTrackCount == 10) {
      _sendTrackCount = 0;
      _handleGenerateLogArchive();
    }
  }

  Future<void> _handleGenerateLogArchive() async {
    MSXUserBehaviorTracker().exportLogsToFile(context: context).then((value) {
      if (value) {
        XCMToast.success("export logs file success");
      } else {
        XCMToast.error("export logs file failed");
      }
    });
  }
}
