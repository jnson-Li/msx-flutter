import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';

import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_quota_constants.dart';

///行情列表头部
class MSXSpotQuotaListHeader extends StatefulWidget {
  const MSXSpotQuotaListHeader(
      {super.key, required this.sortTypeCallback, this.isPopup = false});

  final ValueChanged<MSXQuotaSortTypeEnum> sortTypeCallback;

  final bool isPopup;

  @override
  State<MSXSpotQuotaListHeader> createState() => MSX_JuSpotQuotaListHeaderState();
}

class MSX_JuSpotQuotaListHeaderState extends State<MSXSpotQuotaListHeader> {
  var quotaST = MSXQuotaSortTypeEnum.none;

  @override
  Widget build(BuildContext context) {
    return widget.isPopup ? _obtainPopupBody() : _obtainBody();
  }

  Widget _obtainBody() {
    return Container(
      height: 36,
      color: context.cvColors().bgFirst,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Container(
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Flexible(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: MSXQuotaConstants.sortTitleH),
                        _obtainTabItem(
                          context,
                          name: context.l10n().qutoa_symbol_name,
                          type: 0,
                        ),
                      ],
                    ),
                  ), //交易对
                  const SizedBox(width: 2),
                  Text('/', style: context.cvColors().textThird.s12W400),
                  const SizedBox(width: 2),
                  Flexible(
                    child: _obtainTabItem(
                      context,
                      name: '${context.l10n().qutoa_vol_name}',
                      type: 1,
                    ),
                  ), // 成交额
                ],
              ),
            ),
          ),
          SizedBox(width: 25),
          Container(
            constraints: BoxConstraints(maxWidth: 90),
            alignment: Alignment.centerRight,
            child: _obtainTabItem(
              context,
              name: context.l10n().last_price,
              type: 2,
            ), // 最新价
          ),
          SizedBox(width: 30),
          Container(
            constraints: BoxConstraints(maxWidth: 80),
            alignment: Alignment.centerRight,
            child: _obtainTabItem(
              context,
              name: context.l10n().futures_sliderSortViewChange,
              type: 3,
              hasExpand: true,
            ), // 涨跌幅
          ),
        ],
      ),
    );
  }

  Widget _obtainTabItem(
    BuildContext context, {
    String? name,
    bool hasExpand = false,
    required int type, //0:交易对，1:成交额，2:最新价，3:涨跌幅
  }) {
    var imgPath = sortIcon(type, quotaST);
    return InkWell(
      onTap: () {
        switch (type) {
          case 0:
            setState(() {
              if (quotaST != MSXQuotaSortTypeEnum.nameUp &&
                  quotaST != MSXQuotaSortTypeEnum.nameDown) {
                quotaST = MSXQuotaSortTypeEnum.nameUp;
              } else if (quotaST == MSXQuotaSortTypeEnum.nameUp) {
                quotaST = MSXQuotaSortTypeEnum.nameDown;
              } else {
                quotaST = MSXQuotaSortTypeEnum.none;
              }
            });
            break;
          case 1:
            setState(() {
              if (quotaST != MSXQuotaSortTypeEnum.volUp &&
                  quotaST != MSXQuotaSortTypeEnum.volDown) {
                quotaST = MSXQuotaSortTypeEnum.volUp;
              } else if (quotaST == MSXQuotaSortTypeEnum.volUp) {
                quotaST = MSXQuotaSortTypeEnum.volDown;
              } else {
                quotaST = MSXQuotaSortTypeEnum.none;
              }
            });
            break;
          case 2:
            setState(() {
              if (quotaST != MSXQuotaSortTypeEnum.lastUp &&
                  quotaST != MSXQuotaSortTypeEnum.lastDown) {
                quotaST = MSXQuotaSortTypeEnum.lastUp;
              } else if (quotaST == MSXQuotaSortTypeEnum.lastUp) {
                quotaST = MSXQuotaSortTypeEnum.lastDown;
              } else {
                quotaST = MSXQuotaSortTypeEnum.none;
              }
            });
            break;
          case 3:
            setState(() {
              if (quotaST != MSXQuotaSortTypeEnum.crUp &&
                  quotaST != MSXQuotaSortTypeEnum.crDown) {
                quotaST = MSXQuotaSortTypeEnum.crUp;
              } else if (quotaST == MSXQuotaSortTypeEnum.crUp) {
                quotaST = MSXQuotaSortTypeEnum.crDown;
              } else {
                quotaST = MSXQuotaSortTypeEnum.none;
              }
            });
            break;
        }
        widget.sortTypeCallback.call(quotaST);
      },
      child: Container(
        height: 32,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                name ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.cvColors().textThird.s12W400,
              ),
            ),
            const SizedBox(width: 2),
            Container(
              child: SvgPicture.asset(
                context.asset(imgPath),
                width: 6,
                height: 16,
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _obtainPopupBody() {
    return Container(
      height: 36,
      color: context.cvColors().bgFirst,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          Expanded(
            child: Container(
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Flexible(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: MSXQuotaConstants.sortTitleH),
                        _obtainTabItem(
                          context,
                          name: context.l10n().qutoa_symbol_name,
                          type: 0,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text('/', style: context.cvColors().textThird.s12W400),
                  const SizedBox(width: 2),
                  Flexible(
                    child: _obtainTabItem(
                      context,
                      name: '${context.l10n().qutoa_vol_name}',
                      type: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 25),
          Expanded(
            child: Container(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SizedBox(height: MSXQuotaConstants.sortTitleH),
                        _obtainTabItem(
                          context,
                          name: context.l10n().last_price,
                          type: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text('/', style: context.cvColors().textThird.s12W400),
                  const SizedBox(width: 2),
                  Flexible(
                    child: _obtainTabItem(
                      context,
                      name: context.l10n().futures_sliderSortViewChange,
                      type: 3,
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }


  // 返回当前排序类型的图标
  String sortIcon(int type, MSXQuotaSortTypeEnum sortType) {
    String imgPath = MsximageAsset.assetSvgMsxQuotaIndexSort;
    if ((sortType == MSXQuotaSortTypeEnum.nameDown && type == 0) ||
        (sortType == MSXQuotaSortTypeEnum.volDown && type == 1) ||
        (sortType == MSXQuotaSortTypeEnum.lastDown && type == 2) ||
        (sortType == MSXQuotaSortTypeEnum.crDown && type == 3)) {
      imgPath = MsximageAsset.assetSvgMsxQuotaIndexDescending;
    } else if ((sortType == MSXQuotaSortTypeEnum.nameUp && type == 0) ||
        (sortType == MSXQuotaSortTypeEnum.volUp && type == 1) ||
        (sortType == MSXQuotaSortTypeEnum.lastUp && type == 2) ||
        (sortType == MSXQuotaSortTypeEnum.crUp && type == 3)) {
      imgPath = MsximageAsset.assetSvgMsxQuotaIndexAscending;
    }
    return imgPath;
  }
}
