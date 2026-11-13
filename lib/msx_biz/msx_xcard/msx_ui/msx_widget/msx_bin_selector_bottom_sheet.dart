import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

class MSXBinSelectorBottomSheet extends StatefulWidget {
  final List<dynamic> bins;
  final String initialSelectedBinId;
  final Function(String) onSelected;

  const MSXBinSelectorBottomSheet({
    Key? key,
    required this.bins,
    required this.initialSelectedBinId,
    required this.onSelected,
  }) : super(key: key);

  @override
  State<MSXBinSelectorBottomSheet> createState() =>
      _MSXBinSelectorBottomSheetState();
}

class _MSXBinSelectorBottomSheetState extends State<MSXBinSelectorBottomSheet> {
  late String _selectedBinId;
  String _searchQuery = '';
  bool _isTermsChecked = false;

  @override
  void initState() {
    super.initState();
    _selectedBinId = widget.initialSelectedBinId;
  }

  @override
  Widget build(BuildContext context) {
    // 弹窗高度通常占屏幕较大比例，这里可以用占屏比来限制
    final screenHeight = MediaQuery.of(context).size.height;

    final filteredBins = widget.bins.where((bin) {
      if (_searchQuery.isEmpty) return true;
      final query = _searchQuery.toLowerCase();
      final binStr = (bin['bankCardBin']?.toString() ?? '').toLowerCase();
      final country = (bin['country']?.toString() ?? '').toLowerCase();
      return binStr.contains(query) || country.contains(query);
    }).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: screenHeight * 0.9,
      ),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          _buildHeader(context),

          // Search Bar
          _buildSearchBar(context),

          // List
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              itemCount: filteredBins.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _buildBinCard(context, filteredBins[index]);
              },
            ),
          ),

          // Bottom Terms & Button
          _buildBottomAction(context),
        ],
      ),
    );
  }

  /// 按当前语言拼接条款勾选说明文案：中日泰无空格直连，其余空格分词语言以单空格拼接非空片段
  String _buildAcceptTermsText(BuildContext context) {
    final l10n = context.l10n();
    final lang = MSXGlobalTransferStrings.getCurrentLanguageCode(context);
    final noSpace =
        lang == 'zh' || lang == 'zh_TW' || lang == 'ja' || lang == 'th';
    final parts = [
      l10n.xcard_accept_terms.trim(),
      l10n.xcard_terms_conditions.trim(),
      l10n.xcard_terms_conditions_full.trim(),
    ].where((s) => s.isNotEmpty).toList();
    return parts.join(noSpace ? '' : ' ');
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n().xcard_select_bin_title,
            style: context.font18().copyWith(
                fontWeight: FontWeight.w600,
                color: context.cvColors().textFirst),
          ),
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            child: Icon(Icons.close,
                color: context.cvColors().textFirst, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF2B2E33)
              : const Color(0xFFF2F4F6),
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Icon(Icons.search, size: 18, color: context.cvColors().textThird),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val;
                  });
                },
                style: context
                    .font14()
                    .copyWith(color: context.cvColors().textFirst),
                decoration: InputDecoration(
                  hintText: context.l10n().xcard_search_bin_merchant,
                  hintStyle: context
                      .font14()
                      .copyWith(color: context.cvColors().textThird),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.only(bottom: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBinCard(BuildContext context, dynamic bin) {
    final binId = bin['cardTypeId']?.toString() ?? '';
    final isSelected = _selectedBinId == binId;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedBinId = binId;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          border: Border.all(
            color: isSelected
                ? context.cvColors().textFirst
                : context.cvColors().borderDefault,
            width: isSelected ? 1.5 : 1.0,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'BIN ${bin['bankCardBin'] ?? ''} (${bin['country'] ?? ''})',
                  style: context.font16().copyWith(
                      fontWeight: FontWeight.w600,
                      color: context.cvColors().textFirst),
                ),
                Text(
                  '10 USD', // Placeholder as per mockup
                  style: context.font14().copyWith(
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF86C11C)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              context.l10n().xcard_supported_merchants,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textThird),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                // Just use generic icons or Visa icon for placeholder
                if (bin['organization']?.toString().contains('Visa') ?? false)
                  Image.asset(
                    Theme.of(context).brightness == Brightness.dark
                        ? ImagesXcardAsset.assetPngVisaDark
                        : ImagesXcardAsset.assetPngVisa,
                    height: 20,
                  ),
                if ((bin['organization']?.toString().contains('Visa') ??
                        false) &&
                    (bin['organization']?.toString().contains('MasterCard') ??
                        false))
                  const SizedBox(width: 8),
                if (bin['organization']?.toString().contains('MasterCard') ??
                    false)
                  Image.asset(
                    Theme.of(context).brightness == Brightness.dark
                        ? ImagesXcardAsset.assetPngMastercardDark
                        : ImagesXcardAsset.assetPngMastercard,
                    height: 20,
                  ),
                const Spacer(),
                Text(context.l10n().xcard_view_all,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textFirst)),
                const SizedBox(width: 2),
                Icon(Icons.chevron_right,
                    size: 14, color: context.cvColors().textFirst),
                const SizedBox(width: 8),
                Icon(Icons.info, size: 16, color: context.cvColors().textThird),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomAction(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16)
          .copyWith(bottom: MediaQuery.of(context).padding.bottom + 16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -4),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Checkbox(
                  value: _isTermsChecked,
                  onChanged: (val) {
                    setState(() {
                      _isTermsChecked = val ?? false;
                    });
                  },
                  activeColor: context.cvColors().textFirst,
                  checkColor: context.cvColors().bgFirst,
                  side: BorderSide(color: context.cvColors().textThird),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _buildAcceptTermsText(context),
                  style: context
                      .font14()
                      .copyWith(color: context.cvColors().textFirst),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: (_isTermsChecked && _selectedBinId.isNotEmpty)
                  ? () {
                      widget.onSelected(_selectedBinId);
                    }
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.cvColors().textFirst,
                foregroundColor: context.cvColors().bgFirst,
                disabledBackgroundColor:
                    context.cvColors().textThird.withValues(alpha: 0.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
              ),
              child: Text(
                  MSXGlobalTransferStrings.tr(context, 'xcard_select_this_bin'),
                  style:
                      context.font16().copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
