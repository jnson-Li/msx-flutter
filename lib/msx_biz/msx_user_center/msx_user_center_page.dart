import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_app_share_widget.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:path_provider/path_provider.dart';

import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_user_center/msx_about_jc_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_clear_cache_event_bus.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_page.dart';

class MSXUserCenterPage extends ConsumerStatefulWidget {
  const MSXUserCenterPage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXUserCenterPageState();
}

enum MSXUserCenterRowType {
  // 邀请返佣
  invitation,
  //$1JC$2
  jc_partner,
  // 费率折扣
  fee_discount,
  // 福利中心
  weal_center,
  // 安全中心
  safe_center,
  // 偏好设置
  settings,
  // 清理缓存
  clean_cache,
  // 线路切换
  line_switch,
  // 分享应用
  share_app,
  // 关于JC
  about_jc,
  //测试中心
  test_center;

  String getTitle(BuildContext context) {
    switch (this) {
      case MSXUserCenterRowType.invitation:
        return context.l10n().invitation_friend;
      case MSXUserCenterRowType.jc_partner:
        return context.l10n().jc_partner;
      case MSXUserCenterRowType.fee_discount:
        return context.l10n().center_free_discount;
      case MSXUserCenterRowType.weal_center:
        return context.l10n().welfare_center_title;
      case MSXUserCenterRowType.safe_center:
        return context.l10n().center_security_center;
      case MSXUserCenterRowType.settings:
        return context.l10n().futures_preferences;
      case MSXUserCenterRowType.clean_cache:
        return context.l10n().center_clean_stash;
      case MSXUserCenterRowType.line_switch:
        return context.l10n().center_line_switch;
      case MSXUserCenterRowType.share_app:
        return context.l10n().center_share_app;
      case MSXUserCenterRowType.about_jc:
        return context.l10n().center_about_jc;
      case MSXUserCenterRowType.test_center:
        return '测试中心';
    }
  }

  String getIconPath() {
    switch (this) {
      case MSXUserCenterRowType.invitation:
        return MsximageAsset.assetSvgMsxUserInvitation1;
      case MSXUserCenterRowType.jc_partner:
        return MsximageAsset.assetSvgMsxUserJcPartner;
      case MSXUserCenterRowType.fee_discount:
        return MsximageAsset.assetSvgMsxUserFeeDiscount;
      case MSXUserCenterRowType.weal_center:
        return MsximageAsset.assetSvgMsxUserWealCenter;
      case MSXUserCenterRowType.safe_center:
        return MsximageAsset.assetSvgMsxUserSafeCenter1;
      case MSXUserCenterRowType.settings:
        return MsximageAsset.assetSvgMsxUserSettings1;
      case MSXUserCenterRowType.clean_cache:
        return MsximageAsset.assetSvgMsxUserCleanCache;
      case MSXUserCenterRowType.line_switch:
      case MSXUserCenterRowType.test_center:
        return MsximageAsset.assetSvgMsxUserLineSwitch;
      case MSXUserCenterRowType.share_app:
        return MsximageAsset.assetSvgMsxUserShareApp1;
      case MSXUserCenterRowType.about_jc:
        return MsximageAsset.assetSvgMsxUserAboutJc;
    }
  }
}

class MSXUserCenterPageState extends ConsumerState<MSXUserCenterPage> with LifecycleAware, LifecycleMixin {
  int _cacheSize = 0;

