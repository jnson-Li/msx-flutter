import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_tag_icon_new_widget.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_extension/msx_shark_fin_product_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_toast.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_tag_icon_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_purchase_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_product_item_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_product_item_widget_new.dart';

/*展开列表规则
  新手单独一条
  活期单独一条，显示最高收益
  其他定期显示一条，期限为最低到最高，收益显示最高
  新币挖矿和运算力，同个币种下多个产品，每个产品展示一条
  */

class MSX_FinanceExpandeSection {
  final List<MSXFinancialProduct> productList;
  final bool isShowOne;

  MSX_FinanceExpandeSection({
    required this.productList,
    required this.isShowOne,
  });
}

class MSXFinanceExpandedListWidget extends ConsumerStatefulWidget {
  const MSXFinanceExpandedListWidget({
    super.key,
    required this.productGroup,
  });
  final MSXFinanceProductGroup productGroup;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXFfinancEexpandeLlisWwidgetState();
}

class MSXFfinancEexpandeLlisWwidgetState extends ConsumerState<MSXFinanceExpandedListWidget> {
  late List<MSX_FinanceExpandeSection> _sectionList = [];

  // 初始化分组数据
  void _initSectionList() {
    final m = widget.productGroup;
    // List<List<MSXFinancialProduct>> sectionList = [];
    List<MSXFinancialProduct> list_new = [];
    List<MSXFinancialProduct> list_vip_enjoy = [];
    List<MSXFinancialProduct> list_enjoy = [];
    List<MSXFinancialProduct> list_hq = [];
    List<MSXFinancialProduct> list_dq = [];
    List<MSXFinancialProduct> list_qg = [];
    List<MSXFinancialProduct> list_xbwk = [];
    List<MSXFinancialProduct> list_pos = [];
    List<MSXFinancialProduct> list_ysl = [];
    List<MSXFinancialProduct> list_shark_fin = [];
    for (var p in m.allProducts) {
      if (p.isNewbie) {
        list_new.add(p);
        continue;
      }
      if (p.isVipEnjoy) {
        list_vip_enjoy.add(p);
        continue;
      }
      if (p.isEnjoy) {
        list_enjoy.add(p);
        continue;
      }
      final type = p.type;
      switch (type) {
        case MSXJCFinanceProductType.DEMAND_SAVING:
          list_hq.add(p);
          break;
        case MSXJCFinanceProductType.TIME_SAVING:
          list_dq.add(p);
          break;
        case MSXJCFinanceProductType.RUSH:
          list_qg.add(p);
          break;
        case MSXJCFinanceProductType.POS_STAKING:
          list_pos.add(p);
          break;
        case MSXJCFinanceProductType.LAUNCH_POOL:
          list_xbwk.add(p);
          break;
        case MSXJCFinanceProductType.HASH_RATE:
        case MSXJCFinanceProductType.RATE_PERSISTENT:
        case MSXJCFinanceProductType.RATE_CYCLICAL:
          list_ysl.add(p);
          break;
        case MSXJCFinanceProductType.SHARK_FIN:
          list_shark_fin.add(p);
          break;
        default:
      }
    }
    _sectionList = [
      MSX_FinanceExpandeSection(productList: list_new, isShowOne: true),
      MSX_FinanceExpandeSection(productList: list_vip_enjoy, isShowOne: true),
      MSX_FinanceExpandeSection(productList: list_enjoy, isShowOne: true),
      MSX_FinanceExpandeSection(productList: list_hq, isShowOne: true),
      MSX_FinanceExpandeSection(productList: list_dq, isShowOne: true),
      MSX_FinanceExpandeSection(productList: list_qg, isShowOne: true),
      MSX_FinanceExpandeSection(productList: list_xbwk, isShowOne: false),
      MSX_FinanceExpandeSection(productList: list_pos, isShowOne: true),
      MSX_FinanceExpandeSection(productList: list_ysl, isShowOne: false),
      MSX_FinanceExpandeSection(productList: list_shark_fin, isShowOne: false),
    ];

    for(var p in _sectionList){
      if(p.productList.length>0){
        itemLength ++;
      }
    }

  }

  @override
  Widget build(BuildContext context) {
    _initSectionList();
    return _expandedListWidget();
  }

  int itemLength = 0; //用于判断总共会有多少个可以扩展的条目
  int hadAddView = 0; //用于记录是否加过一次可扩展的条目

