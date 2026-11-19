import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_iso_regions_data.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_iso_regions_locales_asia.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_iso_regions_locales_global.dart';
import 'package:msx/msx_biz/msx_xcard/msx_data/msx_xcard_open_card_strings.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

/// KYC 选项通用模型
class KycSelectOption<T> {
  final T value;
  final String label;
  final String? subLabel;
  final String? extra;

  const KycSelectOption({
    required this.value,
    required this.label,
    this.subLabel,
    this.extra,
  });
}

/// 全球速汇 - KYC 选项数据集与交互弹窗
///
/// 严格对齐 Web 端 `src/view/global-transfer/data/country.js`、`tel-phone.js` 及 `enum.js`：
/// 1. 国家/地区标准列表（含中英文名称、2位ISO代码及3位标准代码）
/// 2. 国际手机区号列表（含国别关联）
/// 3. 职业枚举（PMET、蓝领、销售、IT等）
/// 4. 银行账户类型枚举（个人账户、储蓄、活期、支票）
/// 5. 证件类型枚举（护照、身份证、工作许可、其他）
class MSXKYCOptionsData {
  /// 国家/地区数据集
  static const List<Map<String, String>> countryList = [
    {
      'code': 'CN',
      'standardCode': 'CHN',
      'nameZh': '中国',
      'nameEn': 'China',
      'dialCode': '86'
    },
    {
      'code': 'HK',
      'standardCode': 'HKG',
      'nameZh': '中国香港',
      'nameEn': 'Hong Kong',
      'dialCode': '852'
    },
    {
      'code': 'MO',
      'standardCode': 'MAC',
      'nameZh': '中国澳门',
      'nameEn': 'Macao',
      'dialCode': '853'
    },
    {
      'code': 'TW',
      'standardCode': 'TWN',
      'nameZh': '中国台湾',
      'nameEn': 'Taiwan',
      'dialCode': '886'
    },
    {
      'code': 'US',
      'standardCode': 'USA',
      'nameZh': '美国',
      'nameEn': 'United States',
      'dialCode': '1'
    },
    {
      'code': 'GB',
      'standardCode': 'GBR',
      'nameZh': '英国',
      'nameEn': 'United Kingdom',
      'dialCode': '44'
    },
    {
      'code': 'AU',
      'standardCode': 'AUS',
      'nameZh': '澳大利亚',
      'nameEn': 'Australia',
      'dialCode': '61'
    },
    {
      'code': 'SG',
      'standardCode': 'SGP',
      'nameZh': '新加坡',
      'nameEn': 'Singapore',
      'dialCode': '65'
    },
    {
      'code': 'JP',
      'standardCode': 'JPN',
      'nameZh': '日本',
      'nameEn': 'Japan',
      'dialCode': '81'
    },
    {
      'code': 'KR',
      'standardCode': 'KOR',
      'nameZh': '韩国',
      'nameEn': 'South Korea',
      'dialCode': '82'
    },
    {
      'code': 'CA',
      'standardCode': 'CAN',
      'nameZh': '加拿大',
      'nameEn': 'Canada',
      'dialCode': '1'
    },
    {
      'code': 'DE',
      'standardCode': 'DEU',
      'nameZh': '德国',
      'nameEn': 'Germany',
      'dialCode': '49'
    },
    {
      'code': 'FR',
      'standardCode': 'FRA',
      'nameZh': '法国',
      'nameEn': 'France',
      'dialCode': '33'
    },
    {
      'code': 'TH',
      'standardCode': 'THA',
      'nameZh': '泰国',
      'nameEn': 'Thailand',
      'dialCode': '66'
    },
    {
      'code': 'MY',
      'standardCode': 'MYS',
      'nameZh': '马来西亚',
      'nameEn': 'Malaysia',
      'dialCode': '60'
    },
    {
      'code': 'VN',
      'standardCode': 'VNM',
      'nameZh': '越南',
      'nameEn': 'Vietnam',
      'dialCode': '84'
    },
    {
      'code': 'ID',
      'standardCode': 'IDN',
      'nameZh': '印度尼西亚',
      'nameEn': 'Indonesia',
      'dialCode': '62'
    },
    {
      'code': 'PH',
      'standardCode': 'PHL',
      'nameZh': '菲律宾',
      'nameEn': 'Philippines',
      'dialCode': '63'
    },
    {
      'code': 'IN',
      'standardCode': 'IND',
      'nameZh': '印度',
      'nameEn': 'India',
      'dialCode': '91'
    },
    {
      'code': 'AE',
      'standardCode': 'ARE',
      'nameZh': '阿联酋',
      'nameEn': 'United Arab Emirates',
      'dialCode': '971'
    },
    {
      'code': 'BD',
      'standardCode': 'BGD',
      'nameZh': '孟加拉国',
      'nameEn': 'Bangladesh',
      'dialCode': '880'
    },
    {
      'code': 'KH',
      'standardCode': 'KHM',
      'nameZh': '柬埔寨',
      'nameEn': 'Cambodia',
      'dialCode': '855'
    },
    {
      'code': 'IT',
      'standardCode': 'ITA',
      'nameZh': '意大利',
      'nameEn': 'Italy',
      'dialCode': '39'
    },
    {
      'code': 'ES',
      'standardCode': 'ESP',
      'nameZh': '西班牙',
      'nameEn': 'Spain',
      'dialCode': '34'
    },
    {
      'code': 'NL',
      'standardCode': 'NLD',
      'nameZh': '荷兰',
      'nameEn': 'Netherlands',
      'dialCode': '31'
    },
    {
      'code': 'CH',
      'standardCode': 'CHE',
      'nameZh': '瑞士',
      'nameEn': 'Switzerland',
      'dialCode': '41'
    },
    {
      'code': 'SE',
      'standardCode': 'SWE',
      'nameZh': '瑞典',
      'nameEn': 'Sweden',
      'dialCode': '46'
    },
    {
      'code': 'RU',
      'standardCode': 'RUS',
      'nameZh': '俄罗斯',
      'nameEn': 'Russia',
      'dialCode': '7'
    },
    {
      'code': 'NZ',
      'standardCode': 'NZL',
      'nameZh': '新西兰',
      'nameEn': 'New Zealand',
      'dialCode': '64'
    },
    {
      'code': 'BR',
      'standardCode': 'BRA',
      'nameZh': '巴西',
      'nameEn': 'Brazil',
      'dialCode': '55'
    },
    {
      'code': 'MX',
      'standardCode': 'MEX',
      'nameZh': '墨西哥',
      'nameEn': 'Mexico',
      'dialCode': '52'
    },
    {
      'code': 'ZA',
      'standardCode': 'ZAF',
      'nameZh': '南非',
      'nameEn': 'South Africa',
      'dialCode': '27'
    },
  ];

