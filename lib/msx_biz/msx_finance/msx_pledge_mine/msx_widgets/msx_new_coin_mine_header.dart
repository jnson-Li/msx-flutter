import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_common.dart';
import 'package:msx/msx_biz/msx_finance/msx_pledge_mine/msx_uis/msx_new_coin_mine_type.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCNewCoinMineHeaderModel {
  //
  String? url;

  //
  MSXJCSiteType? siteType;

  MSXJCNewCoinMineHeaderModel({
    this.url,
    this.siteType,
  });
}

class MSXJCNewCoinMineHeader extends ConsumerStatefulWidget {
  const MSXJCNewCoinMineHeader({
    super.key,
    this.iconPath,
    required this.items,
    required this.priceText,
    required this.interestCurrency,
    required this.financeProductStatus,
    this.isLeadingStyle = false,
  });

  // 价格: 4.868990 USDT
  final String priceText;

  //
  final String? iconPath;

  //
  final String interestCurrency;

  //
  final List<MSXJCNewCoinMineHeaderModel> items;

  // 产品状态
  final MSXJCNewCoinMineType financeProductStatus;

  final bool isLeadingStyle;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCNewCoinMineHeaderState();
  }
}

class MSX_JCNewCoinMineHeaderState extends ConsumerState<MSXJCNewCoinMineHeader> {
  @override
  Widget build(BuildContext context) {
    return _structureWidget();
  }

  Widget _structureWidget() {

    if (widget.isLeadingStyle) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              const SizedBox(height: 10),
              Positioned(
                top: 0,
                left: -16,
                child: MSXJCNewCoinMineTypeView(
                  isLeadingStyle: widget.isLeadingStyle,
                  financeProductStatus: widget.financeProductStatus,
                ),
              )
            ],
          ),
          const SizedBox(height: 25),
          _titleWidget(),
        ],
      );
    } else {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          _titleWidget(),
          Positioned(
            top: -16,
            right: -16,
            child: MSXJCNewCoinMineTypeView(
              isLeadingStyle: widget.isLeadingStyle,
              financeProductStatus: widget.financeProductStatus,
            ),
          ),
        ],
      );
    }
  }

  Widget _titleWidget() {
    List<Widget> rowchildren = [];
    final Color bgColor = MSXAppInfoManager().appInfo?.themeMode == "dark" ? const Color(0XFF2f2f32) : const Color(0XFFE0E0E0);
    for (var index = 0; index < widget.items.length; index++) {
      MSXJCNewCoinMineHeaderModel model = widget.items[index];
      rowchildren.add(InkWell(
        onTap: () {
          pushToWebView(url: model.url);
        },
        child: iconTitleWidget(
          context: context,
          title: model.siteType?.title(context) ?? "",
          path: model.siteType?.icon ?? "",
          left: index == 0 ? 0 : 16,
          bgColor: context.cvColors().bgSecond,
        ),
      ));
    }
    return SizedBox(
        width: double.infinity,
        // height: 36,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                margin: const EdgeInsets.only(right: 7),
                decoration: BoxDecoration(
                  color: context.cvColors().main,
                  borderRadius: BorderRadius.circular(36),
                ),
                child: MSXJCNetWorkImage(
                  widget.iconPath ?? "",
                  isCircle: true,
                  fit: BoxFit.fill,
                  // placeholderWidget: SvgPicture.asset(
                  //   context.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
                  // )
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.only(top: 2, bottom: 2),
                    child: Text(widget.interestCurrency,
                        textAlign: TextAlign.center,
                        style: context.font16().copyWith(
                              color: context.cvColors().textFirst,
                              fontWeight: FontWeight.w700,
                              height: 1.5,
                            ),
                        strutStyle: const StrutStyle(
                          forceStrutHeight: true,
                        )),
                  ),
                  const SizedBox(
                    height: 0,
                  ),
                  Container(
                    padding: const EdgeInsets.only(bottom: 2),
                    alignment: Alignment.bottomLeft,
                    child: RichText(
                      text: TextSpan(
                        text: "${context.l10n().price} ",
                        style: context.font12().copyWith(
                              color: context.cvColors().textSecond,
                              fontWeight: FontWeight.w400,
                              height: 1,
                            ),
                        children: <TextSpan>[
                          TextSpan(
                              text: widget.priceText,
                              style: context.font12().copyWith(
                                    color: context.cvColors().textFirst,
                                    fontWeight: FontWeight.w400,
                                    height: 1,
                                  )),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          rowchildren.length > 0
              ? const SizedBox(
                  height: 12,
                )
              : const SizedBox(
                  height: 0,
                ),
          rowchildren.length > 0
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: rowchildren)
              : Container(),
        ]));
  }
}
