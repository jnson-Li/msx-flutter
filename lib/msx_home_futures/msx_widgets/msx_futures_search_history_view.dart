import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFuturesSearchHistoryView extends ConsumerStatefulWidget {
  const MSXJCFuturesSearchHistoryView({
    super.key,
    required this.historyDatas,
    required this.onTapDelete,
    required this.symbolCallback,
  });

  final GestureTapCallback? onTapDelete;

  // 搜索的历史数据
  final List<MSXFuturesSymbolModel> historyDatas;

  //
  final ValueChanged<MSXFuturesSymbolModel>? symbolCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCFuturesSearchHistoryViewState();
  }
}

class MSX_JCFuturesSearchHistoryViewState
    extends ConsumerState<MSXJCFuturesSearchHistoryView> {
  //
  MSXKlineMarketType get _coinType {
    return MSXJCHomeFuturesPageState.of(context)?.coinType ??
        MSXKlineMarketType.uType;
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16),
      child: Column(
        children: [
          const SizedBox(
            height: 16,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.l10n().lasted_look, // "搜索历史",
                  style: context.h3().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: FontWeight.w600,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
              InkWell(
                onTap: widget.onTapDelete,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsIconDelete),
                ),
              )
            ],
          ),
          const SizedBox(
            height: 16,
          ),
          _buildHistoryGrid(),
        ],
      ),
    );
  }

  Widget _buildHistoryGrid() {
    double childAspectRatio = 90 / 55;
    double itemSpace = 16.0;
    int columnCount = 3;
    double itemWidth =
        (kJCScreenUtil.screenWidth - itemSpace * (columnCount - 1) - 16 * 2) /
            columnCount;
    if (itemWidth > 95) {
      itemWidth = 95;
    }
    double itemheight = itemWidth / childAspectRatio;
    List<Widget> getData() {
      List<Widget> childrens = [];
      for (int index = 0; index < widget.historyDatas.length; index++) {
        final MSXFuturesSymbolModel infoItem = widget.historyDatas[index];
        childrens.add(
          _itemCell(infoItem: infoItem),
        );
      }
      return childrens;
    }

    // 计算有多少行
    int rowCount = (widget.historyDatas.length / columnCount).ceil();
    double height = itemheight * rowCount + itemSpace * (rowCount - 1);
    return SizedBox(
      height: height,
      child: GridView.count(
        scrollDirection: Axis.vertical,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: columnCount,
        padding: const EdgeInsets.all(0),
        crossAxisSpacing: itemSpace,
        mainAxisSpacing: itemSpace,
        childAspectRatio: childAspectRatio,
        children: getData(),
      ),
    );
  }

  Widget _itemCell({required MSXFuturesSymbolModel infoItem}) {
    //
    final symbolName = _coinType.getSliderViewShowName(infoItem.symbol,
        futuresConfig: MSXFuturesSymbolModel.fromNativeModel(infoItem));
    //
    final typeName = _coinType.getPerpetualName(context, infoItem.symbol,
        MSXFuturesSymbolModel.fromNativeModel(infoItem));
    return InkWell(
      onTap: () {
        // 选择了交易对
        widget.symbolCallback?.call(infoItem);
      },
      child: Container(
        // height: height,
        padding: const EdgeInsets.only(top: 7, bottom: 7),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AutoSizeText(symbolName,
                maxLines: 1,
                style: context.font12().copyWith(
                    color: context.cvColors().textFirst,
                    fontWeight: FontWeight.w500,
                    height: 1),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
            Text(typeName,
                style: context.font12().copyWith(
                    color: context.cvColors().textDisable,
                    fontWeight: FontWeight.w400,
                    height: 1),
                strutStyle: const StrutStyle(
                  forceStrutHeight: true,
                )),
          ],
        ),
      ),
    );
  }
}
