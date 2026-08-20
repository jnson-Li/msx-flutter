import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_constants/msx_ui_constants.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_apis/msx_settings/msx_user_setting_repository.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_scope_function.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

/// 通知语言设置
class MSXNotificationsLanguageSettingsPage extends StatefulWidget {
  final String currentLang;
  const MSXNotificationsLanguageSettingsPage(
      {super.key, required this.currentLang});

  @override
  State<MSXNotificationsLanguageSettingsPage> createState() =>
      MSX_NotificationsLanguageSettingsPageState();
}

class MSX_NotificationsLanguageSettingsPageState
    extends State<MSXNotificationsLanguageSettingsPage> {
  var _currentLanguageIndex = 0;
  final langs = [
    'English',
    '简体中文',
    // '繁體中文',
    // 日语
    // '日本語',
    // 韩语
    // '한국어',
    // 越南语
    // 'Tiếng Việt',
    // 泰语
    // 'ภาษาไทย',
    // 印地语
    // 'हिन्दी',
    // 西班牙语
    // 'Español',
    // 土耳其语
    // 'Türkçe',
    // 印尼语
    // 'Bahasa Indonesia',
    // 'Русский',
  ];

  final _settingRepository = MSXUserSettingRepository();

  @override
  void initState() {
    super.initState();
    _currentLanguageIndex = langs.indexOf(widget.currentLang);
  }

  @override
  Widget build(BuildContext context) {
    final items = langs.mapIndexed(
          (index, element) {
        return InkWell(
          onTap: () {
            if (_currentLanguageIndex != index) {
              final langTag = MSXApiParamsLangUtils().langToTag(element);
              langTag?.also((self) async {
                try {
                  MSXLoading.show();
                  await _settingRepository.userSetPushLang(langTag);
                  setState(() {
                    _currentLanguageIndex = index;
                  });
                  MSXLoading.dismiss();
                } catch (e) {
                  MSXLoading.dismiss();
                  logger.e(e);
                }
              });
            }
          },
          child: _buildItem(
              lang: element, isChecked: index == _currentLanguageIndex),
        );
      },
    ).toList();
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().settings_notification_language),
      body: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16,vertical: 8),
          child: Text(context.l10n().settings_change_notification_lang_tips,
              style: context.cvColors().textThird.s14W400),
        ),
        Expanded(child: ListView(children: items)),
      ]),
    );
  }

  Widget _buildItem({required String lang, required bool isChecked}) {
    return Column(children: [
      Container(
        padding: EdgeInsets.symmetric(horizontal: 16),
        height: 56,
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(lang, style: context.cvColors().textFirst.s16W400)),
            Visibility(
                visible: isChecked,
                child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2),
                    width: 20,
                    height: 20))
          ],
        ),
      ),
    ]);
  }
}
