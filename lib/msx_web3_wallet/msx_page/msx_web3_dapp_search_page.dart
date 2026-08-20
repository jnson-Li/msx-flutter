import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_api/msx_web3_wallet_repository.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_chain.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_controller.dart';
import 'package:msx/msx_web3_wallet/msx_base/msx_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_future_ext.dart';
import 'package:msx/msx_web3_wallet/msx_extention/msx_widget_ext.dart';
import 'package:msx/msx_web3_wallet/msx_model/dapp_type_model.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_account_service.dart';
import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/msx_web3_wallet/webview/controller/dapp_controller.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:get/get.dart';

import 'package:msx/msx_web3_wallet/msx_base/msx_wallet_base_state.dart';
import 'package:msx/msx_web3_wallet/msx_event_track/msx_web3_events_track_util.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_limited_list.dart';

class MSXWeb3DappSearchPage extends StatefulWidget {
  const MSXWeb3DappSearchPage({super.key, required this.tabIndex});

  final int tabIndex;

  @override
  State<MSXWeb3DappSearchPage> createState() => MSX_Web3DappSearchPageState();
}

class MSXWeb3DAppSearchPageController extends MSXBaseController {
  final dapp = Get.find<DappController>();
  RxList<DappTypleListModel> searchResult = RxList<DappTypleListModel>([]);

  TextEditingController textController = TextEditingController();

  ScrollController scrollController = ScrollController();

  ScrollController historyScrollController = ScrollController();

  RxBool showClear = false.obs;

  RxList<DappTypleListModel> searchHistoryLink = <DappTypleListModel>[].obs;

  RxBool visSearchHistoryView = true.obs;

  var _listener;

  init() {
    _listener = () {
      if (textController.text.isNotEmpty) {
        onSearch(textController.text);
        showClear.value = true;
        visSearchHistoryView.value = false;
      } else {
        searchResult.value = [];
        showClear.value = false;
        getSearchHistory();
      }
    };

    textController.addListener(_listener);
  }

  close() {
    textController.removeListener(_listener);
  }

  onSearch(String keyword) {
    MSXWeb3WalletRepository().getDAppSearchList(keyword).atomicScope(flag: () async {
      return textController.text;
    }).then((list) {
      searchResult.value = list;
    });
  }

  Future saveSearchHistory(DappTypleListModel model) async {
    var result = await MSXWeb3AccountService.ins.getSearchDAppLink();
    String jsonString = "";
    if (result != null && result.length > 0) {
      var i = -1;
      i = result.indexWhere((item) => item.url == model.url);
      if (i > -1) {
        result.remove(i);
      }
      result.add(model);
      jsonString = result.toJsonString();
    } else {
      MSXLimitedList<DappTypleListModel> mList = MSXLimitedList(maxLength: 10);
      mList.add(model);
      jsonString = mList.toJsonString();
    }

    await MSXWeb3AccountService.ins.saveSearchDAppLink(jsonString);
  }

  Future getSearchHistory() async {
    searchHistoryLink.clear();
    var result = await MSXWeb3AccountService.ins.getSearchDAppLink();
    if (result != null) {
      result.forEachIndexed((index, item) {
        searchHistoryLink.add(DappTypleListModel(
            id: item.id, chainId: item.chainId, name: item.name, url: item.url, logo: item.logo, intro: item.intro));
      });
      visSearchHistoryView.value = true;
    } else {
      visSearchHistoryView.value = false;
    }

    return searchHistoryLink;
  }
}

class MSX_Web3DappSearchPageState extends MSXWalletBaseState<MSXWeb3DappSearchPage, MSXWeb3DAppSearchPageController> {
  onInit() {
    WebUri? uri = controller.dapp.preProcessUri.value ??
        controller.dapp.currentVisibleUri.value ??
        controller.dapp.currentProcessUri.value;
    if (uri != null) {
      controller.textController.text = uri.toString();
    }

    controller.init();
  }

