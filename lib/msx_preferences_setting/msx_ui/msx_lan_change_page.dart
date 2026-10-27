import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';
import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import '../../msx_common/logger.dart';

class MSXLanChangePage extends StatefulWidget {
  const MSXLanChangePage({
    Key? key,
    this.loadCurrentLanguage,
    this.refreshCurrencyConfig,
    this.applyLanguage,
  }) : super(key: key);

  // 页面异步依赖可在回归测试中替换，隔离 MMKV、网络和全局语言重建。
  @visibleForTesting
  final Future<String> Function()? loadCurrentLanguage;
  @visibleForTesting
  final Future<void> Function()? refreshCurrencyConfig;
  @visibleForTesting
  final Future<bool> Function(MSXLanModel)? applyLanguage;

  @override
  MSXLanChangePageState createState() => MSXLanChangePageState();
}

class MSXLanChangePageState extends State<MSXLanChangePage> {
  late List<MSXLanModel> list;
  late List<MSXLanModel> filteredList; // 添加过滤后的列表
  String searchText = "";

  String? currentLanKeyValue;
  bool _isChangingLanguage = false;
  int _selectionVersion = 0;

  @override
  void initState() {
    super.initState();
    list = MSXLanModel.getAllLan();
    filteredList = list;
    _loadCurrentLanguage();
  }

  Future<void> _loadCurrentLanguage() async {
    final selectionVersion = _selectionVersion;
    try {
      final value = await (widget.loadCurrentLanguage?.call() ??
          MSXLocalizationUtils().getCurrentLan());
      // 读取期间可能已退出页面或开始切换，旧读取结果不得更新已销毁页面或覆盖选择。
      if (!mounted || selectionVersion != _selectionVersion) return;
      setState(() {
        currentLanKeyValue = value == 'cn' ? 'zh_CN' : value;
      });
    } catch (error) {
      logger.e('读取当前语言失败：${error.runtimeType}');
    }
  }

