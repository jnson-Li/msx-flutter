import 'package:flutter/scheduler.dart';
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';

/// 主题设置
class MSXThemeModePage extends StatefulWidget {
  const MSXThemeModePage({super.key});

  @override
  State<MSXThemeModePage> createState() => MSX_ThemeModePageState();
}

class MSX_ThemeModePageState extends State<MSXThemeModePage> {
  String? currentTheme;

  @override
  void initState() {
    super.initState();
    _loadCurrentTheme();
  }

  // appInfo 保存实际主题，设置页从 MMKV 读取用户选择的 light/dark/system。
  Future<void> _loadCurrentTheme() async {
    final theme = await MSXAppThemeUtils().getAppTheme();
    if (!mounted) {
      return;
    }
    setState(() {
      currentTheme = theme;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().user_center_theme_mode),
      body: Container(
        color: context.cvColors().bgFirst,
        child: Column(
          children: [
            // 日间模式
            _buildItem(
              context.l10n().user_center_day_mode,
              currentTheme == 'light',
              () {
                if (currentTheme != 'light') {
                  _changeThemeMode('light');
                }
              },
            ),
            // 夜间模式
            _buildItem(
              context.l10n().user_center_night_mode,
              currentTheme == 'dark',
              () {
                if (currentTheme != 'dark') {
                  _changeThemeMode('dark');
                }
              },
            ),
            // 跟随系统
            _buildItem(
              context.l10n().user_center_system_mode,
              currentTheme == 'system',
              () {
                if (currentTheme != 'system') {
                  _changeThemeMode('system');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(String title, bool showChecked, GestureTapCallback? onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Text(title, style: context.cvColors().textFirst.s16W400),
            const Spacer(),
            Visibility(
              visible: showChecked,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2),
                width: 20,
                height: 20,
              ),
            )
          ],
        ),
      ),
    );
  }

  /// 修改主题模式
  /// themeMode: "light" | "dark" | "system"
  Future<void> _changeThemeMode(String themeMode) async {
    final previousTheme = currentTheme;
    try {
      // 先更新 UI 状态
      setState(() {
        currentTheme = themeMode;
      });
      MSXLoading.show();

      final repository = MSXHostAppRepository();

      // 保存用户偏好到 MMKV
      await MSXAppThemeUtils().saveAppThemeToLocal(themeMode);

      // 获取实际要应用的主题（system 模式需要根据系统设置决定）
      final actualTheme = MSXAppThemeUtils.resolveThemeMode(
        themeMode,
        platformBrightness:
            SchedulerBinding.instance.platformDispatcher.platformBrightness,
      );

      // themeChanged 内部会同步 Flutter 状态、Android SystemChrome、iOS 原生主题与状态栏
      repository.themeChanged(
        actualTheme == MSXAppThemeUtils.dark ? 1 : 0,
      );

      // 延迟返回，确保主题切换完成
      await Future.delayed(const Duration(milliseconds: 200));
      MSXLoading.dismiss();
      if (mounted) {
        context.pop();
      }
    } catch (error, stackTrace) {
      MSXLoading.dismiss();
      logger.e(
        '切换主题失败，目标模式: $themeMode',
        error: error,
        stackTrace: stackTrace,
      );
      if (mounted) {
        setState(() {
          currentTheme = previousTheme;
        });
        XCMToast.message(context.l10n().set_fail);
      }
    }
  }
}