  /// 根据当前应用语言解析国家/地区本地化名称（覆盖全部 11 种应用语言：zh / zh_TW / en / ja / ko / id / ms / th / vi / es / tr）
  static String _resolveCountryDisplayNameForLocale(
    BuildContext context, {
    required String iso2,
    String? fallbackZh,
    String? fallbackEn,
  }) {
    final upperCode = iso2.trim().toUpperCase();
    final rawLang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final canonicalLang = MSXXCardOpenCardStrings.normalizeLanguageTag(rawLang);
    final isoRecord = MSXXCardIsoRegionsData.regionsByIso2[upperCode];

    if (canonicalLang == 'zh_TW') {
      return isoRecord?.nameZhTw ?? fallbackZh ?? isoRecord?.nameEn ?? fallbackEn ?? upperCode;
    }
    if (canonicalLang == 'zh') {
      return isoRecord?.nameZh ?? fallbackZh ?? isoRecord?.nameEn ?? fallbackEn ?? upperCode;
    }
    if (canonicalLang.isNotEmpty && canonicalLang != 'en') {
      final asiaMatch =
          MSXXCardIsoRegionsLocalesAsia.namesByIso2[upperCode]?.byLanguage(
        canonicalLang,
      );
      if (asiaMatch != null && asiaMatch.isNotEmpty) {
        return asiaMatch;
      }
      final globalMatch =
          MSXXCardIsoRegionsLocalesGlobal.namesByIso2[upperCode]?.byLanguage(
        canonicalLang,
      );
      if (globalMatch != null && globalMatch.isNotEmpty) {
        return globalMatch;
      }
    }
    return isoRecord?.nameEn ?? fallbackEn ?? upperCode;
  }

  /// 获取格式化的国家选择项列表
  static List<KycSelectOption<String>> getCountryOptions(BuildContext context) {
    return countryList.map((item) {
      final name = _resolveCountryDisplayNameForLocale(
        context,
        iso2: item['code'] ?? '',
        fallbackZh: item['nameZh'],
        fallbackEn: item['nameEn'],
      );
      final code = item['standardCode']!;
      return KycSelectOption<String>(
        value: code,
        label: '$name ($code)',
        subLabel: item['code'],
      );
    }).toList();
  }

  /// 获取格式化的手机区号选择项列表
  static List<KycSelectOption<String>> getAreaCodeOptions(
      BuildContext context) {
    return countryList.map((item) {
      final name = _resolveCountryDisplayNameForLocale(
        context,
        iso2: item['code'] ?? '',
        fallbackZh: item['nameZh'],
        fallbackEn: item['nameEn'],
      );
      final dial = item['dialCode']!;
      return KycSelectOption<String>(
        value: dial,
        label: '+$dial  $name',
        subLabel: item['code'],
      );
    }).toList();
  }

