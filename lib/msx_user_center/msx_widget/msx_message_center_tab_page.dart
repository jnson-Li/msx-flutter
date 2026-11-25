import 'package:msx/msx_apis/msx_settings/msx_user_setting_repository.dart';
import 'package:msx/msx_biz/msx_settings/msx_index.dart';
import 'package:msx/msx_biz/msx_settings/msx_model/msx_settings_model.dart';
import 'package:msx/msx_biz/msx_settings/msx_notice_enum.dart';
import 'package:msx/msx_biz/msx_settings/msx_settings_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart';

import 'package:msx/msx_common/logger.dart';

/// 个人中心-消息中心 tab
class MSXMessageCenterTabPage extends StatefulWidget {
  const MSXMessageCenterTabPage({super.key});

  @override
  State<MSXMessageCenterTabPage> createState() => MSX_MessageCenterTabPageState();
}

class MSX_MessageCenterTabPageState extends State<MSXMessageCenterTabPage>
    with LifecycleAware, LifecycleMixin, AutomaticKeepAliveClientMixin {
  final _settingRepository = MSXUserSettingRepository();
  final MSXSettingsRepository _repository = MSXSettingsRepository();
  var _currentLang = "";
  bool? _currentPermission;

  bool _marketEmailBool = false; //市场营销邮件
  bool _systemMsgBool = false; //系统消息
  bool _operateMsgBool = false; //运营消息

  bool dialogShow = false;

  @override
  bool get wantKeepAlive => true;

  initState() {
    super.initState();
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
    super.build(context);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGeneralSettings(),
            MSXCommonDividerLine(color: context.cvColors().borderSubtle)
                .marginSymmetric(horizontal: MSXUIConstants.px_16,vertical: MSXUIConstants.px_8),
            _buildSystemNotification(),
          ],
        ),
      ),
    );
  }

  /// 通用设置
  Widget _buildGeneralSettings() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(left: 16, right: 16),
          height: 26,
          child: Text(
            context.l10n().general_settings,
            style: context.cvColors().textSecond.s14W400,
          ),
        ),
        _buildItem(
          title: context.l10n().device_permissions, //设备权限
          subtitle: context.l10n().modify_in_settings,
          value: _currentPermission ?? false,
          onChanged: (value) {
            if (_currentPermission != null) {
              hostAppRepository.hostAppInfoApi.openSystemNotificationSetting();
            }
          },
        ),
        _buildItem(
          title: context.l10n().settings_notification_language,
          subtitle: context.l10n().msg_center_notification_center_tip,
          otherWidget: InkWell(
            onTap: () {
              context.push(
                  MSXSettingsRouters.settingsNotificationLanguagePath(_currentLang));
            },
            child: Row(
              children: [
                Text(_currentLang,
                    style: context.cvColors().textSecond.s14W400),
                const SizedBox(width: 8),
                SvgPicture.asset(
                  context.assetNoDark(MsximageAsset.assetSvgMsxUserRightIcon),
                  width: 16,
                  height: 16,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textSecond,
                    BlendMode.srcATop,
                  ),
                )
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// app 系统通知
  Widget _buildSystemNotification() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.only(left: 16, right: 16),
          height: 26,
          child: Text(
            context.l10n().app_system_notification,
            style: context.cvColors().textThird.s14W400,
          ),
        ),
        _buildItem(
          title: context.l10n().marketing_email,
          subtitle: context.l10n().marketing_email_tip,
          value: _marketEmailBool,
          onChanged: (value) {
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
          },
        ),
        _buildItem(
          title: context.l10n().system_messages,
          subtitle: context.l10n().system_messages_tip,
          value: _systemMsgBool,
          onChanged: (value) {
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
          },
        ),
        _buildItem(
          title: context.l10n().operational_messages,
          subtitle: context.l10n().operational_messages_tip,
          value: _operateMsgBool,
          showTitleTipsIcon: true,
          tipsIconTap: () {
            showBasicDialog(
                context: context,
                title: context.l10n().site_notification_push, //站内通知推送
                content: context.l10n().site_notification_push_content,
                positiveText: context.l10n().jc_sure);
          },
          onChanged: (value) {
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
          },
        ),
      ],
    );
  }

  Widget _buildItem({
    required String title,
    required String subtitle,
    bool? value,
    ValueChanged<bool>? onChanged,
    Widget? otherWidget,
    bool? showTitleTipsIcon,
    VoidCallback? tipsIconTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: context.cvColors().textFirst.s16W400,
                    ),
                    Visibility(
                      visible: showTitleTipsIcon ?? false,
                      child: InkWell(
                        onTap: () {
                          tipsIconTap?.call();
                        },
                        child: Container(
                          margin: const EdgeInsets.only(left: 4, top: 2),
                          child:
                          SvgPicture.asset(
                            context.assetNoDark(MsximageAsset.assetSvgMsxIconsTipsIcon),
                            width: 16,
                            height: 16,
                            colorFilter: ColorFilter.mode(
                              context.cvColors().textThird,
                              BlendMode.srcATop,
                            ),
                          )
                        ),
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: context.cvColors().textSecond.s12W400,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          otherWidget ?? MSXJCSwitch(value: value!, onToggle: onChanged!),
        ],
      ),
    );
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      _settingRepository.userGetPushLang().then((value) {
        if (mounted) {
          setState(() {
            _currentLang =
                MSXApiParamsLangUtils().tagToLangString(value ?? "") ?? "";
          });
        } else {
          _currentLang =
              MSXApiParamsLangUtils().tagToLangString(value ?? "") ?? "";
        }
      }).onError((error, stackTrace) {
        logger.e(error);
      });

      hostAppRepository.hostAppInfoApi
          .notificationPermissionsAccepted()
          .then((value) {
        if (mounted) {
          setState(() {
            _currentPermission = value;
          });
        } else {
          _currentPermission = value;
        }
      }).onError((error, stackTrace) {
        logger.e(error);
      });
    }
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
}
