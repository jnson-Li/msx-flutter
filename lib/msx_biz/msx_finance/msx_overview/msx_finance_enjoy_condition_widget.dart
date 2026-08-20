import 'package:dartx/dartx_io.dart';

import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_biz/msx_finance/msx_repository/msx_finance_product_model.dart';
import 'package:msx/generated/jc_assets.dart';

enum MSXEnjoyConditionType {
  // 注册时间
  REGISTRATION_TIME,
  // KYC等级
  KYC,
  // VIP等级
  VIP,
  // 净入金
  NET_DEPOSIT,
  // 现货交易量
  SPOT_TRADING,
  // 合约交易量
  FUTURE_TRADING,
  // 账户总资产
  TOTAL_BALANCE,
  ;

  // 是否满足条件
  bool? isValid(Map<String, dynamic>? json) {
    final key = name;
    final res = json?[key] as bool?;
    return res;
  }

  // 是否满足所有条件
  static bool isValidAll(Map<String, dynamic>? json) {
    // bool res = MSXEnjoyConditionType.values.every((e) {
    //   return e.isValid(json) == true;
    // });
    final list = json?.values ?? [];
    bool res = list.every((json) {
      return json == true;
    });
    return res;
  }

  // 刷新接口判断是否满足所有条件
  // static Future<bool> fetchValidAll(int pid) async {
  //   final json = await MSXFinanceOverviewRepository().checkEligibility(productId: pid);
  //   return MSXEnjoyConditionType.isValidAll(json);
  // }

  // 条件标题
  String getTitle(BuildContext context) {
    switch (this) {
      case MSXEnjoyConditionType.REGISTRATION_TIME:
        return context.l10n().reg_time;
      case MSXEnjoyConditionType.KYC:
        return context.l10n().finance_kyc_level;
      case MSXEnjoyConditionType.VIP:
        return context.l10n().finance_vip_level;
      case MSXEnjoyConditionType.NET_DEPOSIT:
        return context.l10n().finance_net_deposit;
      case MSXEnjoyConditionType.SPOT_TRADING:
        return context.l10n().finance_spot_volume;
      case MSXEnjoyConditionType.FUTURE_TRADING:
        return context.l10n().finance_futures_volume;
      case MSXEnjoyConditionType.TOTAL_BALANCE:
        return context.l10n().finance_account_total_asset;
    }
  }

  // 点击info图标提示内容
  String getInfoTips(BuildContext context) {
    switch (this) {
      case MSXEnjoyConditionType.NET_DEPOSIT: return context.l10n().finance_net_deposit_tips;
      case MSXEnjoyConditionType.SPOT_TRADING: return context.l10n().finance_spot_volume_tips;
      case MSXEnjoyConditionType.FUTURE_TRADING: return context.l10n().finance_futures_volume_tips;
      default: return "";
    }
  }

  // 条件
  String getValueText(
    BuildContext context, {
    required int key,
    required String value,
  }) {
    final day30 = context.l10n().finance_near_days.format(["$key"]);
    String res = "";
    switch (this) {
      case MSXEnjoyConditionType.REGISTRATION_TIME:
        final day = context.l10n().day;
        res = "<= $value $day";
        break;
      case MSXEnjoyConditionType.KYC:
        res = context.l10n().finance_pass_vip_level.format([value]);
        break;
      case MSXEnjoyConditionType.VIP:
        res = '>= $value';
        break;
      case MSXEnjoyConditionType.NET_DEPOSIT:
        res = '>= $value USD ($day30)';
        break;
      case MSXEnjoyConditionType.SPOT_TRADING:
        res = '>= $value USD ($day30)';
        break;
      case MSXEnjoyConditionType.FUTURE_TRADING:
        res = '>= $value USD ($day30)';
        break;
      case MSXEnjoyConditionType.TOTAL_BALANCE:
        res = '>= $value USD';
        break;
    }
    return res;
  }
}

/// 弹窗: 尊享定期理财条件
class MSXFinanceEnjoyConditionDialog extends ConsumerStatefulWidget {
  const MSXFinanceEnjoyConditionDialog({
    super.key,
    required this.product,
    required this.validJson,
    required this.onTap,
  });
  final MSXFinancialProduct product;
  // 是否满足条件的接口数据
  final Map<String, dynamic> validJson;
  final Function(bool isBuy) onTap;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceEnjoyConditionDialogState();

  static void showDialog(
    BuildContext context, {
    required MSXFinancialProduct product,
    required Map<String, dynamic> validJson,
    required Function(bool isBuy) onTap,
  }) {
    showModalBottomSheet(
        isScrollControlled: true,
        isDismissible: true,
        useSafeArea: false,
        enableDrag: true,
        context: context,
        barrierColor: context.cvColors().toastBackground,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return MSXFinanceEnjoyConditionDialog(product: product, validJson: validJson, onTap: onTap);
        });
  }
}

class MSX_FinanceEnjoyConditionDialogState extends ConsumerState<MSXFinanceEnjoyConditionDialog> {
  final double _rowHeight = 45;
  // 能否申购
  // bool _isCanBuy = false;

