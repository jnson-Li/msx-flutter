import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_widgets/msx_image.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_model/msx_pay_asset_overview_model.dart';

typedef SelectedCurrencyCallBack = Function(dynamic model);

void msxPayShowSelectedCurrency(BuildContext context, List<MSXPayAssetItemModel> assets,
    MSXPayAssetItemModel? currentAsset, Function(MSXPayAssetItemModel)? callBack) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      return _content(context, assets, currentAsset, callBack);
    },
  );
}

Widget _content(BuildContext context, List<MSXPayAssetItemModel> assets,
    MSXPayAssetItemModel? currentAsset, Function(MSXPayAssetItemModel)? callBack) {
  return Stack(children: [
    GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => Navigator.pop(context),
      child: Container(),
    ),
    DraggableScrollableSheet(
      initialChildSize: 0.4,
      minChildSize: 0.3,
      maxChildSize: 0.9,
      builder: (_, controller) {
        return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Container(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                decoration: BoxDecoration(
                  color: context.cvColors().bgFirst,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const SizedBox(
                    height: 6.0,
                  ),
                  SizedBox(
                    height: 3.0,
                    width: 31,
                    child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                    ),
                  ),
                  const SizedBox(
                    height: 3.0,
                  ),
                  const SizedBox(
                    height: 14,
                  ),
                  // 标题
                  Align(
                      child: Text(
                        context.l10n().msx_pay_select_currency,
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 26 / 18,
                            color: context.cvColors().textFirst),
                      ),
                      alignment: AlignmentDirectional.centerStart),
                  const SizedBox(
                    height: 12,
                  ),
                  SingleChildScrollView(
                    controller: controller, // 让它能滚动
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: assets.map((asset) {
                        return InkWell(
                            onTap: () {
                              currentAsset = asset;
                              callBack?.call(asset);
                            },
                            child: _buildSelectedCurrencyCell(context, asset, currentAsset));
                      }).toList(),
                    ),
                  ),
                ])));
      },
    )
  ]);
}

Widget _buildSelectedCurrencyCell(
    BuildContext context, MSXPayAssetItemModel asset, MSXPayAssetItemModel? currentAsset) {
  return SizedBox(
    height: 62,
    child: Row(
      children: [
        // 左侧图标
        Center(
          child: SizedBox(
            child: MSXJCNetWorkImage(asset.currencyConfig?.logo ?? ''),
            width: 32,
            height: 32,
          ),
        ),
        const SizedBox(width: 12),
        // 中间标题和副标题
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${asset.currencyConfig?.displayName?.toUpperCase() ?? ''}',
                style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${asset.currencyConfig?.fullName ?? ''}',
                style: context.font12().copyWith(
                      color: context.cvColors().textThird,
                    ),
              ),
            ],
          ),
        ),
        if (currentAsset?.currency == asset.currency)
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxJupayCurrencySelectedCircle,
            width: 20,
            height: 20,
            colorFilter: ColorFilter.mode(
              context.cvColors().textFirst,
              BlendMode.srcIn,
            ),
          )
      ],
    ),
  );
}

void msxPayShowUseCurrencyToPay(BuildContext context, List<MSXPayAssetItemModel> assets,
    Function(MSXPayAssetItemModel)? callBack) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    barrierColor: context.cvColors().toastBackground,
    backgroundColor: Colors.transparent,
    useSafeArea: false,
    builder: (context) {
      return _PayContent(context, assets, callBack);
    },
  );
}

Widget _PayContent(BuildContext context, List<MSXPayAssetItemModel> assets,
    Function(MSXPayAssetItemModel)? callBack) {
  return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
          padding: const EdgeInsets.fromLTRB(
              MSXUIConstants.commonPageMarginPro, 0, MSXUIConstants.commonPageMarginPro, 10),
          decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(
              height: 6.0,
            ),
            Center(
              child: SizedBox(
                height: 3.0,
                width: 31,
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxInvitationInviteRecommendLine),
                ),
              ),
            ),
            const SizedBox(
              height: 3.0,
            ),
            const SizedBox(
              height: 14,
            ),
            // 标题
            Text(
              context.l10n().msx_pay_select_currency,
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  height: 26 / 18,
                  color: context.cvColors().textFirst),
            ),
            const SizedBox(
              height: 12,
            ),
            SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: assets.map((asset) {
                  return InkWell(
                      onTap: () {
                        callBack?.call(asset);
                      },
                      child: _buildPayCurrencyCell(context, asset));
                }).toList(),
              ),
            ),
            // const SizedBox(height: 16),
            // Platform.isIOS
            //     ? const SizedBox(height: 20)
            //     : const SizedBox(height: 0),
          ])));
}

Widget _buildPayCurrencyCell(BuildContext context, MSXPayAssetItemModel asset) {
  return SizedBox(
    height: 62,
    child: Row(
      children: [
        // 左侧图标
        Center(
          child: SizedBox(
            child: MSXJCNetWorkImage(asset.currencyConfig?.logo ?? ''),
            width: 28,
            height: 28,
          ),
        ),
        const SizedBox(width: 12),

        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${asset.currencyConfig?.displayName?.toUpperCase() ?? ''}',
                style: context.font14().copyWith(
                      fontWeight: MSXFontWeightXT.medium,
                      color: context.cvColors().textFirst,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${asset.currencyConfig?.fullName ?? ''}',
                style: context.font12().copyWith(
                      color: context.cvColors().textThird,
                    ),
              ),
            ],
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '≈${asset.priceInfo?.eqPrice ?? '0.0'} ${asset.priceInfo?.convert ?? ''}',
              style: context.font14().copyWith(
                    fontWeight: MSXFontWeightXT.medium,
                    color: context.cvColors().textFirst,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              '${context.l10n().msx_pay_fund}: ${asset.availableAmount ?? '0.0'} ${asset.currency ?? ''}',
              style: context.font12().copyWith(
                    color: context.cvColors().textThird,
                  ),
            ),
          ],
        ),
      ],
    ),
  );
}
