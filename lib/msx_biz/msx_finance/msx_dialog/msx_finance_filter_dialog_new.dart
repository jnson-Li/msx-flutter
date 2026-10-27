import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/generated/jc_assets.dart';




class MSXFinanceFilterDialogNew extends ConsumerStatefulWidget {
  const MSXFinanceFilterDialogNew({
    super.key,
    required this.itemList,
    required this.selectedItemList,
    required this.confirmTap,
    this.singleSelect = false,
    required this.singleCallback
  });

  final bool singleSelect;
  final List<MSXFinanceFilterItem> itemList;
  final List<MSXFinanceFilterItem> selectedItemList;
  final Function(List<MSXFinanceFilterItem>) confirmTap;
  final Function(List<MSXFinanceFilterItem>) singleCallback;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      MSX_FinanceFilterDialogNewState();

  static void showDialog(
    BuildContext context, {
    required List<MSXFinanceFilterItem> itemList,
    required List<MSXFinanceFilterItem> selectedItemList,
    required Function(List<MSXFinanceFilterItem>) confirmTap,
    bool singleSelect = false,
    required Function(List<MSXFinanceFilterItem>) singleCallback,

  }) {
    showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        useSafeArea: false,
        enableDrag: false,
        barrierColor: context.cvColors().toastBackground,
        context: context,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return MSXFinanceFilterDialogNew(
            itemList: itemList,
            selectedItemList: selectedItemList,
            confirmTap: confirmTap,
            singleSelect: singleSelect,
            singleCallback: singleCallback,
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


  //日期类型
  static List<MSXFinanceFilterItem> dateTypeItemList(BuildContext context) => [
    MSXFinanceFilterItem(type: MSXFinanceFilterItemType.duration, title: context.l10n().all_date_type),
    MSXFinanceFilterItem(type: MSXFinanceFilterItemType.timeSaving, title: context.l10n().finance_ding_qi),
  ];
  
  // 获取带选中状态的日期类型列表
  static List<MSXFinanceFilterItem> getDateTypeItemListWithSelection(BuildContext context, List<MSXFinanceFilterItem> selectedItems) {
    final items = dateTypeItemList(context);
    final isTimeSavingSelected = selectedItems.any((item) => item.type == MSXFinanceFilterItemType.timeSaving);
    final isDurationSelected = selectedItems.any((item) => item.type == MSXFinanceFilterItemType.duration);
    final hasAnySelection = isTimeSavingSelected || isDurationSelected;
    
    
    // 设置选中状态
    for (int i = 0; i < items.length; i++) {
      var item = items[i];
      bool shouldSelect = false;
      
      if (hasAnySelection) {
        // 如果有选中项，按正常逻辑处理
        if (item.type == MSXFinanceFilterItemType.timeSaving) {
          shouldSelect = isTimeSavingSelected;
        } else if (item.type == MSXFinanceFilterItemType.duration) {
          shouldSelect = isDurationSelected;
        }
      } else {
        // 如果没有选中项，默认选中第一个
        shouldSelect = i == 0;
      }
      
      item.isSelected = shouldSelect;
    }
    
    return items;
  }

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

class MSX_FinanceFilterDialogNewState extends ConsumerState<MSXFinanceFilterDialogNew> {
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
      itemChildren.add(_titleAndCheckWidget(item));
    }


    List<Widget> singleSelectChild = [];

    for (int j = 0;j<widget.itemList.length;j++){
      singleSelectChild.add(
          InkWell(
              onTap:(){
                
                for(int i = 0;i<widget.itemList.length;i++){
                  widget.itemList[i].isSelected = false;
                }

                widget.itemList[j].isSelected = true;
                

                // 只传递选中的项目
                final selectedItems = widget.itemList.where((item) => item.isSelected).toList();
                widget.singleCallback(selectedItems);
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              child:Column(
                children: [
                  Divider(color: context.cvColors().divideSecondLine,),
                  Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.only(top: 15,bottom: 15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(widget.itemList[j].title, style: context.font16().copyWith(
                            color: context
                                .cvColors()
                                .textFirst
                        ),),
                        const SizedBox(width: 8),
                        Visibility(
                          visible: widget.itemList[j].isSelected,
                          child: SvgPicture.asset(
                            context.asset(MsximageAsset.assetSvgMsxIconsCommonCheckedIcon,
                                noDark: true),
                            colorFilter: ColorFilter.mode(
                                context.cvColors().textFirst,
                                BlendMode.srcATop),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )

          )
      );
    }

    return !widget.singleSelect ?
    Container(
      constraints: const BoxConstraints(minHeight: 100),
      padding: EdgeInsets.fromLTRB(
          0, 20, 0, 20.0 + MSXJCScreenUtil
          .get()
          .bottomBarHeight),
      decoration: BoxDecoration(
          color: context
              .cvColors()
              .bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(15))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(context
                  .l10n()
                  .filter_condition,
                  style: context.font16().copyWith(
                      fontWeight: FontWeight.w500)),
              const SizedBox(width: 6,),
              Text("(${context
                  .l10n()
                  .support_multiple})",
                  style: context.font16().copyWith(color: context
                      .cvColors()
                      .textIconRebateHints)),
            ],
          ),
          const SizedBox(height: 10),
          ...itemChildren,
          Container(
            height: 8,
            decoration: BoxDecoration(
                color: context
                    .cvColors()
                    .bgCommonQuaternary
            ),
          ),
          // _bottomButtonWidget(),
          _bottomOneButtonWidget(),
        ],
      ),
    )  :
    Container(
      constraints: const BoxConstraints(minHeight: 100),
      padding: EdgeInsets.fromLTRB(
          0, 20, 0, 20.0 + MSXJCScreenUtil
          .get()
          .bottomBarHeight),
      decoration: BoxDecoration(
          color: context
              .cvColors()
              .bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(15))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...singleSelectChild,
          Container(
            height: 8,
            decoration: BoxDecoration(
                color: context
                    .cvColors()
                    .bgCommonQuaternary
            ),
          ),
          // _bottomButtonWidget(),
          GestureDetector(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.only(top: 19, bottom: 19),
              child: Text(context.l10n().cancel,
                style: context.font16().copyWith(
                    color: context.cvColors().textFirst),
              ),
            ),
          )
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



  Widget _bottomOneButtonWidget() {
    return Container(
      height: 60,
      child:Center(
        child: InkWell(
          onTap: () {
            widget.confirmTap(_getEnableItemList());
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
          child: Center(
            child: Text(
              context.l10n().confirm,
              style: context
                  .font16()
                  .copyWith(fontWeight: FontWeight.w500, color: context.cvColors().textFirst),
            ),
          ),
        ),
      ));
  }

}