  void _onTapInfoIcon(MSXEnjoyConditionType type) {
    if (type.getInfoTips(context).isNullOrEmpty) {
      return;
    }
    showBasicDialog(
      context: context,
      title: context.l10n().hint,
      content: type.getInfoTips(context),
      positiveText: context.l10n().ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    // _isCanBuy = MSXEnjoyConditionType.isValidAll(widget.validJson);
    return Container(
      constraints: const BoxConstraints(minHeight: 100),
      padding: EdgeInsets.fromLTRB(16, 20, 16, 20.0 + MSXJCScreenUtil.get().bottomBarHeight),
      decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(15))),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                  child: Text(
                context.l10n().finance_enjoy_time_saving,
                style: TextStyle(
                    fontSize: 17, fontWeight: FontWeight.w600, color: context.cvColors().textFirst),
              )),
              InkWell(
                onTap: () {
                  Navigator.of(context).pop();
                  widget.onTap(false);
                },
                child: Image.asset(width: 20, height: 20, context.asset(MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
              )
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(context.l10n().finance_enjoy_time_saving_dialog_desc, style: context.h4()),
          ),
          const SizedBox(height: 14),
          _tableHeader(),
          _tableWidget(),
          _bottomButtonWidget(),
        ],
      ),
    );
  }

  // 表头
  Table _tableHeader() {
    final textStyle = context.h5().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.mediumCompact,
        );
    final side = BorderSide(color: context.cvColors().bgStrokeTertiaryLine, width: 1);
    return Table(
      columnWidths: const {
        1: FixedColumnWidth(90),
      },
      border: TableBorder(top: side, left: side, right: side, verticalInside: side),
      children: [
        TableRow(
          children: [
            _tableCell(Center(child: Text(context.l10n().finance_condition, style: textStyle))),
            _tableCell(Center(child: Text(context.l10n().finance_isvalid_enjoy, style: textStyle))),
          ],
        )
      ],
    );
  }

  Table _tableWidget() {
    final conditions = widget.product.conditions ?? [];
    const allTypes = MSXEnjoyConditionType.values;

    List<TableRow> children = [];
    // children = List.generate(allTypes.length, (index) {
    //   MSXEnjoyConditionType type = allTypes[index];
    //   final title = type.getTitle(context);
    //   String? value = conditions.firstOrNullWhere((e) => e.name == type.name)?.value;
    //   final conditionText = type.getValueText(context, value: value ?? '');
    //   final isValid = type.isValid(widget.validJson);
    //   return _tableRow(index, title, conditionText, isValid);
    // });
    // 只展示接口给的条件
    for (var i = 0; i < conditions.length; i++) {
      final m = conditions[i];
      final type = allTypes.firstOrNullWhere((e) => e.name == m.name);
      if (type == null) {
        continue;
      }
      final title = type.getTitle(context);
      final conditionText = type.getValueText(context, key: m.key, value: m.value);
      final isValid = type.isValid(widget.validJson);
      // children.add(_tableRow(i, title, conditionText, isValid));
      children.add(_tableRow(
        index: i,
        type: type,
        title: title,
        value: conditionText,
        isValid: isValid,
      ));
    }

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(0.7),
        2: FixedColumnWidth(90),
      },
      border: TableBorder.all(color: context.cvColors().bgStrokeTertiaryLine),
      children: children,
    );
  }

  TableRow _tableRow({
    required int index,
    required MSXEnjoyConditionType type,
    required String title,
    required String value,
    bool? isValid,
  }) {
    final textStyle = context.h5().copyWith(
          color: context.cvColors().textFirst,
          fontWeight: MSXFontWeightXT.mediumCompact,
        );
    final validIcon = isValid == true ? MsximageAsset.assetSvgMsxFinanceEnjoyValid : MsximageAsset.assetSvgMsxFinanceEnjoyInvalid;
    return TableRow(
      decoration: BoxDecoration(
        color: index % 2 == 0 ? context.cvColors().bgInputBoxBg : null,
      ),
      children: [
        _tableCell(
          Row(
            children: [
              Flexible(child: Text(title, style: textStyle)),
              if (type.getInfoTips(context).isNotEmpty) _infoIconWidget(type: type),
            ],
          ),
        ),
        _tableCell(Text(value, style: textStyle)),
        _tableCell(Center(
          child: isValid == null ? Container() : SvgPicture.asset(validIcon),
        )),
      ],
    );
  }

  TableCell _tableCell(Widget child) {
    return TableCell(
      verticalAlignment: TableCellVerticalAlignment.middle,
      child: Container(
          constraints: BoxConstraints(minHeight: _rowHeight),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          alignment: Alignment.centerLeft,
          child: child),
    );
  }

  Widget _infoIconWidget({required MSXEnjoyConditionType type}) {
    return InkWell(
      onTap: () => _onTapInfoIcon(type),
      child: Container(
        margin: const EdgeInsets.only(left: 2),
        child: getSvgPicture(
          context: context,
          imagePath: MsximageAsset.assetSvgMsxFinanceInfo,
          size: 14,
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
          // Expanded(
          //   child: InkWell(
          //     onTap: () {
          //       if (Navigator.of(context).canPop()) {
          //         Navigator.of(context).pop();
          //       }
          //       widget.onTap(false);
          //     },
          //     child: Container(
          //       alignment: Alignment.center,
          //       decoration:
          //           BoxDecoration(color: context.cvColors().bgButtonGray, borderRadius: BorderRadius.circular(5)),
          //       child: Text(context.l10n().cancel, style: context.h2().copyWith(fontWeight: FontWeight.w600)),
          //     ),
          //   ),
          // ),
          // const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              onTap: () {
                // if (_isCanBuy != true) {
                //   return;
                // }
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
                // widget.onTap(true);
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // color: _isCanBuy ? context.cvColors().main : context.cvColors().mainA40,
                  color: context.cvColors().main,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  // context.l10n().finance_subscribe,
                  context.l10n().jc_i_know,
                  style: context
                      .h2()
                      .copyWith(fontWeight: FontWeight.w600, color: context.cvColors().white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