  // 搜索语言
  void _filterLanguages(String query) {
    setState(() {
      searchText = query;
      if (query.isEmpty) {
        filteredList = list;
      } else {
        filteredList = list.where((language) {
          return language.content.toLowerCase().contains(query.toLowerCase()) ||
              language.key.toLowerCase().contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  // 清除搜索方法
  void _clearSearch() {
    setState(() {
      searchText = "";
      filteredList = list;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().lan_change,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: MSXSearchBoxWidget(
              hintText: context.l10n().jc_search,
              onChange: (value) {
                _filterLanguages(value);
              },
              onCleanComplete: (value) {
                _clearSearch();
              },
            ),
          ),
          // Container(
          //   margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          //   decoration: BoxDecoration(
          //     color: context.cvColors().bgSecond,
          //     borderRadius: BorderRadius.circular(6),
          //   ),
          //   child: Row(
          //     crossAxisAlignment: CrossAxisAlignment.start,
          //     children: [
          //       Padding(
          //         padding: const EdgeInsets.only(right: 8),
          //         child: SvgPicture.asset(
          //           context.assetNoDark(MsximageAsset.assetSvgMsxIconsTipsDark),
          //           width: 16,
          //           height: 16,
          //           colorFilter:
          //               ColorFilter.mode(context.cvColors().textFirst, BlendMode.srcATop),
          //         ),
          //       ),
          //       Expanded(
          //         child: Text(
          //           context.l10n().mine_language_setting_tip,
          //           style: context.cvColors().textFirst.s12W400,
          //         ),
          //       ),
          //     ],
          //   ),
          // ),
          Expanded(
            child: filteredList.isEmpty
                ? const MSXEmptyDataWidget()
                : ListView.builder(
                    itemBuilder: _itemBuilder,
                    itemCount: filteredList.length,
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> updateData() {
    return widget.refreshCurrencyConfig?.call() ??
        MSXCurrencyConfigRepository().updateCurrencyConfig();
  }

  Future<void> _onTapItem(MSXLanModel item) async {
    if(currentLanKeyValue == item.keyValue) return;
    await updateData();
    if (!mounted) return;
    MSXEventsTrackUtil.track('set_language', properties: {
      'pre_notification_language': currentLanKeyValue,
      'notification_language': item.keyValue,
    });
    setState(() {
      currentLanKeyValue = item.keyValue;
    });
    await (widget.applyLanguage?.call(item) ??
        MSXLanguageUtils.updateLocalLanguage(
            language: item.key, apiLanguageCode: item.keyValue));
    // 更新全局语言可能重建路由，不能再使用旧页面的 context 执行返回。
    if (!mounted) return;
    context.popHybrid(item);
  }

  // 一次只处理一个选择，避免快速点击使多个请求在语言重建后回写旧 State。
  // 页面销毁后忽略迟到结果和错误提示，但仍释放本次操作的 loading。
  Future<void> _selectLanguage(MSXLanModel item) async {
    if (!mounted || _isChangingLanguage ||
        currentLanKeyValue == item.keyValue) {
      return;
    }
    _isChangingLanguage = true;
    _selectionVersion++;
    MSXLoading.show();
    try {
      await _onTapItem(item);
    } catch (error) {
      logger.e('切换语言失败：${error.runtimeType}');
      if (mounted) {
        XCMToast.error(context.l10n().set_fail);
      }
    } finally {
      _isChangingLanguage = false;
      MSXLoading.dismiss();
    }
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    final item = filteredList[index]; // 使用过滤后的列表
    return InkWell(
      onTap: () => _selectLanguage(item),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        height: 56,
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                item.content,
                style: context.cvColors().textFirst.s16W400,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Visibility(
                visible: currentLanKeyValue == item.key || currentLanKeyValue == item.keyValue,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIconV2),
                    width: 20, height: 20))
          ],
        ),
      ),
    );
  }
}

class MSXLanModel {
  String key;
  String keyValue;
  String content;

  MSXLanModel({required this.key, required this.keyValue, required this.content});

  static List<MSXLanModel> getAllLan() {
    return [
      MSXLanModel(key: 'en', keyValue: 'en', content: 'English'),
      MSXLanModel(key: 'cn', keyValue: 'zh_CN', content: '简体中文'),
      MSXLanModel(key: 'hk', keyValue: 'zh_TW', content: '繁體中文'),
      // 日语
      MSXLanModel(key: 'ja', keyValue: 'ja', content: '日本語'),
      // 韩语
      MSXLanModel(key: 'ko', keyValue: 'ko', content: '한국어'),
      // 越南语
      // MSXLanModel(key: 'vi', keyValue: 'vi', content: 'Tiếng Việt'),
      // 泰语
      // MSXLanModel(key: 'th', keyValue: 'th', content: 'ภาษาไทย'),
      // 西班牙语
      // MSXLanModel(key: 'es', keyValue: 'es', content: 'Español'),
      // 土耳其语
      // MSXLanModel(key: 'tr', keyValue: 'tr', content: 'Türkçe'),
      // 印地语
      // MSXLanModel(key: 'hi', keyValue: 'hi', content: 'हिन्दी'),
      // 印尼语
      // MSXLanModel(key: 'in', keyValue: 'in', content: 'Bahasa Indonesia'),
      // 马来西亚 马来语
      // MSXLanModel(key: 'ms', keyValue: 'ms', content: 'Bahasa Malaysia'),
      // 菲律宾语
      // MSXLanModel(key: 'fil', keyValue: 'fil', content: 'Filipino'),
      // 柬埔寨 高棉语
      // MSXLanModel(key: 'km', keyValue: 'km', content: 'ភាសាខ្មែរ'),
      // 意大利语
      // MSXLanModel(key: 'it', keyValue: 'it', content: 'Italiano'),
      // 法语
      // MSXLanModel(key: 'fr', keyValue: 'fr', content: 'Français'),
      // 德语
      // MSXLanModel(key: 'de', keyValue: 'de', content: 'Deutsch'),
      // 葡萄牙语
      // MSXLanModel(key: 'pt', keyValue: 'pt', content: 'Portuguese'),
      // 阿拉伯语
      // MSXLanModel(key: 'ar', keyValue: 'ar', content: 'Arabic'),
    ];
  }
}
