import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_widget/msx_home_vajra_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

class MSXHomeVajraSearchPage extends StatefulWidget {
  const MSXHomeVajraSearchPage({super.key, required this.sourceList});
  final List<MSXHomeVajraSectionModel> sourceList;

  @override
  State<MSXHomeVajraSearchPage> createState() => MSX_HomeVajraSearchPageState();
}

class MSX_HomeVajraSearchPageState extends State<MSXHomeVajraSearchPage> {
  /// 金刚区
  TextEditingController textController = TextEditingController();
  ScrollController scrollController = ScrollController();
  RxBool showClear = false.obs;

  List<MSXHomeVajraWidgetModel> allList = [];

  RxList<MSXHomeVajraWidgetModel> searchList = RxList([]);

  @override
  void initState() {
    for (var e in widget.sourceList) {
      final items = e.sonList
          ?.map((e) => MSXHomeVajraWidgetModel.fromVajra(e))
          .toList();
      if (items?.isNotEmpty == true) {
        allList.addAll(items!);
      }
    }

    textController.addListener(() {
      if (textController.text.isNotEmpty) {
        showClear.value = true;
        onSearch(textController.text);
      } else {
        showClear.value = false;
        searchList.value = [];
      }
    });
    super.initState();
  }

  void onSearch(String keyword) {
    searchList.value = allList.filter((e) {
      return e.name?.contains(keyword) ?? false;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: buildAppBar(context),
      body: Column(
        children: [
          Expanded(
            child: _buildSearchList(),
          )
        ],
      ),
    );
  }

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
            ),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            height: 36,
            child: Row(
              children: [
                SvgPicture.asset(
                  MsximageAsset.assetSvgMsxThirdIcThirdPaySeach,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().iconFillColor, BlendMode.srcATop),
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                ).marginOnly(left: 12, top: 10, right: 8, bottom: 10),
                Expanded(
                    child: TextField(
                  style:
                      context.font16().copyWith(fontWeight: MSXFontWeightXT.w400),
                  keyboardType: TextInputType.url,
                  textAlign: TextAlign.start,
                  controller: textController,
                  maxLength: 20,
                  onSubmitted: (value) {},
                  autofocus: true,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    isCollapsed: true,
                    counterText: '',
                    contentPadding: const EdgeInsets.only(top: 2),
                    suffixIcon: _suffixIcon(context),
                    suffixIconConstraints: const BoxConstraints(maxHeight: 20),
                    hintText: context.l10n().dapp_search,
                    hintStyle: context.font16().copyWith(
                          color: context.cvColors().textThird,
                          fontWeight: MSXFontWeightXT.w400,
                        ),
                  ),
                )),
                const SizedBox(width: 8)
              ],
            ),
          )),
          InkWell(
            child: Text(
              context.l10n().cancel,
              style: context
                  .font14()
                  .medium()
                  .copyWith(color: context.cvColors().textFirst),
            ).marginOnly(right: 20),
            onTap: () {
              context.popHybrid();
            },
          )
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
      if (!showClear.value) {
        return const SizedBox();
      }
      return InkWell(
        onTap: () {
          textController.clear();
        },
        child: Padding(
          padding: const EdgeInsets.only(
            left: 12.0,
          ),
          child: SvgPicture.asset(
              context.asset(MsximageAsset.assetSvgMsxIconsSearchCleanIcon),
              width: 20,
              height: 20,
              colorFilter: ColorFilter.mode(
                  context.cvColors().iconFillColor, BlendMode.srcATop)),
        ),
      );
    });
  }

  Widget _buildSearchList() {
    return Obx(() => ListView.builder(
        padding: EdgeInsets.only(bottom: kJCScreenUtil.bottomBarHeight),
        controller: scrollController, //不加个控制器，搜索的时候会顶上去
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: searchList.length,
        itemBuilder: _itemBuilder));
  }

  Widget _itemBuilder(BuildContext context, int index) {
    var model = searchList[index];
    return InkWell(
      onTap: () {
        if (model.isNeedLogin == 1 && !MSXUserInfoManager().isLogin()) {
          pushToLogin();
        } else {
          pushTo(context, uri: model.link);
        }
      },
      child: Container(
          padding: const EdgeInsets.only(top: 10, bottom: 10, left: 20, right: 20),
          margin: const EdgeInsets.only(bottom: 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                // decoration: BoxDecoration(
                //   color: context.cvColors().bgSecond,
                //   borderRadius: const BorderRadius.all(Radius.circular(8)),
                // ),
                child: Container(
                  alignment: Alignment.center,
                  height: 28,
                  child: MSXJCNetWorkImage(
                    model.icon ?? '',
                    placeholderWidget: Container(
                      color: Colors.transparent,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                model.name ?? '',
                maxLines: 1,
                style: context.cvColors().textFirst.s13W500,
              )
            ],
          )),
    );
  }
}
