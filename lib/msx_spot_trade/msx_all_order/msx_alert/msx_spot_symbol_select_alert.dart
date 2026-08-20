import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/generated/jc_assets.dart';

/// 排序选择
Future spotSymbolSelect(BuildContext context,
    {List<MSXSpotMarketConfig?>? symbolList,
      MSXSpotMarketConfig? hasSelectSymbol,
    required ValueChanged<MSXSpotMarketConfig?> callBack}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return WillPopScope(
            child: AnimatedPadding(
              padding: MediaQuery.of(context).viewInsets,
              duration: const Duration(milliseconds: 50),
              child: MSXSpotSymbolSelectDialog(
                  callBack: callBack,
                  symbolList: symbolList,
                  hasSelectSymbol: hasSelectSymbol),
            ),
            onWillPop: () async => true);
      });
}

class MSXSpotSymbolSelectDialog extends StatefulWidget {
  const MSXSpotSymbolSelectDialog(
      {super.key,
      required this.callBack,
      this.symbolList,
      this.hasSelectSymbol});

  final ValueChanged<MSXSpotMarketConfig?> callBack;

  final List<MSXSpotMarketConfig?>? symbolList;

  final MSXSpotMarketConfig? hasSelectSymbol;

  @override
  State<MSXSpotSymbolSelectDialog> createState() => MSXSpotSymbolSelectDialogState();
}

class MSXSpotSymbolSelectDialogState extends State<MSXSpotSymbolSelectDialog> {
  String? _selectSymbol;

  late final TextEditingController _controller;

  bool inputEmpty = true;

  final List<MSXSpotMarketConfig?> _pageList = [];

  @override
  void initState() {
    super.initState();
    widget.symbolList?.let((self) {
      _pageList.addAll(self);
    });
    _controller = TextEditingController();
    _pageList.forEachIndexed((index, element) {
      if (element?.symbol == widget.hasSelectSymbol?.symbol) {
        _selectSymbol = element?.symbol;
        return;
      }
    });
    _controller.addListener(() {
      setState(() {
        inputEmpty = _controller.text.isEmpty;
      });
      var list = widget.symbolList
          ?.filter((element) =>
              element?.displayName?.contains(_controller.text) == true ||
              element?.symbol?.contains(_controller.text) == true ||
              element?.displayName
                      ?.toLowerCase()
                      .contains(_controller.text.toLowerCase()) ==
                  true ||
              element?.symbol
                      ?.toLowerCase()
                      .contains(_controller.text.toLowerCase()) ==
                  true)
          .toList();
      _pageList.clear();
      setState(() {
        list?.let((self) => _pageList.addAll(self));
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    return SafeArea(
      child: Container(
        height: screenHeight * 0.6,
        width: double.infinity,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6),
              alignment: Alignment.center,
              width: 33,
              height: 4,
              color: context.cvColors().bgSecond,
              // child: InkWell(
              //   onTap: () {
              //     Navigator.of(context).pop();
              //   },
              //   child: Image.asset(
              //       width: 20,
              //       height: 20,
              //       context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              // ),
            ),
            _getInputWidget(),
            Expanded(
              child: _pageList.isEmpty
                  ? const MSXEmptyDataWidget()
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: _pageList.length,
                      itemBuilder: _itemBuilder),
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
          SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxQuotaSearchIcon)),
          const SizedBox(
            width: 8,
          ),
          Expanded(
              child: Container(
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            child: TextField(
                controller: _controller,
                style: context.h7().copyWith(height: 1),
                decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: context.l10n().spot_search_symbol,
                    hintStyle: context.h7().copyWith(
                        color: context.cvColors().textIconCommonQuaternary,
                        height: 1),
                    counterText: "")),
          )),
          Offstage(
            offstage: inputEmpty,
            child: InkWell(
              onTap: () {
                _controller.text = "";
              },
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Image.asset(
                    width: 15,
                    height: 15,
                    context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemBuilder(BuildContext context, int index) {
    MSXSpotMarketConfig? item = _pageList[index];
    return InkWell(
        onTap: () {
          setState(() {
            setState(() {
              _selectSymbol = item?.symbol;
            });
            widget.callBack.call(item);
            context.popHybrid();
          });
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  item?.displayName ?? context.l10n().spot_all_symbol,
                  style: context.font16().copyWith(
                        fontWeight: MSXFontWeightXT.w500,
                        color: context.cvColors().textFirst,
                        height: 1,
                      ),
                ),
              ),
              Visibility(
                visible: _selectSymbol == item?.symbol,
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
