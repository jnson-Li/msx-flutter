import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_p2p/msx_model/msx_business_equities_level_model.dart';

/// 商家权益弹框
void showSelectBusinessEquitiesDialog(BuildContext context,
    {MSXBusinessEquitiesLevelModel? currentBusinessLevelModel,
    List<MSXBusinessEquitiesLevelModel>? businessLevelList, // 商家权益等级列表
    ValueChanged<MSXBusinessEquitiesLevelModel>? onCompleted,
    bool? isUpgrade,
    String? bondNumber}) {
  showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXP2pSelectedBusinessEquitesDialog(
            businessLevelList: businessLevelList,
            currentBusinessLevelModel: currentBusinessLevelModel,
            onCompleted: onCompleted,
            isUpgrade: isUpgrade,
            bondNumber: bondNumber);
      });
}

class MSXP2pSelectedBusinessEquitesDialog extends StatefulWidget {
  const MSXP2pSelectedBusinessEquitesDialog(
      {super.key,
      this.currentBusinessLevelModel,
      this.businessLevelList,
      this.onCompleted,
      this.isUpgrade,
      this.bondNumber});

  final MSXBusinessEquitiesLevelModel? currentBusinessLevelModel;
  final List<MSXBusinessEquitiesLevelModel>? businessLevelList;
  final ValueChanged<MSXBusinessEquitiesLevelModel>? onCompleted;

  /// 是否是升级
  final bool? isUpgrade;

  /// 商家保证金
  final String? bondNumber;

  @override
  State<MSXP2pSelectedBusinessEquitesDialog> createState() =>
      MSX_P2pSelectedBusinessEquitesDialogState();
}

