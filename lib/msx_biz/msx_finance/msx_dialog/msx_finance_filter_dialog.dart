import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCFinanceShowDialog {
  ///
  final bool showDialog;

  const MSXJCFinanceShowDialog({
    required this.showDialog,
  });
}

enum MSXFinanceFilterItemType {
  //仅显示可购
  onlyShowBuyable,
  //匹配我的资产
  matchMyFund,
  //参考年化排序（从高到低）
  referYearSort,
  //我已质押的奖池
  pledgedPool,
  ///我已申购的产品
  subscribedProduct,

  ///产品
  product,
  lcb, // 理财宝
  zywk, // 质押挖矿
  ysl, // 云算力
  shark, // 鲨鱼鳍

  ///期限
  duration,
  demandSaving, // 活期
  timeSaving, // 定期
  rush, // 抢购
}

class MSXFinanceFilterItem {
  final MSXFinanceFilterItemType type;
  final String title;
  bool isSelected; // 是否选中
  List<MSXFinanceFilterItem> children; //子选项
  MSXFinanceFilterItem({
    required this.type,
    required this.title,
    this.isSelected = false,
    this.children = const [],
  });

  void resset() {
    isSelected = false;
    for (var e in children) {
      e.isSelected = false;
    }
  }

  @override
  String toString() {
    return 'MSXFinanceFilterItem(type: $type, title: $title, isSelected: $isSelected, children: $children)\n';
  }
}

class MSXFinanceFilterDialog extends ConsumerStatefulWidget {
  const MSXFinanceFilterDialog({
    super.key,
    required this.itemList,
    required this.selectedItemList,
    required this.confirmTap,
  });
  final List<MSXFinanceFilterItem> itemList;
  final List<MSXFinanceFilterItem> selectedItemList;
  final Function(List<MSXFinanceFilterItem>) confirmTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FinanceFilterDialogState();

  static void showDialog(
    BuildContext context, {
    required List<MSXFinanceFilterItem> itemList,
    required List<MSXFinanceFilterItem> selectedItemList,
    required Function(List<MSXFinanceFilterItem>) confirmTap,
  }) {
    showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        useSafeArea: false,
        enableDrag: false,
        context: context,
        barrierColor: context.cvColors().toastBackground,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return MSXFinanceFilterDialog(
            itemList: itemList,
            selectedItemList: selectedItemList,
            confirmTap: confirmTap,
          );
        });
  }

  // 理财总览筛选项
  static List<MSXFinanceFilterItem> overviewItemList(BuildContext context) => [
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.onlyShowBuyable,
            title: context.l10n().finance_only_show_buyable),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.matchMyFund,
            title: context.l10n().finance_match_my_fund),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.referYearSort,
            title: context.l10n().finance_refer_year_sort),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.product,
            title: context.l10n().finance_product,
            children: [
              MSXFinanceFilterItem(
                  type: MSXFinanceFilterItemType.lcb,
                  title: context.l10n().finance_saving),
              MSXFinanceFilterItem(
                  type: MSXFinanceFilterItemType.zywk,
                  title: context.l10n().jc_pledge_mine),
              MSXFinanceFilterItem(
                  type: MSXFinanceFilterItemType.ysl,
                  title: context.l10n().finance_hash_rate),
              MSXFinanceFilterItem(
                  type: MSXFinanceFilterItemType.shark,
                  title: context.l10n().finance_shark),
            ]),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.duration,
            title: context.l10n().duration,
            children: [
              MSXFinanceFilterItem(
                  type: MSXFinanceFilterItemType.demandSaving,
                  title: context.l10n().finance_huo_qi),
              MSXFinanceFilterItem(
                  type: MSXFinanceFilterItemType.timeSaving,
                  title: context.l10n().finance_ding_qi),
            ]),
      ];
  // 理财宝筛选项
  static List<MSXFinanceFilterItem> savingsItemList(BuildContext context) => [
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.onlyShowBuyable,
            title: context.l10n().finance_only_show_buyable),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.matchMyFund,
            title: context.l10n().finance_match_my_fund),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.referYearSort,
            title: context.l10n().finance_refer_year_sort),
        // MSXFinanceFilterItem(type: MSXFinanceFilterItemType.duration, title: "期限", children: [
        //   MSXFinanceFilterItem(type: MSXFinanceFilterItemType.demandSaving, title: "活期"),
        //   MSXFinanceFilterItem(type: MSXFinanceFilterItemType.timeSaving, title: "定期"),
        // ]),
      ];
  // 质押挖矿筛选项
  static List<MSXFinanceFilterItem> pledgeItemList(BuildContext context) => [
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.onlyShowBuyable,
            title: context.l10n().finance_only_show_buyable),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.matchMyFund,
            title: context.l10n().finance_match_my_fund),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.referYearSort,
            title: context.l10n().finance_refer_year_sort),
      ];
  // 新币挖矿筛选项
  static List<MSXFinanceFilterItem> launchPoolItemList(BuildContext context) => [
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.onlyShowBuyable,
            title: context.l10n().finance_only_show_buyable),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.matchMyFund,
            title: context.l10n().finance_match_my_fund),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.pledgedPool,
            title: context.l10n().finance_pledged_pool),
      ];
   // 云算力矿筛选项
  static List<MSXFinanceFilterItem> cloudePowerItemList(BuildContext context) => [
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.onlyShowBuyable,
            title: context.l10n().finance_only_show_buyable),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.matchMyFund,
            title: context.l10n().finance_match_my_fund),
        MSXFinanceFilterItem(
            type: MSXFinanceFilterItemType.subscribedProduct,
            title: context.l10n().finance_subscribe_product),
      ];
}

