import 'dart:math';

import 'package:msx/msx_apis/msx_settings/msx_user_setting_repository.dart';
import 'package:msx/msx_biz/msx_settings/msx_index.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_divider_line.dart';
import 'package:msx/msx_widgets/msx_toggle.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';

import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_biz/msx_settings/msx_model/msx_settings_model.dart';
import 'package:msx/msx_biz/msx_settings/msx_notice_enum.dart';
import 'package:msx/msx_biz/msx_settings/msx_settings_repository.dart';
import 'package:msx/generated/jc_assets.dart';

/// 通知设置页面
class MSXNotificationsSettingsPage extends StatefulWidget {
  const MSXNotificationsSettingsPage({super.key});

  @override
  State<MSXNotificationsSettingsPage> createState() =>
      MSX_NotificationsSettingsPageState();
}

class MSX_NotificationsSettingsPageState extends State<MSXNotificationsSettingsPage>
    with LifecycleAware, LifecycleMixin {
  bool? _currentPermission;
  final _settingRepository = MSXUserSettingRepository();
  var _currentLang = "";
  bool _marketEmailBool = false; //市场营销邮件
  bool _systemMsgBool = false; //系统消息
  bool _operateMsgBool = false; //运营消息

  late MSXSettingsRepository _repository;

  bool dialogShow = false;
  @override
  void initState() {
    super.initState();

    _repository = MSXSettingsRepository();
    getUserNoticeConfigList();
  }

  void getUserNoticeConfigList() {
    _repository.getUserNoticeConfigList().then((value) async {
      setState(() {
        _marketEmailBool = value
                ?.firstWhereOrNull((element) =>
                    element.channel == MSXNoticeChannel.email.value &&
                    element.type == MSXNoticeType.spread.value)
                ?.enabled ??
            true;

        _systemMsgBool = value
                ?.firstWhereOrNull((element) =>
                    element.channel == MSXNoticeChannel.push.value &&
                    element.type == MSXNoticeType.system.value)
                ?.enabled ??
            true;

        _operateMsgBool = value
                ?.firstWhereOrNull((element) =>
                    element.channel == MSXNoticeChannel.push.value &&
                    element.type == MSXNoticeType.spread.value)
                ?.enabled ??
            true;
      });

    });
  }

  void setUserNoticeConfig(
      {MSXUserNoticeConfig? config,
      VoidCallback? callback,
      VoidCallback? errorBack}) {
    MSXLoading.show();
    _repository.setUserNoticeConfig(config: config).then((value) {
      MSXLoading.dismiss();
      callback?.call();
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      errorBack?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    String permissionEnable = "";
    if (_currentPermission != null) {
      if (_currentPermission!) {
        permissionEnable = context.l10n().opened; //已开启
      } else {
        permissionEnable = context.l10n().closed; //已关闭
      }
    }
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().settings_notification),
      body: Column(
        children: [
          _buildTitleLayout(context,
              title: context.l10n().global_settings), //全局设置
          _buildItem(context,
              leftTitle: context.l10n().settings_notification_language,
              titleTips: context.l10n().global_settings_title,
              rightText: _currentLang, onTap: () {
                context.push(
                    MSXSettingsRouters.settingsNotificationLangPath(_currentLang));
              }),
          _buildItem(context,
              leftTitle: context.l10n().marketing_email,
              titleTips: context.l10n().marketing_email_title_tips,
              swTap: (value) {
            setUserNoticeConfig(
                config: MSXUserNoticeConfig(
                    channel: MSXNoticeChannel.email.value,
                    type: MSXNoticeType.spread.value,
                    enabled: value),
                callback: () {
                  setState(() {
                    _marketEmailBool = value;
                  });
                },
                errorBack: () {
                  setState(() {
                    _marketEmailBool = value;
                  });
                });
          }, swTapValue: _marketEmailBool),
          const MSXCommonDividerLine(),
          const SizedBox(height: MSXUIConstants.px_12,),
          _buildTitleLayout(context,
              title: context.l10n().app_system_notification), //APP系统通知
          _buildItem(context,
              leftTitle: context.l10n().device_permissions, //设备权限
              rightText: permissionEnable,
              rightTextColor: _currentPermission == true
                  ? context.cvColors().textSecond
                  : context.cvColors().red, onTap: () {
            if (_currentPermission != null) {
              hostAppRepository.hostAppInfoApi.openSystemNotificationSetting();
            }
          }),
          _buildItem(context,
              leftTitle: context.l10n().system_messages,
              //系统消息
              canTap: _currentPermission ?? false, swTap: (value) {
            if (_currentPermission == true) {
              setUserNoticeConfig(
                  config: MSXUserNoticeConfig(
                      channel: MSXNoticeChannel.push.value,
                      type: MSXNoticeType.system.value,
                      enabled: value),
                  callback: () {
                    setState(() {
                      _systemMsgBool = value;
                    });
                  },
                  errorBack: () {
                    setState(() {
                      _systemMsgBool = value;
                    });
                  });
            } else {
              showPermissionsDialog();
            }
          }, swTapValue: _systemMsgBool),
          _buildItem(context,
              leftTitle: context.l10n().operational_messages,
              //运营消息
              showTitleTipsIcon: true,
              canTap: _currentPermission ?? false, tipsIconTap: () {
            showBasicDialog(
                context: context,
                title: context.l10n().site_notification_push, //站内通知推送
                content: context.l10n().site_notification_push_content,
                positiveText: context.l10n().jc_sure);
          }, swTap: (value) {
            if (_currentPermission == true) {
              setUserNoticeConfig(
                  config: MSXUserNoticeConfig(
                      channel: MSXNoticeChannel.push.value,
                      type: MSXNoticeType.spread.value,
                      enabled: value),
                  callback: () {
                    setState(() {
                      _operateMsgBool = value;
                    });
                  },
                  errorBack: () {
                    setState(() {
                      _operateMsgBool = value;
                    });
                  });
            } else {
              showPermissionsDialog();
            }
          }, swTapValue: _operateMsgBool),
        ],
      ),
    );
  }

  void showPermissionsDialog() {
    if (dialogShow) {
      return;
    }
    dialogShow = true;
    showBasicDialog(
            context: context,
            title: context.l10n().hint,
            content: context.l10n().notifications_permissions_tips,
            positiveText: context.l10n().ok)
        .then((value) => dialogShow = false);
  }

  Widget _buildTitleLayout(BuildContext context, {required String title}) {
    return Container(
      width: double.infinity,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.only(left: 16, right: 16, top: 12, bottom: 4),
      child: Text(
        title,
        style: context.cvColors().textThird.s12W400
      ),
    );
  }

  Widget _buildItem(BuildContext context,
      {required String leftTitle,
      String? titleTips,
      String? rightText,
      Color? rightTextColor,
      bool? showTitleTipsIcon,
      VoidCallback? tipsIconTap,
      VoidCallback? onTap,
      ValueChanged<bool>? swTap,
      bool canTap = true,
      bool? swTapValue}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      leftTitle,
                      style: context.cvColors().textFirst.s16W400
                    ),
                    Visibility(
                      visible: showTitleTipsIcon ?? false,
                      child: InkWell(
                        onTap: () {
                          tipsIconTap?.call();
                        },
                        child: Container(
                          margin: const EdgeInsets.only(left: MSXUIConstants.px_4),
                          child: SvgPicture.asset(
                            context.assetNoDark('assets/msxImage/msx_icons_common_tips.svg'),
                            width: 16,
                            height: 16,
                            colorFilter:
                            ColorFilter.mode(context.cvColors().textThird, BlendMode.srcATop),
                          )
                      ),
                    )
                    )
                  ],
                ),
                Offstage(
                    offstage: titleTips == null,
                    child: Container(
                      margin: const EdgeInsets.only(top: 2),
                      child: Padding(
                        padding: const EdgeInsets.only(right: 30),
                        child: Text(
                          titleTips ?? '',
                          softWrap: true,
                          style: context.cvColors().textThird.s10W400,
                        ),
                      ),
                    ))
              ],
            ),
          ),
          Offstage(
            offstage: swTap != null,
            child: Row(
              children: [
                Text(
                  rightText ?? '',
                  textAlign: TextAlign.end,
                  style: context.font14().copyWith(
                        color: rightTextColor ??
                            context.cvColors().textSecond,
                      ),
                ),
                const SizedBox(width: 2),
                SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight, noDark: true),
                    width: MSXUIConstants.px_16,
                    height: MSXUIConstants.px_16,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textSecond, BlendMode.srcATop))
              ],
            ),
          ),
          Offstage(
              offstage: swTap == null,
              child: MSXJCSwitch(
                  onToggle: (value) {
                    value.let((self) => swTap?.call(self));
                  },
                  value: swTapValue ?? false)
              )
        ]),
      ),
    );
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _settingRepository.userGetPushLang().then((value) {
        setState(() {
          _currentLang =
              MSXApiParamsLangUtils().tagToLangString(value ?? "") ?? "";
        });
      }).onError((error, stackTrace) {
        logger.e(error);
      });

      hostAppRepository.hostAppInfoApi
          .notificationPermissionsAccepted()
          .then((value) {
        setState(() {
          _currentPermission = value;
        });
      }).onError((error, stackTrace) {
        logger.e(e);
      });
    }
  }
}