  @override
  void initState() {
    super.initState();
    eventBus.on<MSXUserInfoUpdateEvent>().listen((event) {
      if (event.accessToken != null) {
        _getUserInfo(accessToken: event.accessToken);
      }
    });
    eventBus.on<MSXClearCacheEvent>().listen((event) {
      setState(() {
        _cacheSize = 0;
      });
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _getUserInfo(accessToken: MSXUserInfoManager().getUserInfo()?.token);
      _getCacheSize();
    }
  }

  void _getUserInfo({String? accessToken}) {
    if (accessToken != null) {
      MSXUserInfoManager().getUserInfoFromApi(token: accessToken).then((value) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  void _getCacheSize() {
    getCacheSize().then((value) {
      setState(() {
        _cacheSize = value;
      });
    });
  }

  // 修改主题模式
  Future<void> _changeThemeMode() async {
    final repository = MSXHostAppRepository();
    var currentTheme = MSXAppInfoManager().appInfo?.themeMode;
    repository.themeChanged(currentTheme == 'light' ? 1 : 0);
    MSXAppThemeUtils().saveAppThemeToLocal(currentTheme == 'light');
    final appInfo = await MSXAppInfoUtils().getAppInfo();
    MSXRequest().appInfo = appInfo;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: '  ',
        actions: [
          InkWell(
            onTap: () {
              _onTapLineHelp();
              //adjust 点击联系客服
              MSXAdjustManager().setAdjustEvent(MSXAdjustCode().customerSupport, MSXAdEventType.Other);
            },
            child: SvgPicture.asset(MsximageAsset.assetSvgMsxUserCustom,
                width: 28,
                height: 28,
                colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop)),
          ),
          SizedBox(width: 12),
          InkWell(
              onTap: () {
                _onTapHelpCenter();
              },
              child: SvgPicture.asset(MsximageAsset.assetSvgMsxUserHelp1,
                  colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop))),
          SizedBox(width: 12),
          InkWell(
            onTap: () {
              _changeThemeMode();
            },
            child: SvgPicture.asset(
              MSXAppInfoManager().appInfo?.themeMode == 'light'
                  ? MsximageAsset.assetSvgMsxUserSun
                  : MsximageAsset.assetSvgMsxUserMoon,
              colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(child: _body()),
    );
  }

  Widget _body() {
    return Column(
      children: [
        SizedBox(height: MSXUIConstants.px_20),
        _userInfoWidget(),
        SizedBox(height: MSXUIConstants.px_36),
        MSXCommonDividerLine(color: context.cvColors().divideSecondLine),
        SizedBox(height: MSXUIConstants.px_30),
        _listWidget(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _userInfoWidget() {
    return Row(
      children: [
        SizedBox(width: MSXUIConstants.px_20),
        Stack(
          children: [
            Visibility(
              visible: MSXUserInfoManager().getUserInfo()?.headImgUrl != null,
              child: SizedBox(
                width: MSXUIConstants.px_64,
                height: MSXUIConstants.px_64,
                child: CircleAvatar(
                  radius: 100,
                  backgroundColor: context.cvColors().bgFirst,
                  backgroundImage: NetworkImage(MSXUserInfoManager().getUserInfo()?.headImgUrl ?? ''),
                ),
              ),
            ),
            Visibility(
              visible: MSXUserInfoManager().getUserInfo()?.headImgUrl == null,
              child: SizedBox(
                width: MSXUIConstants.px_64,
                height: MSXUIConstants.px_64,
                child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxHomeUser, noDark: true)),
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: () {
              if (MSXUserInfoManager().isLogin()) {
                MSXUserCenterRouters.toAccountInfoPage(context, showLoginOutBtn: true);
              } else {
                MSXLoginRouters.startLoginPage(context);
              }
            },
            child: Container(
              constraints: const BoxConstraints(minHeight: 50),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    MSXUserInfoManager().isLogin()
                        ? MSXUserInfoManager().getUserInfo()?.nickName ?? ''
                        : context.l10n().home_login_regiser,
                    style: context.font21().copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  MSXUserInfoManager().isLogin()
                      ? Row(
                          children: [
                            Visibility(
                                visible: MSXUserInfoManager().isSubAccount(),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                          color: context.cvColors().mainA20, borderRadius: BorderRadius.circular(5)),
                                      child: Text(
                                        context.l10n().sub_account,
                                        style: context.font12().copyWith(color: context.cvColors().main),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                )),
                            Visibility(
                                visible: MSXUserInfoManager().isMasterAccount(),
                                child: _validButton(isValid: MSXUserInfoManager().getUserInfo()?.authLevel != 0)),
                          ],
                        )
                      : Text(context.l10n().center_welcome_text,
                          style: context.font12().copyWith(color: context.cvColors().textSecond))
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        MSXUserInfoManager().isLogin()
            ? InkWell(
                onTap: () {
                  MSXUserCenterRouters.toAccountInfoPage(context, showLoginOutBtn: true);
                },
                child: SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxUserArrowRight),
                  colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn),
                ),
              )
            : Container(),
        SizedBox(width: MSXUIConstants.px_20),
      ],
    );
  }

  Widget _validButton({required bool isValid}) {
    final title = isValid ? context.l10n().center_certified : context.l10n().user_center_no_verify;
    final titleColor = isValid ? context.cvColors().textIconBrandGreen : context.cvColors().textDisable;
    final bgColor = isValid ? context.cvColors().textIconBrandGreenA10 : context.cvColors().bgSecond;
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 1, 4, 0),
      height: 20,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        children: [
          if (isValid == true)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxUserCheckValid, noDark: true)),
                const SizedBox(
                  width: 4,
                )
              ],
            ),
          Text(
            title,
            style: context.font12().copyWith(color: titleColor, height: 1, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _listWidget() {
    var list = MSXUserCenterRowType.values.toList();
    if (!MSXUserInfoManager().isLogin()) {
      list.remove(MSXUserCenterRowType.safe_center);
      // list.remove(MSXUserCenterRowType.weal_center);
    }
    if (Platform.isIOS || MSXAppInfoManager().appInfo?.packageId != 'com.xnbt.app') {
      list.remove(MSXUserCenterRowType.test_center);
    }
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: list.length,
      itemBuilder: (context, index) {
        final type = list[index];
        final iconPath = type.getIconPath();
        final title = type.getTitle(context);
        String value = '';
        if (type == MSXUserCenterRowType.test_center) {
          value = MSXAppInfoManager().appInfo?.envMode ?? '';
        }
        if (type == MSXUserCenterRowType.clean_cache) {
          value = '${_cacheSize.toDecimalString()} MB';
        }
        if (type == MSXUserCenterRowType.about_jc) {
          value = 'V${MSXAppInfoManager().appInfo?.versionName ?? ''}';
        }
        return InkWell(
          onTap: () {
            _onTapListRow(type: type);
          },
          child: _rowWidget(context, iconPath: iconPath, title: title, value: value),
        );
      },
    );
  }

  Widget _rowWidget(
    BuildContext context, {
    required String iconPath,
    required String title,
    String? value,
  }) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          SizedBox(width: MSXUIConstants.px_20),
          SvgPicture.asset(context.asset(iconPath, noDark: true),
              width: 16, height: 16, colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcIn)),
          const SizedBox(width: 12),
          Text(
            title,
            style: context.font15().copyWith(fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          if (value.isNotNullOrEmpty)
            Text(
              '$value',
              style: context.font13().copyWith(color: context.cvColors().textSecond),
            ),
          const SizedBox(width: 12),
          SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxUserArrowRight, noDark: true),
              colorFilter: ColorFilter.mode(context.cvColors().textDisable, BlendMode.srcATop)),
          const SizedBox(width: MSXUIConstants.px_20),
        ],
      ),
    );
  }
}