  Widget _expandedListWidget() {
    return ListView.builder(
      shrinkWrap: true,
      itemCount: _sectionList.length,
      scrollDirection: Axis.vertical,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        final section = _sectionList[index];
        // MSXFinancialProduct? last;
        List<Widget> children = [];

        for (var p in section.productList) {
          // 只显示一个
          if (section.isShowOne) {
            hadAddView++;
            children.add(_rowWidget(product: p, section: section,itemAmount:itemLength==hadAddView));
            break;
          }
        }
        return Column(children: children);
        // return _rowWidget(
        //   product: section.last,
        //   section: section,
        // );
      },
    );
  }

  Widget _rowWidget({required MSXFinancialProduct product, required MSX_FinanceExpandeSection section,required bool itemAmount}) {
    // 产品类别
    final category = MSXJCFinanceCategoryType.fromValue(product.category);
    // 产品类型
    final type = MSXJCFinanceProductType.fromValue(product.productType);
    String? titlePrefix = type?.title(context);
    //! 云算力显示产品名字
    if (category == MSXJCFinanceCategoryType.HASH_RATE) {
      titlePrefix = product.getProductName();
    }

    // title ui 调整
    // String titleText = "$titlePrefix | ${category?.title(context)}";
    // if (product.isSharkFin) {
    //   titleText = context.l10n().finance_sharkfin;
    // }

    String titleText = "${category?.title(context)} - $titlePrefix";
    if (product.isSharkFin) {
      titleText = context.l10n().finance_sharkfin;
    }
    // 年化率
    String yearRate;
    if (section.isShowOne) {
      final list = section.productList.map((e) => e.maxYearRate);
      final max = list.max() ?? 0;
      yearRate = max.decimal.scaleString(digits: 2);
    } else {
      yearRate = product.yearRate() ?? "--";
    }
    //! 云算力不显示年化(空)
    final yearRateText = category == MSXJCFinanceCategoryType.HASH_RATE ? "" : "$yearRate%";

    String subTitle;
    if (MSXJCFinanceProductType.DEMAND_SAVING == type) {
      subTitle = type?.title(context) ?? "--";
    } else {
      final day = product.duration;
      subTitle = "$day${context.l10n().day}";
      if (day <= 0) {
        subTitle = context.l10n().rate_persistent;
      }
    }
    // 定期期限范围
    if (section.isShowOne && section.productList.length > 1) {
      final list = section.productList.map((e) => e.duration);
      final min = list.min() ?? 0;
      final max = list.max() ?? 0;
      final rangeText = max > min ? "$min-$max" : "$min";
      subTitle = "$rangeText${context.l10n().day}";
    }
    // String? tagPath;
    MSXFinanceTagIconType? tagType;

    if (product.isNewbie) {
      tagType = MSXFinanceTagIconType.newbieOnly;
    } else if (product.isVipEnjoy) {
      tagType = MSXFinanceTagIconType.vip_enjoy_right;
    } else if (product.isEnjoy) {
      tagType = MSXFinanceTagIconType.enjoy_right;
    } else if (MSXJCFinanceProductType.RUSH == type) {
      tagType = MSXFinanceTagIconType.rush;
    }
    Widget? tagIcon;
    if (tagType != null) {
      tagIcon = MSXFinanceTagIconWidget(type: tagType);
    }

    return MSXFinanceProductItemWidget(
      // tagPath: tagPath,
      tagIcon: tagIcon,
      title: titleText,
      value: yearRateText,
      subTitle: subTitle,
      // isLastItem: itemAmount,
      onTap: () {
        // if (product.conditionSwitch == true) {
        //   _onTapEnjoyProduct(product, section.productList);
        //   return;
        // }
        _onTapProduct(product, section.productList);
      },
    );
  }

  // void _onTapEnjoyProduct(MSXFinancialProduct product, List<MSXFinancialProduct> section) async {
  //   final validJson = await MSXFinanceOverviewRepository().checkEligibility(productId: product.id);
  //   if (validJson == null) {
  //     return;
  //   }
  //   if (MSXEnjoyConditionType.isValidAll(validJson) == false) {
  //     // ignore: use_build_context_synchronously
  //     MSXFinanceEnjoyConditionDialog.showDialog(context, product: product, validJson: validJson, onTap: (isBuy) {
  //       if (isBuy) {
  //         _onTapProduct(product, section);
  //       }
  //     },);
  //     return;
  //   }
  //   _onTapProduct(product, section);
  // }

  void _onTapProduct(MSXFinancialProduct product, List<MSXFinancialProduct> section) {
    if (MSXUserInfoManager().isLogin() == false) {
      pushToLogin();
      return;
    }
    // 鲨鱼鳍
    if (product.isSharkFin) {
      context.push(MSXFinanceRouters.financeSharkFinPage);
      return;
    }

    final category = MSXJCFinanceCategoryType.fromValue(product.category);
    if (category == null) {
      return;
    }
    // 云算力和新币挖矿拦截提示 (云算力有多个产品类型,不能用type, 要使用category判断)
    if (product.categoryType == MSXJCFinanceCategoryType.HASH_RATE || product.type == MSXJCFinanceProductType.LAUNCH_POOL) {
      final tips = product.getValidTips(context);
      if (tips != null) {
        XCMToast.warning(tips);
        return;
      }
    }

    final item = MSXJCFinanceProductItem.fromJson(product.singleGroup().toMap());

    switch (category) {
      case MSXJCFinanceCategoryType.SAVING:
        // context.push(MSXFinanceRouters.financeSavingPurchasePage);
      //理财产品 进入详情拦截
      if(product.isCanBuy()){
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MSXFinanceSavingsPurchasePage(
              currency: product.currency,
              product: null,
              productList: section,
            ),
          ),
        );
      }else{
        XCMToast.warning(product.getValidTips(context));
      }

        break;
      case MSXJCFinanceCategoryType.STAKING:
        // context.push(MSXFinanceRouters.financePledgePage);
        if (product.type == MSXJCFinanceProductType.POS_STAKING) {
          final path = MSXFinanceRouters.posStakingDetail(currency: product.currency);
          context.push(path);
        } else if (product.type == MSXJCFinanceProductType.LAUNCH_POOL) {
          final path = MSXFinanceRouters.launchPoolDetail(groupId: product.groupId.toString());
          context.push(path);
        }
        break;
      case MSXJCFinanceCategoryType.HASH_RATE:
        final financialProductsItem = item.productCollections?.first.financialProducts?.first;
        final productId = financialProductsItem?.id ?? 0;
        final productType = financialProductsItem?.productType ?? "HASH_RATE";
        final interestCurrency = financialProductsItem?.interestCurrency ?? "";
        final path = MSXFinanceRouters.allHashRateDetail(
          productId: productId.toString(),
          productType: productType,
          interestCurrency: interestCurrency,
        );
        context.push(path);
        break;
      case MSXJCFinanceCategoryType.SIMPLE_EARN:
        break;
    }
  }
}
