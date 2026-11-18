import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_shark_fin/msx_extension/msx_shark_fin_product_extension.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_tag_icon_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_overview_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_shark_fin_repository.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_enjoy_condition_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_finance_provider.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_savings/msx_finance_savings_purchase_page.dart';
import 'package:msx/msx_biz/msx_finance/msx_overview/msx_finance_banner_item_widget.dart';

class MSXFinanceRecommendWidget extends ConsumerStatefulWidget {
  const MSXFinanceRecommendWidget({super.key, required this.title, required this.listData, this.isShowStatusIcon});
  final String title;
  // 推荐产品数据
  final List<MSXFinanceProductGroup> listData;
  // 显示产品状态标签
  final bool? isShowStatusIcon;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceRecommendWidgetState();
}

class MSX_FinanceRecommendWidgetState extends ConsumerState<MSXFinanceRecommendWidget> {
  final ScrollController _controller = ScrollController();
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      // 计算当前的滚动下标
      int index = ((_controller.offset + 100) / 230).round(); // 假设每个列表项的高度为50
      if (index >= 0 && index < widget.listData.length && index != _currentIndex) {
        setState(() {
          _currentIndex = index;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _recommendWidget();
  }

  Widget _getLoadingList() {
    return ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: 2, // 设置项目的总数
        itemBuilder: (BuildContext context, int index) {
          return Container(
            width: 224,
            margin: const EdgeInsets.only(right: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: context.cvColors().inputBackground,
              // border: Border.all(color: context.cvColors().blackWhiteA8, width: 0.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 26, left: 16, right: 16),
                  child: Row(
                    children: [
                      const CircleAvatar(radius: 13).intoShimmer(context),
                      const SizedBox(width: 6),
                      const SizedBox(width: 60, height: 14).intoShimmer(context),
                      const Spacer(),
                      const SizedBox(width: 60, height: 14).intoShimmer(context),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 35, 16, 0),
                  child: Row(
                    children: [
                      const SizedBox(width: 120, height: 18).intoShimmer(context),
                      const Spacer(),
                      const SizedBox(width: 30, height: 14).intoShimmer(context),
                    ],
                  ),
                ),
              ],
            ),
          );
        });
  }

  // Widget _buildPageControl() {
  //   return Row(
  //     mainAxisAlignment: MainAxisAlignment.center,
  //     children: List.generate(widget.listData.length, (index) {
  //       return Container(
  //         width: 15.0,
  //         height: 2.0,
  //         margin: const EdgeInsets.only(top: 10),
  //         decoration: BoxDecoration(
  //           borderRadius: BorderRadius.circular(1),
  //           color: _currentIndex == index
  //               ? context.cvColors().textFirst
  //               : context.cvColors().bgStrokeTertiaryLine,
  //         ),
  //       );
  //     }),
  //   );
  // }

