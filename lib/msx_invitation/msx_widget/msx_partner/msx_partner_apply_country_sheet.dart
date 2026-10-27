import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';

/// 成为合伙人申请-选择国家底部弹窗
///
/// 弹窗内搜索并选择 KYC 国家，选中后通过路由返回 [MSXCountry]；点击遮罩关闭返回 null。
/// 国家数据由调用方请求成功后传入，弹窗自身不负责拉取。
Future<MSXCountry?> showPartnerApplyCountrySheet(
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
      return _PartnerApplyCountrySheet(
        countries: countries,
        recommended: recommended,
        selected: selected,
      );
    },
  );
}

/// 弹窗列表条目：分组标题、国家行或空态提示
class _SheetEntry {
  const _SheetEntry.header(this.title)
      : country = null,
        isIpLocation = false,
        isNoResult = false;

  const _SheetEntry.country(this.country, {this.isIpLocation = false})
      : title = null,
        isNoResult = false;

  const _SheetEntry.noResult()
      : title = null,
        country = null,
        isIpLocation = false,
        isNoResult = true;

  final String? title;
  final MSXCountry? country;
  final bool isIpLocation;
  final bool isNoResult;
}

class _PartnerApplyCountrySheet extends StatefulWidget {
  const _PartnerApplyCountrySheet({
    required this.countries,
    this.recommended,
    this.selected,
  });

  /// 全量国家列表，由调用方请求成功后传入
  final List<MSXCountry> countries;

  /// 推荐国家：优先 IP 所在国家，其次服务端默认国家
  final MSXCountry? recommended;

  /// 当前已选国家，用于列表行选中态高亮
  final MSXCountry? selected;

  @override
  State<_PartnerApplyCountrySheet> createState() =>
      _PartnerApplyCountrySheetState();
}

class _PartnerApplyCountrySheetState extends State<_PartnerApplyCountrySheet> {
  final TextEditingController _searchController = TextEditingController();

  String _keyword = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 搜索过滤：按国家名、当地语言名、缩写匹配
  List<MSXCountry> _filteredCountries() {
    final keyword = _keyword.trim().toLowerCase();
    final countries = widget.countries;
    if (keyword.isEmpty) {
      return countries;
    }
    return countries
        .where((country) =>
            _contains(country.name, keyword) ||
            _contains(country.des, keyword) ||
            _contains(country.shortName, keyword))
        .toList();
  }

  bool _contains(String? source, String keyword) {
    return source != null && source.toLowerCase().contains(keyword);
  }

  @override
  Widget build(BuildContext context) {
    // 弹窗区域：拖拽条 + 搜索框 + 分组国家列表
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          // 顶部拖拽指示条
          Container(
            width: 33,
            height: 4,
            decoration: BoxDecoration(
              color: context.cvColors().borderDefault,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          _buildSearchBar(),
          const SizedBox(height: 4),
          Flexible(child: _buildList()),
        ],
      ),
    );
  }

  /// 搜索框：左侧搜索图标 + 关键字输入
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsIconSearch),
              width: 16,
              height: 16,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _searchController,
                style: context.cvColors().textFirst.s14W400,
                cursorColor: context.cvColors().main,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: context.l10n().jc_search,
                  hintStyle: context.cvColors().textSecond.s14W400,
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

  /// 国家列表：无关键字时展示「推荐 + 全部」两组，搜索时展示过滤结果
  Widget _buildList() {
    final countries = widget.countries;
    final entries = <_SheetEntry>[];
    if (_keyword.trim().isEmpty) {
      final recommended = widget.recommended;
      if (recommended != null) {
        entries.add(_SheetEntry.header(
            context.l10n().partner_apply_country_recommended));
        entries.add(_SheetEntry.country(recommended, isIpLocation: true));
      }
      entries.add(_SheetEntry.header(context.l10n().partner_apply_country_all));
      for (final country in countries) {
        // 推荐国家已在上方单独展示，全部分组中跳过
        if (recommended != null && country.id == recommended.id) {
          continue;
        }
        entries.add(_SheetEntry.country(country));
      }
    } else {
      final filtered = _filteredCountries();
      for (final country in filtered) {
        entries.add(_SheetEntry.country(country));
      }
      if (filtered.isEmpty) {
        entries.add(const _SheetEntry.noResult());
      }
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final country = entry.country;
        if (country != null) {
          return _buildCountryRow(country, entry.isIpLocation);
        }
        if (entry.isNoResult) {
          return _buildNoResult();
        }
        return _buildSectionHeader(entry.title ?? '');
      },
    );
  }

  /// 分组标题
  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title,
        style: context.cvColors().textFirst.s14W500,
      ),
    );
  }

  /// 国家行：国旗 + 国家名（推荐行带 IP 所在地标签），点击回传所选国家
  Widget _buildCountryRow(MSXCountry country, bool isIpLocation) {
    final selectedId = widget.selected?.id;
    final isSelected = selectedId != null && country.id == selectedId;
    return InkWell(
      onTap: () {
        Navigator.of(context).pop(country);
      },
      child: Container(
        height: 56,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          // 当前已选国家行使用浅色背景高亮
          color: isSelected ? context.cvColors().bgSecond : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            MSXCountryFlagWidget.fromCountry(country, width: 24, height: 24),
            const SizedBox(width: 12),
            Text(
              country.name ?? '',
              style: context.cvColors().textFirst.s14W400,
            ),
            const SizedBox(width: 8),
            if (isIpLocation)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: context.cvColors().bgSecond,
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  context.l10n().partner_apply_country_ip_location,
                  style: context.cvColors().textSecond.s11W400,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 搜索无结果提示
  Widget _buildNoResult() {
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
