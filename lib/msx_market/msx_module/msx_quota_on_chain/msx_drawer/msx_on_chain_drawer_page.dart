import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_on_chain/msx_search_on_chain_list.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_constants/msx_on_chain_constant.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_main_on_chain_quota_page.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_model/msx_on_chain_quota_model.dart';
import 'package:msx/msx_market/msx_module/msx_quota_on_chain/msx_on_chain_tracker.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_security_center/msx_softnote_textfield_widget.dart';
import 'package:keyboard_actions/keyboard_actions.dart';
import 'package:msx/msx_events_track/msx_events_constant.dart';
import 'package:msx/msx_events_track/msx_events_track_util.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXOnChainDrawerPage extends StatefulWidget {
  MSXOnChainDrawerPage({
    super.key,
    this.clickSymbolCallback,
    this.fromPageName,
    this.sceneType = MSXSceneType.normal,
    this.controllerTag = 'drawer',
  });

  final MSXSceneType sceneType;

  final ValueChanged<MSXOnChainQuotaModel>? clickSymbolCallback;

  final String? fromPageName;

  final String controllerTag;

  @override
  State<MSXOnChainDrawerPage> createState() => MSXOnChainDrawerPageState();
}

class MSXOnChainDrawerPageState extends State<MSXOnChainDrawerPage>
    with TickerProviderStateMixin {
  late final TextEditingController _inputController;
  late FocusNode _focusNode;
  late MSXSearchOnChainController searchController;
  bool inputEmpty = true;

  //是否正在输入中
  bool _isInput = false;

  @override
  void initState() {
    searchController = Get.put(MSXSearchOnChainController(), tag: widget.controllerTag);

    _focusNode = FocusNode();
    _focusNode.addListener(() {
      setState(() {
        _isInput = _focusNode.hasFocus || _inputController.text.isNotEmpty;
      });
    });

    _inputController = TextEditingController();
    _inputController.addListener(() {
      setState(() {
        _isInput = _focusNode.hasFocus || _inputController.text.isNotEmpty;
        inputEmpty = _inputController.text.isEmpty;
      });
      _searchTextChange(_inputController.text);
    });
    super.initState();
  }

  @override
  void dispose() {
    Get.delete<MSXSearchOnChainController>(tag: widget.controllerTag);
    super.dispose();
  }

  Widget _getBody(BuildContext context) {
    return MSXMainOnChainQuotaPage(
      tag: "chain_quota_drawer",
      isPopup: true,
      clickSymbolCallback: widget.clickSymbolCallback,
    );
  }

  Widget _getInputWidget(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 36,
      padding: EdgeInsets.only(left: 16, right: _isInput ? 0 : 16),
      margin: const EdgeInsets.only(top: 16, bottom: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(18),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              height: 36,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Container(
                      alignment: Alignment.centerLeft,
                      child: KeyboardActions(
                        config: buildConfig(context: context, focusNode: _focusNode),
                        child: Center(
                          child: TextField(
                            controller: _inputController,
                            focusNode: _focusNode,
                            style: context.cvColors().textFirst.s14W500,
                            decoration: InputDecoration(
                              isCollapsed: true,
                              border: InputBorder.none,
                              hintText: context.l10n().jc_search,
                              //输入币种交易对
                              hintStyle: context.cvColors().textThird.s14W500,
                              counterText: "",
                              prefixIconConstraints: const BoxConstraints(maxHeight: 20),
                              prefixIcon: Container(
                                margin: const EdgeInsets.only(right: 6),
                                child: SvgPicture.asset(
                                  context.assetNoDark(MsximageAsset.assetSvgMsxIconsIconSearch),
                                  width: 20,
                                  height: 20,
                                  colorFilter: ColorFilter.mode(
                                    context.cvColors().textThird,
                                    BlendMode.srcATop,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Offstage(
                    offstage: inputEmpty,
                    child: InkWell(
                      onTap: () {
                        _inputController.text = "";
                      },
                      child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
                        width: 20,
                        height: 20,
                        colorFilter: ColorFilter.mode(
                          context.cvColors().textThird,
                          BlendMode.srcATop,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Visibility(
            visible: _isInput,
            child: InkWell(
              onTap: () {
                _inputController.text = "";
                setState(() {
                  _isInput = false;
                });
                FocusManager.instance.primaryFocus?.unfocus();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  context.l10n().cancel,
                  style: context.cvColors().textFirst.s14W400,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      body: ChildPageLifecycleWrapper(
        index: 1,
        wantKeepAlive: true,
        onLifecycleEvent: _onLifecycleEvent,
        child: GestureDetector(
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: SafeArea(
            bottom: _isOnDrawer ? false : true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isOnDrawer) const Center(child: MSXCommonDialogHeaderWidget()),
                if (!_isOnDrawer) Container(
                    margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Text(
                      context.l10n().on_chain_title_simple,
                      style: context
                          .font18()
                          .copyWith(fontWeight: FontWeight.w500),
                    )),
                _getInputWidget(context),
                Expanded(
                  child: Stack(
                    children: [
                      _getBody(context),
                      Visibility(
                        visible: _isInput,
                        child: Column(
                          children: [
                            Container(
                              height: 16,
                              color: context.cvColors().layerModel,
                            ),
                            Expanded(
                              child: MSXSearchOnChainList(
                                controllerTag: widget.controllerTag,
                                fromPageName: widget.fromPageName ?? '',
                                onChainLogic: searchController,
                                showHot: false,
                                onTap: (MSXOnChainQuotaModel data) {
                                  MSXOnChainTracker.trackButtonClick(
                                    'OnChain币对选择搜索列表点击代币',
                                    extraData: {
                                      'symbol': data.symbol ?? '',
                                      'chain': data.chain ?? '',
                                      'address': data.contractAddress ?? '',
                                    },
                                  );
                                  FocusScope.of(context).requestFocus(FocusNode());
                                  widget.clickSymbolCallback?.call(data);
                                  MSXEventsTrackUtil.track(
                                    MSXSearchEvent.transactionPairsClick.name,
                                    properties: {
                                      'page_name': widget.fromPageName ?? '',
                                      'is_self_choose': data.isWatch,
                                      'tradepair_name': data.symbol,
                                      'is_search_click': true,
                                      'search_keyword': searchController.keyword,
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool get _isOnDrawer => widget.sceneType == MSXSceneType.drawer;

  void _onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        FocusManager.instance.primaryFocus?.unfocus();
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  void _searchTextChange(String text) async {
    searchController.keyword = text;
    searchController.loadData(true, widget.fromPageName);
    MSXEventsTrackUtil.track(MSXSearchEvent.searchClick.name, properties: {
      'page_name': widget.fromPageName ?? '',
      'search_keyword': text,
    });
  }
}
