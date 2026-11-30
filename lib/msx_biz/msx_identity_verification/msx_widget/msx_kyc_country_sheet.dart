import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

/// 个人中心实名认证 - 国家/地区底部选择弹窗
///
/// 弹窗内支持搜索并选择 KYC 国家，选中后返回 [MSXCountry]；点击遮罩关闭返回 null。
/// 国家列表数据由调用方负责拉取与缓存传入。
Future<MSXCountry?> showKycCountryPickerSheet(
  BuildContext context, {
  required List<MSXCountry> countries,
  MSXCountry? recommended,
  MSXCountry? selected,
}) {
  return showModalBottomSheet<MSXCountry>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (_) {
      return MSXKycCountrySheet(
        countries: countries,
        recommended: recommended,
        selected: selected,
      );
    },
  );
}

/// 弹窗列表条目：分组标题、国家行或无匹配空态
class _KycCountryEntry {
  const _KycCountryEntry.header(this.title)
      : country = null,
        isIpLocation = false,
        isNoResult = false;

  const _KycCountryEntry.country(this.country, {this.isIpLocation = false})
      : title = null,
        isNoResult = false;

  const _KycCountryEntry.noResult()
      : title = null,
        country = null,
        isIpLocation = false,
        isNoResult = true;

  final String? title;
  final MSXCountry? country;
  final bool isIpLocation;
  final bool isNoResult;
}

/// KYC 国家/地区选择底部弹窗内容视图
class MSXKycCountrySheet extends StatefulWidget {
  const MSXKycCountrySheet({
    super.key,
    required this.countries,
    this.recommended,
    this.selected,
  });

  /// 全量可选国家列表
  final List<MSXCountry> countries;

  /// 推荐国家（优先 IP 所在地国家）
  final MSXCountry? recommended;

  /// 当前已选国家，用于行高亮展示
  final MSXCountry? selected;

  @override
  State<MSXKycCountrySheet> createState() => _MSXKycCountrySheetState();
}

class _MSXKycCountrySheetState extends State<MSXKycCountrySheet> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String _keyword = '';

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  /// 按国家名称、当地语言描述、简称及区号不区分大小写过滤
  List<MSXCountry> _filteredCountries() {
    final keyword = _keyword.trim().toLowerCase();
    if (keyword.isEmpty) {
      return widget.countries;
    }
    return widget.countries
        .where((country) =>
            _contains(country.name, keyword) ||
            _contains(country.des, keyword) ||
            _contains(country.shortName, keyword) ||
            _contains(country.code, keyword))
        .toList();
  }

  bool _contains(String? source, String keyword) {
    return source != null && source.toLowerCase().contains(keyword);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    // 弹窗容器区域：拖拽条 + 圆角搜索框 + 分组滚动国家列表，适配软键盘高度
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: colors.bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              // 顶部拖拽条
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              _buildSearchBar(context),
              const SizedBox(height: 4),
              Flexible(child: _buildCountryList(context)),
            ],
          ),
        ),
      ),
    );
  }

  /// 搜索输入栏：左侧搜索图标 + 关键字输入
  Widget _buildSearchBar(BuildContext context) {
    final colors = context.cvColors();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        key: const ValueKey('kyc-country-search-bar'),
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: colors.bgInput,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              context.assetNoDark(MsximageAsset.assetSvgMsxIconsIconSearch),
              width: 16,
              height: 16,
              colorFilter: ColorFilter.mode(colors.textThird, BlendMode.srcIn),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchController,
                style: colors.textFirst.s14W400,
                cursorColor: colors.main,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: context.l10n().jc_search,
                  hintStyle: colors.textThird.s14W400,
                ),
                onChanged: (value) {
                  setState(() {
                    _keyword = value;
                  });
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 国家列表：无关键字时按「推荐 + 全部」展示，有关键字时展示匹配结果
  Widget _buildCountryList(BuildContext context) {
    final l10n = context.l10n();
    final entries = <_KycCountryEntry>[];

    if (_keyword.trim().isEmpty) {
      final recommended = widget.recommended;
      if (recommended != null) {
        entries.add(
            _KycCountryEntry.header(l10n.partner_apply_country_recommended));
        entries.add(_KycCountryEntry.country(recommended, isIpLocation: true));
      }
      entries.add(_KycCountryEntry.header(l10n.partner_apply_country_all));
      for (final country in widget.countries) {
        // 推荐国家已在上方推荐分组展示，全部分组中去重跳过
        if (recommended != null && country.id == recommended.id) {
          continue;
        }
        entries.add(_KycCountryEntry.country(country));
      }
    } else {
      final filtered = _filteredCountries();
      for (final country in filtered) {
        entries.add(_KycCountryEntry.country(country));
      }
      if (filtered.isEmpty) {
        entries.add(const _KycCountryEntry.noResult());
      }
    }

    return Scrollbar(
      controller: _scrollController,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.only(bottom: 16),
        itemCount: entries.length,
        itemBuilder: (context, index) {
          final entry = entries[index];
          final country = entry.country;
          if (country != null) {
            return _buildCountryRow(context, country, entry.isIpLocation);
          }
          if (entry.isNoResult) {
            return _buildNoResult(context);
          }
          return _buildSectionHeader(context, entry.title ?? '');
        },
      ),
    );
  }

  /// 分组标题行
  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      child: Text(
        title,
        style: context.cvColors().textFirst.s14W500,
      ),
    );
  }

  /// 单个国家选项行：圆形国旗 + 国家名称 + 可选「IP 所在地」标签，支持选中高亮
  Widget _buildCountryRow(
    BuildContext context,
    MSXCountry country,
    bool isIpLocation,
  ) {
    final colors = context.cvColors();
    final selectedId = widget.selected?.id;
    final isSelected = selectedId != null && country.id == selectedId;
    return InkWell(
      onTap: () => Navigator.of(context).pop(country),
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        color: isSelected ? colors.bgSecond : Colors.transparent,
        child: Row(
          children: [
            MSXCountryFlagWidget.fromCountry(
              country,
              width: 28,
              height: 28,
              isCircle: true,
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                country.name ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: colors.textFirst.s16W400,
              ),
            ),
            if (isIpLocation) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: colors.bgSecond,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  context.l10n().partner_apply_country_ip_location,
                  style: colors.textSecond.s11W400,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// 搜索无匹配结果占位提示
  Widget _buildNoResult(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 60),
      child: Center(
        child: Text(
          context.l10n().partner_apply_country_no_result,
          style: context.cvColors().textSecond.s14W400,
        ),
      ),
    );
  }
}