extension on MSXUserCenterPageState {
  /// 点击在线客服
  void _onTapLineHelp() async{
    pushToHelp();
  }

  /// 点击帮助中心
  void _onTapHelpCenter() {
    pushToHelpCenter();
  }

  /// 点击列表行
  void _onTapListRow({
    required MSXUserCenterRowType type,
  }) {
    switch (type) {
      case MSXUserCenterRowType.invitation:
        context.push(MSXRouterManifest.invitationCommissionPath);
        break;
      case MSXUserCenterRowType.jc_partner:
        context.push(MSXRouterManifest.jcPlanPath);
        break;
      case MSXUserCenterRowType.fee_discount:
        pushToRateDiscount();
        break;
      case MSXUserCenterRowType.weal_center:
        // context.push('${MSXRouterManifest.welfareCenterMainPath}?index=0');
        String wealCenterUrl = MSXAppInfoManager().getBaseH5(MSXCommonlH5Url.wealCenterUrl);
        pushToWebView(url: wealCenterUrl);
        break;
      case MSXUserCenterRowType.safe_center:
        MSXUserCenterRouters.toAccountInfoPage(context,pageIndex: 1);
        break;
      case MSXUserCenterRowType.settings:
        context.push(MSXRouterManifest.preferenceSetting);
        break;
      case MSXUserCenterRowType.clean_cache:
        eventBus.fire(MSXClearCacheEvent());
        try {
          clearCache().then((value) {
            MSXCurrencyConfigRepository().cleanUpdateCurrencyConfig();
          });
        } catch (e) {
          logger.e('$e');
        }
        break;
      case MSXUserCenterRowType.line_switch:
        // pushToLineSwitch();
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => MSXLineSwitchPage()),
        );
        break;
      case MSXUserCenterRowType.share_app:
        showJcAppShareWidget(context);
        break;
      case MSXUserCenterRowType.about_jc:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const MSXAboutJCPage()),
        );
        break;
      case MSXUserCenterRowType.test_center:
        pushToTestCenter();
        break;
    }
  }

  Future<int> getCacheSize() async {
    Directory cacheDir = await getTemporaryDirectory();
    int cacheSize = 0;
    await for (FileSystemEntity entity in cacheDir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        cacheSize += await entity.length();
      }
    }
    return bytesToMB(cacheSize);
  }

  int bytesToMB(int bytes) {
    return (bytes / (1024 * 1024)).round();
  }

  Future<void> clearCache() async {
    Directory cacheDir = await getTemporaryDirectory();
    if (cacheDir.existsSync()) {
      await cacheDir.delete(recursive: true);
    } else {
    }
  }
}
