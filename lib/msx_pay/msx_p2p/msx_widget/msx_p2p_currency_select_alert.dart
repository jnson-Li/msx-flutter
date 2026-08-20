import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';

import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/generated/jc_assets.dart';

/// p2p法币选择
Future p2pCurrencySelect(BuildContext context,
    {String? selectedFait, //选择的法币
    List<MSXCurrencyListModel>? allCurrencyList, //法币总列表
    List<MSXCurrencyListModel>? userCurrencyList, //用户可用法币列表
    String? title,
    bool? isShowUserFait=true,
    required ValueChanged<MSXCurrencyListModel?> tapBack}) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXP2pCurrencySelectDialog(
          selectedFait: selectedFait,
          allCurrencyList: allCurrencyList,
          userCurrencyList: userCurrencyList,
          title: title,
          isShowUserFait: isShowUserFait,
          tapBack: tapBack,
        );
      });
}

class MSXP2pCurrencySelectDialog extends StatefulWidget {
  const MSXP2pCurrencySelectDialog(
      {super.key,
      this.selectedFait,
      this.allCurrencyList,
      this.userCurrencyList,
      this.title,
      this.isShowUserFait,
      required this.tapBack});

  final String? selectedFait;
  final List<MSXCurrencyListModel>? allCurrencyList;
  final List<MSXCurrencyListModel>? userCurrencyList;

  final ValueChanged<MSXCurrencyListModel?> tapBack;
  final String? title;
  final bool? isShowUserFait;

  @override
  State<MSXP2pCurrencySelectDialog> createState() =>
      MSX_P2pCurrencySelectDialogState();
}

class MSX_P2pCurrencySelectDialogState extends State<MSXP2pCurrencySelectDialog> {
  late final TextEditingController _controller;

  bool inputEmpty = true;

  int? _selectUserIndex;

  int? _selectIndex;

  final List<MSXCurrencyListModel> _searchList = [];

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController();
    _selectUserIndex = widget.userCurrencyList
        ?.indexWhere((element) => element.enName == widget.selectedFait);
    _selectIndex = widget.allCurrencyList
        ?.indexWhere((element) => element.enName == widget.selectedFait);
    _controller.addListener(() {
      setState(() {
        inputEmpty = _controller.text.isEmpty;
      });

      var list = widget.allCurrencyList
          ?.filter((element) =>
              element.enName?.contains(_controller.text) == true ||
              element.enName
                      ?.toLowerCase()
                      .contains(_controller.text.toLowerCase()) ==
                  true)
          .toList();
      _searchList.clear();
      setState(() {
        list?.let((self) => _searchList.addAll(self));
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    return Container(
      height: screenHeight * 4 / 5,
      width: double.infinity,
      child: Column(
        children: [
          MSXCommonDialogHeaderWidget(title: widget.title??'',),
          _getInputWidget(),
          Expanded(
            child: inputEmpty
                ? SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: MSXUIConstants.commonPageMargin,
                          vertical: MSXUIConstants.px_20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Visibility(
                              visible: widget.isShowUserFait??true,
                              child:  Text(context.l10n().you_can_trade_fait,
                                  style: context.font14().copyWith(
                                      color: context
                                          .cvColors()
                                          .textSecond))),
                          Visibility(
                              visible: widget.isShowUserFait??true,
                              child:  SizedBox(
                                height: MSXUIConstants.px_10,
                              )),
                          ListView.builder(
                            itemBuilder: _itemBuilderUser,
                            itemCount: widget.userCurrencyList?.length ?? 0,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                          ),
                          SizedBox(
                            height: MSXUIConstants.px_20,
                          ),
                          Text(context.l10n().all_fait,
                              style: context.font14().copyWith(
                                  color: context
                                      .cvColors()
                                      .textSecond)),
                          SizedBox(
                            height: MSXUIConstants.px_10,
                          ),
                          ListView.builder(
                            itemBuilder: _itemBuilder,
                            itemCount: widget.allCurrencyList?.length ?? 0,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                          ),
                        ],
                      ),
                    ),
                  )
                : _searchResultWidget(),
          ),
        ],
      ),
    );
  }

  Widget _searchResultWidget() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ListView.builder(
        itemBuilder: _itemBuilderSearch,
        itemCount: _searchList.length,
        shrinkWrap: true,
      ),
    );
  }

  Widget _getInputWidget() {
    return Container(
      width: double.infinity,
      height: 36,
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(18)),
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
            constraints: const BoxConstraints(minHeight: 36),
            alignment: Alignment.center,
            child: TextField(
                controller: _controller,
                style: context.font16().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    hintText: context.l10n().jc_search,
                    hintStyle: context.font16().copyWith(
                          color: context.cvColors().textDisable,
                          fontWeight: FontWeight.w500,
                        ),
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
                child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
                    width: 20,
                    height: 20,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textFirst,
                        BlendMode.srcIn)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _itemBuilderUser(BuildContext context, int index) {
    return _itemContent(context, index, isUserCurrency: true);
  }

  Widget _itemBuilder(BuildContext context, int index) {
    return _itemContent(context, index);
  }

  Widget _itemBuilderSearch(BuildContext context, int index) {
    MSXCurrencyListModel? model = _searchList[index];
    return InkWell(
      onTap: () {
        widget.tapBack.call(model);
        context.popHybrid();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  model.symbol ?? '',
                  style: context.font21().copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textFirst),
                ),
                const SizedBox(
                  width: 8,
                ),
                Text(
                  model.enName ?? '',
                  style: context.font16().copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textFirst),
                )
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _itemContent(BuildContext context, int index,
      {bool isUserCurrency = false}) {
    bool select =
        isUserCurrency ? _selectUserIndex == index : _selectIndex == index;
    MSXCurrencyListModel? model;
    if (isUserCurrency) {
      model = widget.userCurrencyList?[index];
    } else {
      model = widget.allCurrencyList?[index];
    }
    return InkWell(
      onTap: () {
        setState(() {
          if (isUserCurrency) {
            _selectUserIndex = index;
          } else {
            _selectIndex = index;
          }
        });
        widget.tapBack.call(model);
        context.popHybrid();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  model?.symbol ?? '',
                  style: context.font16().copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textFirst),
                ),
                const SizedBox(
                  width: 8,
                ),
                Text(
                  model?.enName ?? '',
                  style: context.font16().copyWith(
                      fontWeight: FontWeight.w500,
                      color: context.cvColors().textFirst),
                )
              ],
            ),
            Visibility(
              visible: select,
              child: SvgPicture.asset(
                context.asset(MsximageAsset.assetSvgMsxWalletsCurrencySelected,
                    noDark: true),
                colorFilter: ColorFilter.mode(
                    context.cvColors().textFirst, BlendMode.srcIn),
              ),
            )
          ],
        ),
      ),
    );
  }
}