class MSX_FinanceFilterDialogState extends ConsumerState<MSXFinanceFilterDialog> {
  List<MSXFinanceFilterItem> _getEnableItemList() {
    List<MSXFinanceFilterItem> list = [];

    for (var item in widget.itemList) {
      if (item.children.isEmpty) {
        if (item.isSelected) {
          list.add(item);
        }
      } else {
        for (var element in item.children) {
          if (element.isSelected) {
            list.add(element);
          }
        }
      }
    }
    return list;
  }

  void _refreshSelectedState() {
    final filterList = widget.selectedItemList;
    for (var item in widget.itemList) {
      if (item.children.isEmpty) {
        final list = filterList.where((e) => e.type == item.type).toList();
        item.isSelected = list.isNotEmpty;
      } else {
        int count = 0;
        for (var element in item.children) {
          final list = filterList.where((e) => e.type == element.type).toList();
          element.isSelected = list.isNotEmpty;
          if (list.isNotEmpty) {
            count += 1;
          }
        }
        item.isSelected = count > 0;
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _refreshSelectedState();
  }

  @override
  Widget build(BuildContext context) {
    // return Container(height: 200, color: context.cvColors().main,);
    // 遍历筛选项
    List<Widget> itemChildren = [];
    for (var item in widget.itemList) {
      if (item.children.isNotEmpty) {
        itemChildren.add(_titleAndArrowWidget(item));
        // 添加子选项
        if (item.isSelected) {
          for (var e in item.children) {
            itemChildren.add(_titleAndCheckWidget(e));
          }
        }
      } else {
        itemChildren.add(_titleAndCheckWidget(item));
      }
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 100),
      padding: EdgeInsets.fromLTRB(
          0, 20, 0, 20.0 + MSXJCScreenUtil.get().bottomBarHeight),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(15))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [

          //清空功能先去掉
          // Row(
          //   children: [
          //     Text(context.l10n().filter_condition,
          //         style: context.h2().copyWith(fontWeight: FontWeight.w600)),
          //     const SizedBox(width: 6,),
          //     Text("(${context.l10n().support_multiple})", style: context.h4()),
          //     const Spacer(),
          //     InkWell(
          //       child: Text(context.l10n().clear_data,
          //           style:
          //               context.h3().copyWith(color: context.cvColors().main)),
          //       onTap: () {
          //         for (var element in widget.itemList) {
          //           element.resset();
          //         }
          //         setState(() {});
          //       },
          //     ),
          //   ],
          // ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(context.l10n().filter_condition,
                    style: context.font16().copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(width: 6,),
                Text("(${context.l10n().support_multiple})", style: context.font16().copyWith(color:context.cvColors().textIconRebateHints )),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ...itemChildren,
          // _bottomButtonWidget(),
          _bottomOneButtonWidget(),
        ],
      ),
    );
  }

  Widget _titleAndCheckWidget(MSXFinanceFilterItem item) {
    return InkWell(
      onTap: () {
        setState(() {
          item.isSelected = !item.isSelected;
        });
      },
      child:Column(
        children: [
          Container(
            padding: const EdgeInsets.only(left: 16,right: 16),
            height: 60,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(item.title, style: context.font16().copyWith(color: context.cvColors().textFirst)),
                const Spacer(),
                SvgPicture.asset(
                  context.asset(item.isSelected
                      ? MsximageAsset.assetSvgMsxFinanceFilterCheck
                      : MsximageAsset.assetSvgMsxFinanceFilterUnCheck),
                  width: 24,
                  height: 24,
                ),

                //以前的check UI
                // SvgPicture.asset(
                //   context.asset(item.isSelected
                //       ? MsximageAsset.assetSvgMsxKCheckedIcon
                //       : MsximageAsset.assetSvgMsxSpotUncheckedImg),
                //   width: 16,
                //   height: 16,
                // ),
              ],
            ),
          ),
          Divider(height: 0.5,color: context.cvColors().divideSecondLine,)
        ],
      )


    );
  }

  Widget _titleAndArrowWidget(MSXFinanceFilterItem item) {
    return InkWell(
      onTap: () {
        setState(() {
          item.isSelected = !item.isSelected;
        });
      },
      child: SizedBox(
        height: 40,
        child: Row(
          children: [
            Text(item.title,
                style: context.h3().copyWith(
                    color: context.cvColors().textDisable)),
            const Spacer(),
            Container(
              width: 16,
              height: 16,
              alignment: Alignment.center,
              child: SvgPicture.asset(
                context.asset(item.isSelected
                    ? MsximageAsset.assetSvgMsxFinanceArrowUp
                    : MsximageAsset.assetSvgMsxFinanceArrowDown),
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _bottomOneButtonWidget() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: 40,
        width: double.infinity,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            widget.confirmTap(_getEnableItemList());
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          child: Container(
            decoration: BoxDecoration(
              color: context.cvColors().textFirst,
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: Text(
              context.l10n().confirm,
              style: context
                  .font16()
                  .copyWith(fontWeight: FontWeight.w500, color: context.cvColors().textInverseMain),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bottomButtonWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 30),
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: context.cvColors().bgButtonGray,
                    borderRadius: BorderRadius.circular(5)),
                child: Text(context.l10n().cancel,
                    style: context.h2().copyWith(fontWeight: FontWeight.w600)),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: () {
                widget.confirmTap(_getEnableItemList());
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: context.cvColors().main,
                    borderRadius: BorderRadius.circular(5)),
                child: Text(
                  context.l10n().confirm,
                  style: context
                      .h2()
                      .copyWith(fontWeight: FontWeight.w600, color: context.cvColors().textIconStaticButtonText),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