class MSX_P2pSelectedBusinessEquitesDialogState
    extends State<MSXP2pSelectedBusinessEquitesDialog> {
  /// 选中的index
  int? _selectIndex;

  List<MSXBusinessEquitiesLevelModel> filterbusinessLevelList = [];

  @override
  void initState() {
    super.initState();
    if (widget.isUpgrade ?? false) {
      final list = widget.businessLevelList?.filter((e) {
        return (e.level ?? 0) > (widget.currentBusinessLevelModel?.level ?? 0);
      }).toList();
      filterbusinessLevelList = list ?? [];
      int filterIndex = filterbusinessLevelList.indexWhere((element) =>
          element.level == (widget.currentBusinessLevelModel?.level ?? 0) + 1);
      _selectIndex = filterIndex;
    } else {
      filterbusinessLevelList = widget.businessLevelList ?? [];
      int filterIndex = filterbusinessLevelList.indexWhere((element) =>
          element.level == widget.currentBusinessLevelModel?.level);
      if (filterIndex == -1) {
        filterIndex = 0;
      }
      _selectIndex = filterIndex;
    }
  }

  @override
  Widget build(BuildContext context) {
    var screenHeight = MediaQuery.of(context).size.height;
    return SafeArea(
      bottom: false,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          MSXCommonDialogHeaderWidget(
            title: (widget.isUpgrade ?? false)
                ? context.l10n().c2c_upgrade_merchant_level
                : context.l10n().c2c_select_certified_merchant_level,
          ),
          SizedBox(
            height: 16,
          ),
          SingleChildScrollView(
            padding: EdgeInsets.zero,
            child: Container(
                child: ListView.builder(
                    itemBuilder: _itemContent,
                    itemCount: filterbusinessLevelList.length,
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    physics: BouncingScrollPhysics()),
                padding: EdgeInsets.symmetric(
                  horizontal: MSXUIConstants.commonPageMargin,
                ),
                constraints: BoxConstraints(
                  maxHeight: screenHeight * 2 / 3, // 设置最大高度
                )),
          ),
          SizedBox(
            height: 16,
          ),
          _buildRowItem(),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: MSXCommonButton(
              context.l10n().confirm,
              enable: _selectIndex != null,
              onTap: () {
                final model = filterbusinessLevelList[_selectIndex ?? 0];
                if (widget.isUpgrade ?? false) {
                  showBasicDialog(
                    context: context,
                    title: context.l10n().c2c_upgrade_sure,
                    contentIsCenter: true,
                    content: context.l10n().c2c_upgrade_content.format(
                        ['${model.levelType?.title(context)}', getPaidAmount]),
                    negativeText: context.l10n().cancel,
                    positiveText: context.l10n().jc_sure,
                    positiveOnPressed: () {
                      widget.onCompleted?.call(model);
                      context.pop();
                    },
                  );
                } else {
                  widget.onCompleted?.call(model);
                  context.pop();
                }
              },
            ),
          ),
          SizedBox(
            height: 30,
          )
        ],
      ),
    );
  }

  Widget _itemContent(BuildContext context, int index) {
    final levelModel = filterbusinessLevelList[index];
    return InkWell(
      onTap: () {
        setState(() {
          _selectIndex = index;
        });
      },
      child: Stack(children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          margin: EdgeInsets.only(top: 12),
          decoration: BoxDecoration(
            color: context.cvColors().bgCommonQuaternary,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: index == _selectIndex
                    ? context.cvColors().textFirst
                    : Colors.transparent,
                width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SvgPicture.asset(
                    context.asset(levelModel.levelType?.icon() ?? '',
                        noDark: true),
                    width: 20,
                    height: 20,
                  ),
                  SizedBox(
                    width: 8,
                  ),
                  Text(
                    levelModel.levelType?.title(context) ?? '',
                    style: context.font16().copyWith(
                        fontWeight: FontWeight.w500,
                        color: context.cvColors().textFirst),
                  ),
                ],
              ),
              SizedBox(
                height: 20,
              ),
              Row(
                children: [
                  Text(
                    context.l10n().c2c_daily_sales_quota,
                    style: context.font14().copyWith(
                        fontWeight: FontWeight.w400,
                        color: context.cvColors().textSecond),
                  ),
                  Spacer(),
                  Text(
                    '${levelModel.dailySellAmount.toString().toDecimalString()} USDT',
                    style: context.font14().copyWith(
                        fontWeight: FontWeight.w500,
                        color: context.cvColors().textFirst),
                  ),
                ],
              ),
              SizedBox(
                height: 12,
              ),
              Row(
                children: [
                  Text(
                    context.l10n().c2c_daily_purchase_quota,
                    style: context.font14().copyWith(
                        fontWeight: FontWeight.w400,
                        color: context.cvColors().textSecond),
                  ),
                  Spacer(),
                  Text(
                    '${levelModel.dailyBuyAmount.toString().toDecimalString()} USDT',
                    style: context.font14().copyWith(
                        fontWeight: FontWeight.w500,
                        color: context.cvColors().textFirst),
                  ),
                ],
              ),
              SizedBox(
                height: 12,
              ),
              Row(
                children: [
                  Text(
                    context.l10n().futures_margin,
                    style: context.font14().copyWith(
                        fontWeight: FontWeight.w400,
                        color: context.cvColors().textSecond),
                  ),
                  Spacer(),
                  Text(
                    '${levelModel.bondQuantity.toString().toDecimalString()} USDT',
                    style: context.font14().copyWith(
                        fontWeight: FontWeight.w500,
                        color: context.cvColors().textFirst),
                  ),
                ],
              ),
            ],
          ),
        ),
        Visibility(
          visible: index == _selectIndex,
          child: Positioned(
              bottom: 0,
              right: 0,
              child: ClipRRect(
                borderRadius:
                    BorderRadius.only(bottomRight: Radius.circular(12)),
                child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxFuturesFutureBonusSelected,
                      noDark: false),
                  width: 28,
                  height: 28,
                ),
              )),
        )
      ]),
    );
  }

  /// 获取补缴保证金金额
  String get getPaidAmount {
    if (filterbusinessLevelList.isNotEmpty) {
      var bondQuantity =
          filterbusinessLevelList[_selectIndex ?? 0].bondQuantity;
      return ((bondQuantity?.decimal ?? Decimal.zero) -
                  (widget.bondNumber?.decimal ?? Decimal.zero))
              .toString()
              .toDecimalString() ??
          '';
    } else {
      return '';
    }
  }

  Widget _buildRowItem() {
    return Visibility(
      visible: widget.isUpgrade ?? false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Row(
          children: [
            Text(
              context.l10n().c2c_deposit_required,
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w400,
                  color: context.cvColors().textSecond),
            ),
            Spacer(),
            Text(
              '${getPaidAmount} USDT',
              style: context.font14().copyWith(
                  fontWeight: FontWeight.w500,
                  color: context.cvColors().textFirst),
            ),
          ],
        ),
      ),
    );
  }
}