  /// 获取职业选项列表（对齐 Web 端 getOccupations）
  static List<KycSelectOption<String>> getOccupationOptions(
      BuildContext context) {
    return [
      KycSelectOption<String>(
          value: '1',
          label: MSXGlobalTransferStrings.tr(context, 'occupation_pmet')),
      KycSelectOption<String>(
          value: '2',
          label:
              MSXGlobalTransferStrings.tr(context, 'occupation_blue_collar')),
      KycSelectOption<String>(
          value: '3',
          label: MSXGlobalTransferStrings.tr(
              context, 'occupation_sales_marketing')),
      KycSelectOption<String>(
          value: '4',
          label:
              MSXGlobalTransferStrings.tr(context, 'occupation_it_security')),
      KycSelectOption<String>(
          value: '5',
          label: MSXGlobalTransferStrings.tr(context, 'occupation_student')),
      KycSelectOption<String>(
          value: '6',
          label: MSXGlobalTransferStrings.tr(context, 'occupation_engineer')),
      KycSelectOption<String>(
          value: '7',
          label: MSXGlobalTransferStrings.tr(
              context, 'occupation_customer_service')),
      KycSelectOption<String>(
          value: '8',
          label: MSXGlobalTransferStrings.tr(
              context, 'occupation_business_owner')),
      KycSelectOption<String>(
          value: '9',
          label: MSXGlobalTransferStrings.tr(context, 'occupation_retired')),
    ];
  }

  /// 获取证件类型选项列表
  static List<KycSelectOption<String>> getIdTypeOptions(BuildContext context) {
    return [
      KycSelectOption<String>(
          value: 'PASSPORT',
          label: MSXGlobalTransferStrings.tr(context, 'passport')),
      KycSelectOption<String>(
          value: 'ID_CARD',
          label: MSXGlobalTransferStrings.tr(context, 'id_card')),
      KycSelectOption<String>(
          value: 'WORK_PERMIT',
          label: MSXGlobalTransferStrings.tr(context, 'work_permit')),
      KycSelectOption<String>(
          value: 'OTHERS',
          label: MSXGlobalTransferStrings.tr(context, 'other')),
    ];
  }

  /// 获取银行账户类型选项列表
  static List<KycSelectOption<String>> getBankAccountTypeOptions(
      BuildContext context) {
    return [
      KycSelectOption<String>(
          value: 'private',
          label: MSXGlobalTransferStrings.tr(context, 'personal_account')),
      KycSelectOption<String>(
          value: 'saving',
          label: MSXGlobalTransferStrings.tr(context, 'savings_account')),
      KycSelectOption<String>(
          value: 'current',
          label: MSXGlobalTransferStrings.tr(context, 'current_account')),
      KycSelectOption<String>(
          value: 'checking',
          label: MSXGlobalTransferStrings.tr(context, 'checking_account')),
    ];
  }

  /// 获取性别选项列表
  static List<KycSelectOption<String>> getGenderOptions(BuildContext context) {
    return [
      KycSelectOption<String>(
          value: '1', label: MSXGlobalTransferStrings.tr(context, 'male')),
      KycSelectOption<String>(
          value: '2', label: MSXGlobalTransferStrings.tr(context, 'female')),
    ];
  }

  /// 根据 code 查找国家展示文案（优先匹配 KYC 列表，未命中时兜底全量 ISO 274 国家/地区多语言映射）
  static String findCountryDisplayName(BuildContext context, String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty) return '';
    final upper = trimmed.toUpperCase();

    final item = countryList.firstWhere(
      (c) =>
          c['standardCode']?.toUpperCase() == upper ||
          c['code']?.toUpperCase() == upper,
      orElse: () => <String, String>{},
    );
    if (item.isNotEmpty) {
      final name = _resolveCountryDisplayNameForLocale(
        context,
        iso2: item['code'] ?? '',
        fallbackZh: item['nameZh'],
        fallbackEn: item['nameEn'],
      );
      return '$name (${item['standardCode']})';
    }

    for (final entry in MSXXCardIsoRegionsData.regionsByIso2.values) {
      if (entry.standardCode.toUpperCase() == upper ||
          entry.code.toUpperCase() == upper) {
        final name = _resolveCountryDisplayNameForLocale(
          context,
          iso2: entry.code,
          fallbackZh: entry.nameZh,
          fallbackEn: entry.nameEn,
        );
        return '$name (${entry.standardCode})';
      }
    }
    return trimmed;
  }

  /// KYC 下拉选择底部弹窗搜索框组件 Key
  static const Key searchInputKey = Key('kyc_select_modal_search_input');

  /// 弹出通用 KYC 下拉选择弹窗（支持搜索、自定义搜索框占位文案与勾选反馈）
  static Future<T?> showKycSelectModal<T>({
    required BuildContext context,
    required String title,
    required List<KycSelectOption<T>> options,
    T? selectedValue,
    bool enableSearch = false,
    String? searchHint,
  }) {
    // 弹窗构建逻辑：半圆角白底/深色弹窗，顶部为标题与关闭按钮，中间可选搜索栏，下方为可滚动列表
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return _KycSelectModalContent<T>(
          title: title,
          options: options,
          selectedValue: selectedValue,
          enableSearch: enableSearch,
          searchHint: searchHint,
        );
      },
    );
  }
}

