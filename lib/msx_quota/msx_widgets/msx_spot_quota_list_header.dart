import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';

import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/generated/jc_assets.dart';

///行情列表头部
class MSXSpotQuotaListHeader extends StatefulWidget {
  const MSXSpotQuotaListHeader(
      {super.key, required this.sortTypeCallback, this.isPopup = false});

  final ValueChanged<MSXQuotaSortTypeEnum> sortTypeCallback;

  final bool isPopup;

  @override
  State<MSXSpotQuotaListHeader> createState() => MSXSpotQuotaListHeaderState();
}

class MSXSpotQuotaListHeaderState extends State<MSXSpotQuotaListHeader> {
  var quotaST = MSXQuotaSortTypeEnum.none;

  @override
  Widget build(BuildContext context) {
    return widget.isPopup ? _obtainPopupBody() : _obtainBody();
  }

  Widget _obtainBody() {
    return Padding(
      padding:
          EdgeInsets.fromLTRB(MSXUIConstants.px_20, 10, MSXUIConstants.px_20, 10),
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              _obtainTabItem(context, name: context.l10n().symbol, type: 0), //交易对
              const SizedBox(
                width: 4,
              ),
              _obtainTabItem(context,
                  name: '/ ${context.l10n().spot_entrust_amount_title}',
                  type: 1), // 成交额
            ],
          ),
          Expanded(child: Container()),
          Align(
            alignment: Alignment.centerRight,
            child: _obtainTabItem(context,
                name: context.l10n().last_price, type: 2), // 最新价
          ),
          const SizedBox(
            width: 30,
          ),
          SizedBox(
            width: 80,
            child: Align(
              alignment: Alignment.centerRight,
              child: _obtainTabItem(context,
                  name: context.l10n().futures_sliderSortViewChange,
                  type: 3,
                  hasExpand: true), // 涨跌幅
            ),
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
        height: 16,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            hasExpand
                ? Expanded(
                    child: Text(
                    name ?? '',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    textAlign: TextAlign.end,
                    style: context.font12().copyWith(
                        height: 1,
                        fontSize: 11,
                        color: context.cvColors().textSecond),
                  ))
                : Text(
                    name ?? '',
                    style: context.font12().copyWith(
                        height: 1,
                        color: context.cvColors().textSecond),
                  ),
            const SizedBox(
              width: 2,
            ),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 2),
      child: Row(
        children: [
          Expanded(
              child:
              _obtainTabItem(context, name: context.l10n().symbol, type: 0)),
          Row(
            children: [
              _obtainTabItem(context, name: context.l10n().last_price, type: 2),
              Text(
                ' / ',
                style: context.h4().copyWith(
                    color: context.cvColors().textSecond),
              ),
              _obtainTabItem(context,
                  name: context.l10n().futures_sliderSortViewChange, type: 3)
            ],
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