  // TextEditingController get textController => controller.textController;

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return MSXJCAppBar(
      title: null,
      backIconShow: false,
      titleWidth: kJCScreenUtil.screenWidth,
      titleWidget: Row(
        children: [
          Expanded(
              child: Container(
            decoration: BoxDecoration(
              color: context.cvColors().bgSecond,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                width: 1.5,
                color: context.cvColors().textFirst,
              ),
            ),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 36,
            child: Row(
              children: [
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxThirdIcThirdPaySeach,
                  colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop),
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                ).extStyle(margin: const EdgeInsets.fromLTRB(12, 10, 8, 10)),
                Expanded(
                    child: TextField(
                  style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w400),
                  keyboardType: TextInputType.url,
                  textAlign: TextAlign.start,
                  controller: controller.textController,
                  onSubmitted: (value) {
                    var chain = MSXWeb3AccountService.ins.getCurrentChain();
                    controller.dapp.openUrl(context, value, chain: chain.chain, pushReplacement: true);
                    if (controller.dapp.searchIsUrl(value)) {
                      controller.saveSearchHistory(DappTypleListModel(
                          id: null, chainId: chain.chainId, name: "", url: value, logo: "", intro: ""));
                    }
                  },
                  autofocus: true,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.only(top: 2),
                    suffixIcon: _suffixIcon(context),
                    suffixIconConstraints: const BoxConstraints(maxHeight: 20),
                    hintText: context.l10n().dapp_search,
                    hintStyle: context.font16().copyWith(
                          color: context.cvColors().textDisable,
                          fontWeight: MSXFontWeightXT.w400,
                        ),
                  ),
                )),
                SizedBox(width: 12)
              ],
            ),
          )),
          Text(
            context.l10n().cancel,
            style: context.font16().medium().copyWith(color: context.cvColors().textFirst),
          ).extStyle(margin: const EdgeInsets.only(right: 20)).onTap(() {
            context.popHybrid();
          })
        ],
      ),
    );
  }

  Widget _suffixIcon(BuildContext context) {
    var list = <Widget>[];
    list.add(_clearWidget(context));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: list,
    );
  }

  /// 删除按钮
  Widget _clearWidget(BuildContext context) {
    return Obx(() {
      if (!controller.showClear.value) {
        return SizedBox();
      }
      return InkWell(
        onTap: () {
          controller.textController.clear();
        },
        child: Padding(
          padding: const EdgeInsets.only(
            left: 12.0,
          ),
          child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(context.cvColors().iconFillColor, BlendMode.srcATop)),
        ),
      );
    });
  }

  @override
  MSXWeb3DAppSearchPageController createController() {
    return MSXWeb3DAppSearchPageController();
  }

  @override
  Widget buildBody(BuildContext context) {
    return Obx(() {
      if (controller.visSearchHistoryView.value) {
        return Padding(
          padding: const EdgeInsets.only(left: 20, right: 20, top: 5),
          child: _searchHistoryWidget(),
        );
      }

      if (controller.searchResult.isNotEmpty) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n().web3_dapp_search_result,
              style: context.cvColors().textFirst.s18W400,
            ).extStyle(margin: const EdgeInsets.only(left: 20, right: 20, top: 16)),
            Expanded(
                child: ListView.builder(
                    padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
                    controller: controller.scrollController, //不加个控制器，搜索的时候会顶上去
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: controller.searchResult.length,
                    itemBuilder: _itemBuilder))
          ],
        );
      }
      return SizedBox();
    });
  }

  Widget _itemBuilder(BuildContext context, int index) {
    var tmpModel = controller.searchResult[index];
    var model = DappModel(
      url: tmpModel.url ?? '',
      name: tmpModel.name,
      icon: tmpModel.logo,
    );
    return Container(
      padding: EdgeInsets.only(top: 10, bottom: 10, left: 20, right: 20),
      margin: EdgeInsets.only(bottom: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          MSXRoundedNetworkImage(
            context: context,
            imageUrl: model.icon,
            width: 40,
            height: 40,
            borderRadius: 12,
            errorWidget: Image.asset(
              context.asset(MsximageAsset.assetPngMsxWeb3DappEmptyIcon),
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
            placeholder: Image.asset(
              context.asset(MsximageAsset.assetPngMsxWeb3DappEmptyIcon),
              width: 40,
              height: 40,
              fit: BoxFit.cover,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  model.name ?? "",
                  style: context
                      .font16()
                      .copyWith(color: context.cvColors().textFirst, fontWeight: MSXUIConstants.fontWeight500),
                ),
                Text(model.url,
                    style: context
                        .font11()
                        .copyWith(color: context.cvColors().textThird, fontWeight: MSXUIConstants.fontWeight400))
              ],
            ),
          )
        ],
      ).onTap(() async {
        var chain = MSXChainService.ins.findChainInfoById(chainId: tmpModel.chainId ?? gJuChainInfo.chainId);
        controller.dapp.openDapp(context, dAppModel: model, chainInfo: chain, pushReplacement: true,connectType: MSXOpenDappType.manual_input.value);
        await controller.dapp.saveDappDBNew(context, model: tmpModel, needResetView: widget.tabIndex == 0);
        controller.dapp.getRecentModel(context);
        if (tmpModel.url != null) {
          controller.saveSearchHistory(tmpModel);
        }
      }),
    );
  }

  Widget _searchHistoryWidget() {
    return ListView.builder(
        padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
        controller: controller.historyScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: controller.searchHistoryLink.length,
        itemBuilder: _searchHistoryItem);
  }

  Widget _searchHistoryItem(BuildContext context, int index) {
    var entity = controller.searchHistoryLink[index];
    return GestureDetector(
      onTap: () {
        if (entity.url != null) {
          var model = DappModel(
            url: entity.url ?? "",
            name: entity.name ?? "",
            icon: entity.logo ?? "",
          );
          var chain = MSXChainService.ins.findChainInfoById(chainId: entity.chainId ?? gJuChainInfo.chainId);
          controller.dapp.openUrl(context, model.url, chain: chain?.chain, pushReplacement: true);
          controller.saveSearchHistory(entity);
        } else {
          XCMToast.error("link error");
        }
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 10),
        child: Row(children: [
          SvgPicture.asset(
            context.asset(MsximageAsset.assetSvgMsxWeb3SearchHistoryItemImg, noDark: true),
            width: 16,
            height: 16,
          ),
          const SizedBox(
            width: 10,
          ),
          Expanded(child: Text(
            entity.url ?? "",
            style: context.font12().copyWith(color: context.cvColors().textFirst),
          )),
        ]),
      ),
    );
  }

  @override
  void onClose() {
    controller.textController.dispose();
    controller.scrollController.dispose();
    controller.historyScrollController.dispose();
    controller.close();
    super.onClose();
  }
}
