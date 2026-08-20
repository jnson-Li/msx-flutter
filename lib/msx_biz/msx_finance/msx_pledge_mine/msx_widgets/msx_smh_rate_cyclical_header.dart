import 'package:dartx/dartx_io.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_models/msx_finance_product_model.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_widgets/msx_new_coin_mine_header.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_routers_host.dart';

import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';

class MSXJCSmhRateCyclicalHeader extends ConsumerStatefulWidget {
  const MSXJCSmhRateCyclicalHeader({
    super.key,
    required this.productsItem,
    required this.productPrice,
  });

  //
  final MSXJCFinancialProductsItem? productsItem;
  //
  final String? productPrice;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCSmhRateCyclicalHeaderState();
  }
}

class MSX_JCSmhRateCyclicalHeaderState extends ConsumerState<MSXJCSmhRateCyclicalHeader> {
  //
  MSXJCFinancialProductsItem? get _productsItem {
    return widget.productsItem;
  }
  //
  MSXJCFinanceProductType? get _productType {
    return MSXJCFinanceProductType.fromValue(widget.productsItem?.productType) ?? MSXJCFinanceProductType.HASH_RATE;
  }
  //
  final List<MSXJCNewCoinMineHeaderModel> _headerItems = [];

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    _initBuildData();
    return _buildContextWidget();
  }

  void _initBuildData() {
    if (_productsItem == null ||
        _productsItem?.id == null) {
      return;
    }
    //
    _headerItems.clear();
    if (_productsItem!.officialSite!.isNotNullOrEmpty) {
      _headerItems.add(
        MSXJCNewCoinMineHeaderModel(
            siteType: MSXJCSiteType.officialSite,
            url: _productsItem?.officialSite ?? ""
        ),
      );
    }
    if (_productsItem!.regulationSite!.isNotNullOrEmpty) {
      _headerItems.add(
        MSXJCNewCoinMineHeaderModel(
            siteType: MSXJCSiteType.regulationSite,
            url: _productsItem?.regulationSite ?? ""
        ),
      );
    }

    setState(() {
    });
  }

  Widget _buildContextWidget() {
    return Column(
        children: [
          _topImageView(),
          _webUrlView(),
          _detailTextView(),
        ],
    );
  }

  Widget _topImageView() {
    final height = ((kJCScreenUtil.screenWidth - 16 * 2) * 82) / 343;
    late String imagePath = "";
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      imagePath = "assets/finance/smh_banner.png";
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      imagePath = "assets/finance/kas_banner.png";
    }
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: context.cvColors().bgInputBoxBg,
        borderRadius: BorderRadius.circular(8),
      ),
      margin: const EdgeInsets.only(top: 8),
      child: Image.asset(
          imagePath,
          width: double.infinity,
          height: height
      ),
    );
  }

  Widget _webUrlView() {
    List<Widget> rowchildren = [];
    for (var index = 0; index < _headerItems.length; index++) {
      MSXJCNewCoinMineHeaderModel model = _headerItems[index];
      rowchildren.add(InkWell(
        onTap: () {
          pushToWebView(url: model.url);
        },
        child: iconTitleWidget(
          context: context,
          title: model.siteType?.title(context) ?? "",
          path: model.siteType?.icon ?? "",
          left: index == 0 ? 0 : 16,
          bgColor: context.cvColors().bgButtonGray,
          padding: const EdgeInsets.only(left: 4, right: 4, top: 2, bottom: 2),
        ),
      ));
    }
    rowchildren.add(
      const Expanded(child: SizedBox()),
    );

    final interestCurrency = widget.productsItem?.interestCurrency?.toUpperCase() ?? "";
    String title = "$interestCurrency \$${widget.productPrice ?? "\$0.00"}";
    // 每份日收益
    rowchildren.add(
      Container(
        padding: const EdgeInsets.only(left: 10, right: 10, top: 4, bottom: 4),
        decoration: BoxDecoration(
          color: context.cvColors().mainA10,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
            title,
            style: context.h4().copyWith(
              color: context.cvColors().main,
              fontWeight: FontWeight.w500,
              height: 1,
            ),
            strutStyle: const StrutStyle(
              forceStrutHeight: true,
            )
        ),
      ),
    );
    return Container(
      margin: const EdgeInsets.only(top: 8),
      child: Row(
        children: rowchildren,
      ),
    );
  }

  Widget _detailTextView() {
    String detailText = "";
    if (_productType == MSXJCFinanceProductType.RATE_CYCLICAL) {
      detailText = context.l10n().smh_detail;
    } else if (_productType == MSXJCFinanceProductType.RATE_PERSISTENT) {
      detailText = context.l10n().kas_detail;
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
          detailText,
          textAlign: TextAlign.left,
          style: context.h4().copyWith(
            color: context.cvColors().textFirst,
            fontWeight: MSXAppInfoManager().languageIsChinese() ? FontWeight.w500 : FontWeight.w400,
            height: 1,
          ),
          strutStyle: const StrutStyle(
            forceStrutHeight: true,
          )
      ),
    );
  }

}