/// 下拉选择弹窗内部交互视图
class _KycSelectModalContent<T> extends StatefulWidget {
  final String title;
  final List<KycSelectOption<T>> options;
  final T? selectedValue;
  final bool enableSearch;
  final String? searchHint;

  const _KycSelectModalContent({
    Key? key,
    required this.title,
    required this.options,
    this.selectedValue,
    this.enableSearch = false,
    this.searchHint,
  }) : super(key: key);

  @override
  State<_KycSelectModalContent<T>> createState() =>
      _KycSelectModalContentState<T>();
}

class _KycSelectModalContentState<T> extends State<_KycSelectModalContent<T>> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _filter = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  /// 解析底部弹窗搜索框提示文案：优先使用调用方显式传入的 searchHint，标题为国籍时展示“搜索国籍”，其余国家/地区类弹窗默认展示“搜索国家/地区”
  String _resolveSearchHint(BuildContext context) {
    final customHint = widget.searchHint?.trim();
    if (customHint != null && customHint.isNotEmpty) {
      return customHint;
    }
    final normalizedTitle = widget.title.trim();
    final lowerTitle = normalizedTitle.toLowerCase();
    if (normalizedTitle.contains('国籍') ||
        normalizedTitle.contains('國籍') ||
        lowerTitle.contains('nationality')) {
      return MSXGlobalTransferStrings.tr(context, 'search_nationality');
    }
    for (final lang in MSXGlobalTransferStrings.appSupportedLanguageCodes) {
      final localized = MSXGlobalTransferStrings.trForLang(lang, 'nationality')
          .trim()
          .toLowerCase();
      if (localized.isNotEmpty && lowerTitle.contains(localized)) {
        return MSXGlobalTransferStrings.tr(context, 'search_nationality');
      }
    }
    return MSXGlobalTransferStrings.tr(context, 'search_country_region');
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.options.where((opt) {
      if (_filter.isEmpty) return true;
      final q = _filter.toLowerCase();
      final labelMatch = opt.label.toLowerCase().contains(q);
      final subMatch = opt.subLabel?.toLowerCase().contains(q) ?? false;
      return labelMatch || subMatch;
    }).toList();

    // 模态弹窗视图结构：固定高度限制、标题栏、搜索栏与选项列表
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.7,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // 顶部标题与关闭按钮
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: context.font16().copyWith(
                            fontWeight: MSXFontWeightXT.bold,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Icon(Icons.close,
                        size: 20, color: context.cvColors().textSecond),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // 搜索过滤栏（国家/区号场景提供快速过滤）
            if (widget.enableSearch)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? context.cvColors().bgSecond
                        : const Color(0xFFF2F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search,
                          size: 18, color: context.cvColors().textSecond),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          key: MSXKYCOptionsData.searchInputKey,
                          controller: _searchCtrl,
                          onChanged: (val) =>
                              setState(() => _filter = val.trim()),
                          style: context
                              .font14()
                              .copyWith(color: context.cvColors().textFirst),
                          decoration: InputDecoration(
                            hintText: _resolveSearchHint(context),
                            hintStyle: context.font14().copyWith(
                                color: context.cvColors().textDisable),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      if (_filter.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _filter = '');
                          },
                          child: Icon(Icons.cancel,
                              size: 16, color: context.cvColors().textSecond),
                        ),
                    ],
                  ),
                ),
              ),

            // 选项列表：选中状态文案保持默认黑白色 (textFirst)，右侧选中图标使用 circle_filled_success.svg
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (ctx, idx) {
                  final opt = filtered[idx];
                  final isSelected = widget.selectedValue != null &&
                      widget.selectedValue == opt.value;

                  return ListTile(
                    title: Text(
                      opt.label,
                      style: context.font15().copyWith(
                            fontWeight: isSelected
                                ? MSXFontWeightXT.bold
                                : MSXFontWeightXT.regular,
                            color: context.cvColors().textFirst,
                          ),
                    ),
                    trailing: isSelected
                        ? SvgPicture.asset(
                            ImagesXcardAsset.assetSvgCircleFilledSuccess,
                            width: 20,
                            height: 20,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(opt.value),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
