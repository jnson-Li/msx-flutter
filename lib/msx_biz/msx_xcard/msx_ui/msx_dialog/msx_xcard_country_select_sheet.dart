import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_region_helper.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 展示开卡国籍/居住国/手机区号选择底部弹窗（对齐设计稿 `选择国籍 · 国家列表 · APP.png` 与 Web `CountrySelectSheet.jsx`）
Future<MSXXCardCountryOption?> showXCardCountrySelectSheet(
  BuildContext context, {
  required String title,
  required List<MSXXCardCountryOption> options,
  String? initialCode,
  bool showAreaCode = false,
}) {
  return showModalBottomSheet<MSXXCardCountryOption>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) => MSXXCardCountrySelectSheet(
      title: title,
      options: options,
      initialCode: initialCode,
      showAreaCode: showAreaCode,
    ),
  );
}

/// 支持关键词搜索、国旗展示与区号模式的国家/地区底部选择弹窗组件
class MSXXCardCountrySelectSheet extends StatefulWidget {
  final String title;
  final List<MSXXCardCountryOption> options;
  final String? initialCode;
  final bool showAreaCode;

  const MSXXCardCountrySelectSheet({
    super.key,
    required this.title,
    required this.options,
    this.initialCode,
    this.showAreaCode = false,
  });

  @override
  State<MSXXCardCountrySelectSheet> createState() =>
      _MSXXCardCountrySelectSheetState();
}

class _MSXXCardCountrySelectSheetState
    extends State<MSXXCardCountrySelectSheet> {
  final TextEditingController _searchController = TextEditingController();
  late String _selectedCode;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    final initUpper = (widget.initialCode ?? '').trim().toUpperCase();
    final hasMatch =
        initUpper.isNotEmpty && widget.options.any((e) => e.code == initUpper);
    _selectedCode = hasMatch ? initUpper : '';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 按输入关键词过滤国家列表（支持简繁英文名称、二字码与手机区号搜索）
  List<MSXXCardCountryOption> _filteredOptions() {
    final kw = _keyword.trim().toLowerCase();
    if (kw.isEmpty) return widget.options;
    return widget.options.where((item) {
      return item.nameZh.toLowerCase().contains(kw) ||
          item.nameZhTw.toLowerCase().contains(kw) ||
          item.nameEn.toLowerCase().contains(kw) ||
          item.code.toLowerCase().contains(kw) ||
          item.areaCode.toLowerCase().contains(kw);
    }).toList(growable: false);
  }

  /// 解析当前上下文是否为深色模式（优先响应顶层 MSXAppTheme，无挂载时兼容 Theme.brightness 与 Get.isDarkMode）
  bool _isDarkTheme(BuildContext context) {
    final inherited = MSXAppTheme.maybeOf(context);
    final themeBrightness = Theme.of(context).brightness;
    if (inherited != null) {
      return inherited.theme.colors.bgFirst.computeLuminance() < 0.5;
    }
    return themeBrightness == Brightness.dark ||
        MSXAppInfoManager().isDark() ||
        Get.isDarkMode;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _isDarkTheme(context);
    final bgColor = isDark ? const Color(0xFF161B26) : Colors.white;
    final inputBg = isDark ? const Color(0xFF1F242F) : const Color(0xFFF2F4F6);
    final secondaryBtnBg =
        isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6);
    final lang = MSXXCardOpenCardStrings.getCurrentLanguageCode(context);
    final filtered = _filteredOptions();

    // 国家/区号底部弹窗主体：顶部左右对称标题栏、全圆角胶囊搜索输入框、国家列表与底部双胶囊按钮
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).padding.bottom + 16,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: context.font18().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 20,
                    color: context.cvColors().textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 全圆角胶囊搜索输入框区域
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: inputBg,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  size: 18,
                  color: context.cvColors().textSecond,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('xcard_country_search_input'),
                    controller: _searchController,
                    onChanged: (val) => setState(() => _keyword = val),
                    style: context.font14().copyWith(
                          color: context.cvColors().textFirst,
                        ),
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      hintText: MSXXCardOpenCardStrings.tr(context, 'search'),
                      hintStyle: context.font14().copyWith(
                            color: context.cvColors().textSecond,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 国家与区号滚动列表区域
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      MSXXCardOpenCardStrings.tr(context, 'no_data'),
                      style: context.font14().copyWith(
                            color: context.cvColors().textSecond,
                          ),
                    ),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (ctx, index) {
                      final item = filtered[index];
                      final isSelected = item.code == _selectedCode;
                      return InkWell(
                        key: Key('xcard_country_option_${item.code}'),
                        onTap: () => setState(() => _selectedCode = item.code),
                        child: SizedBox(
                          height: 52,
                          child: Row(
                            children: [
                              // 优先命中本地静态 PNG 国旗（含 TW.png），对 XK/YT 等未内置地区按 Web 同源 flagcdn.com 兜底加载，失败再降级地球占位图
                              MSXCountryFlagWidget(
                                key: Key('xcard_country_flag_${item.code}'),
                                shortName: item.flagShortName,
                                flagUrl: item.flagFallbackUrl,
                                width: 22,
                                height: 22,
                                fit: BoxFit.cover,
                                isCircle: true,
                                placeholderWidget: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF1F242F)
                                        : const Color(0xFFF2F4F6),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: SvgPicture.asset(
                                    'assets/images/icon/global_simple.svg',
                                    width: 14,
                                    height: 14,
                                    colorFilter: ColorFilter.mode(
                                      context.cvColors().textSecond,
                                      BlendMode.srcIn,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.displayNameForLanguage(lang),
                                  style: context.font16().copyWith(
                                        color: context.cvColors().textFirst,
                                        fontWeight: FontWeight.w400,
                                      ),
                                ),
                              ),
                              if (widget.showAreaCode &&
                                  item.areaCode.isNotEmpty) ...[
                                Text(
                                  '+${item.areaCode}',
                                  style: context.font14().copyWith(
                                        color: context.cvColors().textSecond,
                                      ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              if (isSelected)
                                Icon(
                                  Icons.check_circle,
                                  size: 20,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF101828),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),

          // 底部取消与确定全圆角胶囊按钮栏
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TextButton(
                    key: const Key('xcard_country_cancel_btn'),
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      backgroundColor: secondaryBtnBg,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      MSXXCardOpenCardStrings.tr(context, 'cancel'),
                      style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    key: const Key('xcard_country_confirm_btn'),
                    onPressed: _selectedCode.isEmpty
                        ? null
                        : () {
                            MSXXCardCountryOption? matched;
                            for (final opt in widget.options) {
                              if (opt.code == _selectedCode) {
                                matched = opt;
                                break;
                              }
                            }
                            Navigator.of(context).pop(matched);
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          isDark ? Colors.white : const Color(0xFF101828),
                      foregroundColor:
                          isDark ? const Color(0xFF101828) : Colors.white,
                      disabledBackgroundColor: isDark
                          ? const Color(0xFF1F242F)
                          : const Color(0xFFD0D5DD),
                      disabledForegroundColor:
                          isDark ? const Color(0xFF667085) : Colors.white,
                      elevation: 0,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      MSXXCardOpenCardStrings.tr(context, 'confirm'),
                      style: context.font14().copyWith(
                            color: _selectedCode.isNotEmpty
                                ? (isDark
                                    ? const Color(0xFF101828)
                                    : Colors.white)
                                : (isDark
                                    ? const Color(0xFF667085)
                                    : Colors.white),
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