  Widget _recommendWidget() {
    List<Widget> items = [];
    for (var i = 0; i < widget.listData.length; i++) {
      items.add(_itemWidget(i));
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 16, left: 16, bottom: 30),
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
      // color: context.cvColors().bgThird,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: context.h9().copyWith(fontSize: 16, color: context.cvColors().textFirst),
          ),
          const SizedBox(height: 8),
          // 左右滚动的横幅图
          SizedBox(
            height: 128,
            child: widget.listData.isEmpty
                ? _getLoadingList()
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    controller: _controller,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemCount: widget.listData.length, // 设置项目的总数
                    itemBuilder: (BuildContext context, int index) {
                      return _itemWidget(index);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _itemWidget(int index) {
    MSXFinanceProductGroup m = widget.listData[index];
    // 产品类别
    final category = MSXJCFinanceCategoryType.fromValue(m.productCollections.firstOrNull?.category);
    MSXFinancialProduct? p = m.productCollections.firstOrNull?.financialProducts.firstOrNull;
    if (p == null) {
      return Container();
    }
    MSXFinancialProduct product = p;
    // 产品类型
    final type = MSXJCFinanceProductType.fromValue(product.productType);

    String categoryText = category?.title(context) ?? "--";
    if (type == MSXJCFinanceProductType.SHARK_FIN) {
      categoryText = context.l10n().finance_sharkfin;
    }
    final typeText = type?.title(context) ?? "--";
    final duration = product.duration;
    // final subValue = duration > 0 ? "$duration${context.l10n().day}" : typeText;
    String subValue;
    if (MSXJCFinanceProductType.DEMAND_SAVING == type) {
      subValue = typeText;
    } else {
      subValue = "$duration${context.l10n().day}";
      if (duration <= 0) {
        subValue = context.l10n().rate_persistent;
      }
    }
    // 年化率
    String yearRate = product.yearRate(onlyMax: true) ?? "";
    String yearRateText = "$yearRate% APY";

    // 币种
    String coinText = product.currency.toUpperCase();
    //! 云算力显示产品名称和收益币种每日份收益
    if (product.isHashRate) {
      coinText = product.getProductName() ?? coinText;
      // 云算力显示每份实际日产量
      final a = product.dailyActualOutput.decimal.toString();
      final b = product.interestCurrency.toUpperCase();
      yearRateText = "$a $b";
    }

    // 状态图片
    // String? tagPath;
    MSXFinanceTagIconType? tagType;

    if (product.isNewbie) {
      tagType = MSXFinanceTagIconType.newbie;
    } else if (product.isVipEnjoy) {
      tagType = MSXFinanceTagIconType.vip_enjoy_left;
    } else if (product.isEnjoy) {
      tagType = MSXFinanceTagIconType.enjoy_left;
    } else if (product.isHot) {
      tagType = MSXFinanceTagIconType.hot;
    }
    // t136560 专属推荐-鲨鱼鳍产品写死hot标签
    // if (product.isSharkFin) {
    //   tagType = MSXFinanceTagIconType.hot;
    // }
    if (widget.isShowStatusIcon == true) {
      if (product.status == MSXJCNewCoinMineType.SUBSCRIBING) {
        tagType = MSXFinanceTagIconType.subscribing;
      } else if (product.status == MSXJCNewCoinMineType.WARMING) {
        tagType = MSXFinanceTagIconType.warming;
      } else if (product.status == MSXJCNewCoinMineType.ONGOING) {
        tagType = MSXFinanceTagIconType.ongoing;
      } else if (product.status == MSXJCNewCoinMineType.CLOSED) {
        tagType = MSXFinanceTagIconType.closed;
      } else if (product.status == MSXJCNewCoinMineType.PENDING) {
        tagType = MSXFinanceTagIconType.pending;
      }
    }
    // if (kDebugMode) {
    //   tagType ??= MSXFinanceTagIconType.enjoy_left;
    // }
    Widget? tagIcon;
    if (tagType != null) {
      tagIcon = MSXFinanceTagIconWidget(type: tagType);
    }

    // logo显示的币种 (云算力用收益币种, 其余为申购币种)
    final logoCoin = product.isHashRate ? product.interestCurrency : product.currency;
    final logoUrl = ref
        .watch(coinConfigListProvider)
        .firstWhereOrNull((e) => e?.currency?.toLowerCase() == logoCoin.toLowerCase())
        ?.logo;

    // 倒计时时间戳
    int? startTime = product.countdownTime;

    return MSXFinanceBannerItemWidget(
      index: index,
      // tagPath: tagPath,
      tagIcon: tagIcon,
      coinPath: logoUrl,
      title: coinText,
      value: categoryText,
      subTitle: yearRateText,
      subValue: subValue,
      isShowInfo: product.isGrading == true || product.isHashRate || product.isSharkFin,
      // timeList: _millisecondsToddHHmmss(product?.workStartTime.toInt()),
      startTime: startTime,
      isHot: tagType == MSXFinanceTagIconType.hot,
      isNew: product.isNewbie,
      onTapInfo: () {
        _showInfoDialog(product);
      },
      onTap: (p0) {
        EasyDebounce.debounce("finance-banner-item", const Duration(milliseconds: 500), () {
          if (product.conditionSwitch == true) {
            _onTapEnjoyProduct(product, m);
            return;
          }
          _onTapProduct(product, m);
        });
      },
    );
  }

  void _onTapEnjoyProduct(MSXFinancialProduct product, MSXFinanceProductGroup group) async {
    final validJson = await MSXFinanceOverviewRepository().checkEligibility(productId: product.id);
    if (validJson == null) {
      return;
    }
    if (MSXEnjoyConditionType.isValidAll(validJson) == false) {
      // ignore: use_build_context_synchronously
      MSXFinanceEnjoyConditionDialog.showDialog(
        context,
        product: product,
        validJson: validJson,
        onTap: (isBuy) {
          if (isBuy) {
            _onTapProduct(product, group);
          }
        },
      );
      return;
    }
    _onTapProduct(product, group);
  }

  void _onTapProduct(MSXFinancialProduct product, MSXFinanceProductGroup group) {
    final category = product.categoryType;
    if (MSXUserInfoManager().isLogin() == false) {
      pushToLogin();
      return;
    }

    // 鲨鱼鳍
    if (product.isSharkFin) {
      context.push(MSXFinanceRouters.financeSharkFinPage);
      return;
    }

    final tips = product.getValidTips(context);
    if (tips != null) {
      XCMToast.warning(tips);
      return;
    }
    final item = MSXJCFinanceProductItem.fromJson(group.toMap());

        if (MSXJCFinanceCategoryType.SAVING == category) {
          // context.push(MSXFinanceRouters.financeSavingPurchasePage);
          Navigator.push(
            context,
            MSXPerformancePageRoute(
              builder: (context) => MSXFinanceSavingsPurchasePage(
                currency: product.currency,
                product: product,
                productList: [product],
              ),
            ),
          );
        }
        if (MSXJCFinanceCategoryType.STAKING == category) {
          if (product.type == MSXJCFinanceProductType.POS_STAKING) {
            final path = MSXFinanceRouters.posStakingDetail(currency: product.currency);
            context.push(path);
          } else if (product.type == MSXJCFinanceProductType.LAUNCH_POOL) {
            final path = MSXFinanceRouters.launchPoolDetail(groupId: product.groupId.toString());
            context.push(path);
          }
        }
        if (MSXJCFinanceCategoryType.HASH_RATE == category) {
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
        }
  }

  void _showInfoDialog(MSXFinancialProduct product) {
    // 云算力提示
    if (product.isHashRate) {
      showBasicDialog(
          context: context,
          title: context.l10n().hint,
          content: context.l10n().finance_daily_income_tips,
          positiveText: context.l10n().i_know);
      return;
    }
    // 鲨鱼鳍提示
    if (product.isSharkFin) {
      _sharkFinApyRangeDialog();
      return;
    }
    String resText = "";
    final currency = product.currency.toUpperCase();
    final levelText = context.l10n().finance_level;
    final apyList = product.apyList ?? [];

    for (var i = 0; i < apyList.length; i++) {
      MSXApyList apy = apyList[i];
      final rate = apy.annualized.decimal.scaleString(digits: 2);
      final start = i == 0 ? "0" : apyList[i - 1].level.decimal.toString();
      final end = apy.level.decimal.toString();

      String title;
      String value = " --> $rate%";
      if (i == 0) {
        title = "$levelText ${i + 1}: 0 - $end $currency";
      } else if (apy.level == -1) {
        title = "$levelText ${i + 1}: > $start $currency";
      } else {
        title = "$levelText ${i + 1}: $start - $end $currency";
      }
      if (resText.isNotEmpty) {
        resText += "\n";
      }
      resText += "$title$value";
    }
    showBasicDialog(
      context: context,
      title: context.l10n().level_income,
      content: resText,
      positiveText: context.l10n().i_know,
    );
  }

  void _sharkFinApyRangeDialog() async {
    final apyRange = await MSXFinanceSharkFinRepository().getApyRange();

    final min = (apyRange?.minApy ?? 0).decimal.scaleString(digits: 2);
    final max = (apyRange?.maxApy ?? 0).decimal.scaleString(digits: 2);
    final apyRangeText = '$min%~$max%';
    if (mounted) {
      showBasicDialog(
        context: context,
        title: context.l10n().hint,
        content: context.l10n().finance_apyRange.format([apyRangeText]),
        positiveText: context.l10n().i_know,
      );
    }
  }
}
