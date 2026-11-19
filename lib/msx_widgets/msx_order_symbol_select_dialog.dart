import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';

Future<void> showMSXOrderSymbolSelectSheet(BuildContext context,
    {required Widget child}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
    ),
    builder: (context) => AnimatedPadding(
      padding: MediaQuery.of(context).viewInsets,
      duration: const Duration(milliseconds: 50),
      child: child,
    ),
  );
}

/// 订单筛选共用搜索和选中样式。调用方提供本市场数据，null 行代表全部。
class MSXOrderSymbolSelectDialog<T extends Object> extends StatefulWidget {
  const MSXOrderSymbolSelectDialog({
    super.key,
    required this.symbols,
    required this.selectedSymbol,
    required this.allLabel,
    required this.symbolOf,
    required this.labelOf,
    required this.onSelected,
    this.searchHint,
  });

  final List<T?> symbols;
  final String? selectedSymbol;
  final String allLabel;
  final String? Function(T) symbolOf;
  final String? Function(T) labelOf;
  final ValueChanged<T?> onSelected;
  final String? searchHint;

  @override
  State<MSXOrderSymbolSelectDialog<T>> createState() =>
      _MSXOrderSymbolSelectDialogState<T>();
}

class _MSXOrderSymbolSelectDialogState<T extends Object>
    extends State<MSXOrderSymbolSelectDialog<T>> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _controller.text.trim().toLowerCase();
    final visibleSymbols = query.isEmpty
        ? widget.symbols
        : widget.symbols.where((item) {
            if (item == null) return false;
            return widget.labelOf(item)?.toLowerCase().contains(query) ==
                    true ||
                widget.symbolOf(item)?.toLowerCase().contains(query) == true;
          }).toList();
    final screenHeight = MediaQuery.of(context).size.height;
    return SafeArea(
      child: Container(
        height: screenHeight * 0.6,
        width: double.infinity,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6),
              alignment: Alignment.center,
              width: 33,
              height: 4,
              color: context.cvColors().bgSecond,
            ),
            _getInputWidget(),
            Expanded(
              child: visibleSymbols.isEmpty
                  ? const MSXEmptyDataWidget()
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: visibleSymbols.length,
                      itemBuilder: (context, index) =>
                          _itemBuilder(context, visibleSymbols[index])),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getInputWidget() {
    return Container(
      width: double.infinity,
      height: 36,
      margin: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 14),
      decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(100)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 10,
          ),
          SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxQuotaSearchIcon)),
          const SizedBox(
            width: 8,
          ),
          Expanded(
              child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            child: TextField(
                controller: _controller,
                onChanged: (_) => setState(() {}),
                style: context.h7().copyWith(height: 1),
                decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText:
                        widget.searchHint ?? context.l10n().spot_search_symbol,
                    hintStyle: context.h7().copyWith(
                        color: context.cvColors().textIconCommonQuaternary,
                        height: 1),
                    counterText: "")),
          )),
          Offstage(
            offstage: _controller.text.isEmpty,
            child: InkWell(
              onTap: () {
                setState(_controller.clear);
              },
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Image.asset(
                    width: 15,
                    height: 15,
                    context
                        .asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, T? item) {
    final symbol = item == null ? null : widget.symbolOf(item);
    return InkWell(
        onTap: () {
          widget.onSelected(item);
          Navigator.of(context).pop();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  (item == null ? null : widget.labelOf(item)) ??
                      widget.allLabel,
                  style: context.font16().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: context.cvColors().textFirst,
                        height: 1,
                      ),
                ),
              ),
              Visibility(
                visible: widget.selectedSymbol == symbol,
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxIconsIconChecked,
                  colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst,
                    BlendMode.srcATop,
                  ),
                ),
              ),
            ],
          ),
        ));
  }
}
