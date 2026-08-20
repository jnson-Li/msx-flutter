import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_upgrade/msx_app_theme_utils.dart';

/// 主题设置
class MSXThemeModePage extends StatefulWidget {
  const MSXThemeModePage({super.key});

  @override
  State<MSXThemeModePage> createState() => MSX_ThemeModePageState();
}

class MSX_ThemeModePageState extends State<MSXThemeModePage> {

  var currentTheme = MSXAppInfoManager().appInfo?.themeMode;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context
          .l10n()
          .user_center_theme_mode),
      body: Container(
        color: context.cvColors().bgFirst,
        child: Column(
          children: [
            _buildItem(context
                .l10n()
                .user_center_day_mode, currentTheme == 'light', () {
              if (currentTheme != 'light') {
                _changeThemeMode(true);
              }
            }),
            _buildItem(context
                .l10n()
                .user_center_night_mode, currentTheme != 'light', () {
              if (currentTheme == 'light') {
                _changeThemeMode(false);
              }
            }),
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
            Text(title, style: context
                .cvColors()
                .textFirst
                .s16W400),
            const Spacer(),
            Visibility(
                visible: showChecked,
                child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2),
                    width: 20,
                    height: 20))
          ],
        ),
      ),
    );
  }

  // 修改主题模式
  Future<void> _changeThemeMode(bool isLight) async {
    try {
      final repository = MSXHostAppRepository();
      // themeChanged 内部会同步 Flutter 状态、Android SystemChrome、iOS 原生主题与状态栏
      repository.themeChanged(!isLight ? 1 : 0);
      MSXAppThemeUtils().saveAppThemeToLocal(!isLight);
      final appInfo = await MSXAppInfoUtils().getAppInfo();
      MSXRequest().appInfo = appInfo;

      MSXLoading.show();
      // 延迟返回，确保主题切换完成
      await Future.delayed(const Duration(milliseconds: 200));
      MSXLoading.dismiss();
      if (mounted) {
        context.pop();
      }

    } catch (e) {
    }
  }
}