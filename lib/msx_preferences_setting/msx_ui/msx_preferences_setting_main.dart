import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:io';

import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_biz/msx_user_center/msx_about_jc_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_clear_cache_event_bus.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_page.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_k_line/msx_time_zone/msx_time_zone_setting_controller.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_app_evaluation_and_suggestions_sheet.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_biz/msx_settings/msx_index.dart';
import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_untils/msx_deep_link_util.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_futures_input_view.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_currency_set_page.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_diagnostic_log_confirmation.dart';
import 'package:msx/msx_preferences_setting/msx_ui/msx_lan_change_page.dart';

class MSXPreferencesSettingMain extends ConsumerStatefulWidget {
  const MSXPreferencesSettingMain({Key? key}) : super(key: key);

  @override
  ConsumerState<MSXPreferencesSettingMain> createState() =>
      MSXPreferencesSettingMainState();
}

class MSXPreferencesSettingMainState
    extends ConsumerState<MSXPreferencesSettingMain>
    with LifecycleAware, LifecycleMixin {
  bool? _isGreenUpRedDown;

  String? currentLanKeyValue;

  String? currentCurrency;

  int _cacheSize = 0;
  bool _diagnosticUploadInProgress = false;

  MSXNetworkLine _currentLine = MSXLineSwitchManager().currentLine;

  String? currentTheme;

  final _webRouterController = TextEditingController();

  var showLan = "English";

  @override
  void initState() {
    super.initState();
    setMethodCallHandler(context);
    // 从本地存储读取用户偏好，而不是从 appInfo 读取实际生效主题。
    _loadCurrentTheme();
    MSXLocalizationUtils().getCurrentLan().then((value) {
      if (value == "cn") {
        currentLanKeyValue = "zh_CN";
        showLan = lanKeyShowContent();
      } else {
        setState(() {
          currentLanKeyValue = value;
          showLan = lanKeyShowContent();
        });
      }
    });
    currentCurrency = MSXConvertRepository().currency;
    eventBus.on<MSXClearCacheEvent>().listen((event) {
      setState(() {
        _cacheSize = 0;
      });
    });
  }

  Future<void> _loadCurrentTheme() async {
    final theme = await MSXAppThemeUtils().getAppTheme();
    if (!mounted) {
      return;
    }
    setState(() {
      currentTheme = theme;
    });
  }

  // 获取主题模式的显示文本
  String _getThemeDisplayText(BuildContext context) {
    if (currentTheme == 'light') {
      return context.l10n().user_center_day_mode;
    } else if (currentTheme == 'dark') {
      return context.l10n().user_center_night_mode;
    } else if (currentTheme == 'system') {
      return context.l10n().user_center_system_mode;
    }
    return context.l10n().user_center_day_mode;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().user_center_settings),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buidlSectionTitle(context.l10n().general_settings),

            _buildItem(context,
                leftTitle: context.l10n().mine_language,
                rightText: showLan, onTap: () {
              context.push(MSXRouterManifest.lanChange).then((value) {
                if (value != null) {
                  var bean = value as MSXLanModel;
                  setState(() {
                    currentLanKeyValue = value.keyValue;
                    showLan = lanKeyShowContent();
                  });
                }
              });
            }),
            _buildItem(context,
                leftTitle: context.l10n().user_center_pricing_method,
                rightText: currentCurrency,
                isRightTextRegular: true, onTap: () {
              context.push(MSXRouterManifest.currencySet).then((value) {
                if (mounted && value is MSXCurrencyModel) {
                  final bean = value;
                  setState(() {
                    currentCurrency = bean.content;
                  });
                }
              });
            }),
            _buildItem(context,
                leftTitle: context.l10n().user_center_theme_mode,
                rightText: _getThemeDisplayText(context), onTap: () {
              context.push(MSXSettingsRouters.themeModelPath).then((value) {
                // 从本地存储重新加载用户的主题选择
                _loadCurrentTheme();
              });
            }),
            Visibility(
              visible: _isGreenUpRedDown != null,
              child: _buildItem(context,
                  leftTitle: context.l10n().setting_up_down_settings,
                  rightSvg: _isGreenUpRedDown == true
                      ? MsximageAsset.assetSvgMsxUserRedDownGreenUp
                      : MsximageAsset.assetSvgMsxUserRedUpGreenDown, onTap: () {
                context.push(MSXSettingsRouters.colorsSettingsPath);
              }),
            ),
            _buildItem(context,
                leftTitle: context.l10n().user_setting_timezone_title,
                rightText: MSXTimeZoneSettingController.getTimeZoneString(
                    context, timeZoneSettingController.timezoneInHour),
                onTap: () {
              context
                  .push(MSXRouterManifest.klineTimeZoneSetting)
                  .then((value) {
                setState(() {});
              });
            }),
            MSXCommonDividerLine(
                    color: context.cvColors().borderSubtle, lineHeight: 0.5)
                .marginSymmetric(horizontal: MSXUIConstants.px_16),

            _buidlSectionTitle(context.l10n().network_settings),

            _buildItem(context,
                leftTitle: context.l10n().center_clean_stash,
                rightText: '${_cacheSize.toDecimalString()} MB', onTap: () {
              showBasicDialog(
                context: context,
                title: context.l10n().confirm_clear_title,
                showIconWidget: true,
                content: context.l10n().confirm_clear_content,
                negativeText: context.l10n().cancel,
                positiveText: context.l10n().jc_sure,
                positiveOnPressed: () {
                  context.popHybrid();
                  eventBus.fire(MSXClearCacheEvent());
                  try {
                    clearCache().then((value) {
                      MSXCurrencyConfigRepository().cleanUpdateCurrencyConfig();
                    });
                  } catch (e) {
                    logger.e('$e');
                  }
                },
              );
            }),
            _buildItem(context,
                leftTitle: context.l10n().center_line_switch,
                rightText: _currentLine.name, onTap: () {
              Navigator.push(
                context,
                MSXPerformancePageRoute(builder: (context) => const MSXLineSwitchPage()),
              );
            }),
            MSXCommonDividerLine(
                    color: context.cvColors().borderSubtle, lineHeight: 0.5)
                .marginSymmetric(horizontal: MSXUIConstants.px_16),

            _buidlSectionTitle(context.l10n().jc_other),
            
            _buildItem(context, leftTitle: context.l10n().about_us, onTap: () {
              Navigator.push(
                context,
                MSXPerformancePageRoute(builder: (context) => const MSXAboutJCPage()),
              );
            }),
            _buildItem(context,
                leftTitle: context.l10n().evaluation_and_suggestions,
                onTap: () {
              /// 评价框
              if (MSXUserInfoManager().isLogin()) {
                showAppFeedbackBottomSheet(context);
              } else {
                pushToLogin();
              }
            }),
            // 仅在归档可用时提供发送入口，无有效密钥时隐藏诊断日志功能。
            DiagnosticLogUploadVisibility(
              canArchive: !MSXUserBehaviorTracker().isMemoryOnly,
              child: _buildItem(
                context,
                leftTitle: context.l10n().send_diagnostic_logs,
                onTap: () => _confirmDiagnosticLogUpload(context),
              ),
            ),
            _debugWidget()
          ],
        ),
      ),
    );
  }

  /// 测试阶段可见
  Widget _debugWidget() {
    return Visibility(
        visible: kDebugMode || isDevelopEnv || isTestEnv,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MSXCommonDividerLine(
                    color: context.cvColors().borderSubtle, lineHeight: 0.5)
                .marginSymmetric(horizontal: MSXUIConstants.px_16),
            Padding(
              padding: const EdgeInsets.only(left: 16, top: 24, bottom: 4),
              child: Text('工具相关(测试阶段可见)',
                  style: context.cvColors().textThird.s12W400),
            ),
            _buildItem(context, leftTitle: '跳转 web 路由(web 测试)', onTap: () {
              _webRouterController.text = "";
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
                      controller: _webRouterController,
                      keyboardType: TextInputType.url,
                    ),
                  ),
                  context: context,
                  positiveOnPressed: () {
                    Navigator.of(context).pop();
                    final url = _webRouterController.text;
                    if (url.startsWith('http')) {
                      pushToWebView(url: url);
                    } else {
                      XCMToast.error("请输入或者粘贴正确的网址");
                    }
                  });
            }),
            if (!MSXUserBehaviorTracker().isMemoryOnly)
              _buildItem(context, leftTitle: '生成本地日志', onTap: () {
                EasyThrottle.throttle(
                    'app-send-log', const Duration(milliseconds: 1000), () {
                  showBasicDialog(
                    context: context,
                    title: context.l10n().hint,
                    content: context.l10n().send_log_dialog_content,
                    negativeText: context.l10n().cancel,
                    positiveText: context.l10n().send,
                    positiveOnPressed: () {
                      _generateLocalLog(context);
                    },
                  );
                });
              }),
          ],
        ));
  }

  Widget _buidlSectionTitle(String titleText) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, top: 26, bottom: 10, right: 16),
      child: Text(titleText,
          style: context.cvColors().textThird.s14W400),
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
          Stack(
            children: [
              rightSvg != null
                  ? SvgPicture.asset(context.assetNoDark(rightSvg),
                      width: 18, height: 18)
                  : Text(
                      rightText ?? '',
                      textAlign: TextAlign.end,
                      style: context
                          .cvColors()
                          .textSecond
                          .s14W400
                          .copyWith(height: 18 / 14),
                    ),
              if (isShowUpgradeRed == true) ...[
                Positioned(
                    right: 2,
                    child: Container(
                      width: 8,
                      height: 8,
                      padding: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        color: context.cvColors().textError,
                        shape: BoxShape.circle,
                      ),
                    ))
              ]
            ],
          ),
          const SizedBox(width: 4),
          SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                  noDark: true),
              width: MSXUIConstants.px_18,
              height: MSXUIConstants.px_18,
              colorFilter: ColorFilter.mode(
                  context.cvColors().textThird, BlendMode.srcATop))
        ]),
      ),
    );
  }

  void getUpDownColor() {
    final value = MSXMMKVUtil.getString(
        MSXMmkvKeyConstants.MSXUpDownColorSettingsPage,
        defaultValue: "")!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _isGreenUpRedDown = value.isEmpty || value.toBool();
        });
      }
    });
  }

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      setState(() {
        _currentLine = MSXLineSwitchManager().currentLine;
      });
      // 从本地存储重新加载用户的主题选择，确保从主题模式页面返回后显示正确
      _loadCurrentTheme();
      getUpDownColor();
      _getCacheSize();
    }
  }

  String lanKeyShowContent() {
    var list = MSXLanModel.getAllLan();
    return list.firstWhereOrNull((element) {
          // 如果 currentLanKeyValue 是 'zh'，则匹配 'zh_CN'
          // 否则，直接匹配 currentLanKeyValue
          return (currentLanKeyValue == 'zh' || currentLanKeyValue == "cn")
              ? element.keyValue == 'zh_CN'
              : element.keyValue == currentLanKeyValue;
        })?.content ??
        'English'; // 如果没有找到匹配的项，返回 'English'
  }

  void _getCacheSize() {
    getCacheSize().then((value) {
      setState(() {
        _cacheSize = value;
      });
    });
  }

  Future<int> getCacheSize() async {
    Directory cacheDir = await getTemporaryDirectory();
    int cacheSize = 0;
    await for (FileSystemEntity entity
        in cacheDir.list(recursive: true, followLinks: false)) {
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
    } else {}
  }

  void _sendLogToServer(BuildContext context) {
    if (!mounted || _diagnosticUploadInProgress) return;
    if (MSXUserBehaviorTracker().isMemoryOnly) {
      XCMToast.error(context.l10n().send_log_failure);
      return;
    }
    final uid = MSXUserInfoManager().userId;
    _diagnosticUploadInProgress = true;
    MSXLoading.show();
    MSXUserBehaviorTracker().uploadLogArchive(
        uid: uid,
        onCompleted: (success, file) {
          _diagnosticUploadInProgress = false;
          MSXLoading.dismiss();
          if (!mounted) return;
          if (success) {
            XCMToast.success(context.l10n().send_log_success);
          } else {
            XCMToast.error(context.l10n().send_log_failure);
          }
        });
  }

  // 上传前必须让用户知情并确认；取消或关闭弹窗时不触发归档生成和网络请求。
  void _confirmDiagnosticLogUpload(BuildContext context) {
    if (_diagnosticUploadInProgress) return;
    EasyThrottle.throttle('app-send-diagnostic-log',
        const Duration(milliseconds: 1000), () {
      showDiagnosticLogUploadConfirmation(
        context: context,
        onConfirm: () => _sendLogToServer(context),
      );
    });
  }

  void _generateLocalLog(BuildContext context) {
    MSXLoading.show();
    MSXUserBehaviorTracker().debugCreateLogArchive().then((value) {
      MSXLoading.dismiss();
      XCMToast.success('生成本地日志成功');
      context.popHybrid();
    }).catchError((error) {
      MSXLoading.dismiss();
      XCMToast.error('生成本地日志失败');
      context.popHybrid();
    });
  }
}
