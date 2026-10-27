import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_common_export.dart';

///限价单，市价单选择弹窗
void showOrderTypeSelectDialog(
    {required BuildContext context,
    double? top, //距离顶部距离
    double? left,
    double? width,
    String? orderLayout,
    required MSXSpotDoOrderModel orderType,
    required ValueChanged<MSXSpotDoOrderModel> onChanged}) {
  var isLeft = orderLayout == 'left';
  Widget contentWidget;
  if (isLeft) {
    contentWidget = Stack(
      children: [
        Positioned(
          width: width,
          top: top,
          left: left ?? MSXUIConstants.px_20,
          child: MSXSelectOrderTypeDialog(
            onChanged: (value) {
              onChanged.call(value);
            },
            orderType: orderType,
          ),
        )
      ],
    );
  } else {
    contentWidget = Stack(
      children: [
        Positioned(
          width: width,
          top: top,
          right: MSXUIConstants.px_20,
          child: MSXSelectOrderTypeDialog(
            onChanged: (value) {
              onChanged.call(value);
            },
            orderType: orderType,
          ),
        )
      ],
    );
  }
  showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.transparent,
      useSafeArea: false,
      builder: (context) {
        return contentWidget;
      });
}

class MSXSelectOrderTypeDialog extends StatelessWidget {
  const MSXSelectOrderTypeDialog(
      {super.key, required this.onChanged, required this.orderType});

  final ValueChanged<MSXSpotDoOrderModel> onChanged;

  final MSXSpotDoOrderModel orderType;

  @override
  Widget build(BuildContext context) {
    return Container(
      // padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        boxShadow: [
          BoxShadow(
            color: context.cvColors().blackWhiteA8,
            blurRadius: 2, //阴影模糊程度
            spreadRadius: 2, //阴影扩散程度
          )
        ],
        borderRadius: const BorderRadius.all(Radius.circular(6)),
        // borderRadius: const BorderRadius.only(
        //     bottomLeft: Radius.circular(3), bottomRight: Radius.circular(3))
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          getTypeItem(
            context,
            MSXSpotDoOrderModel.limit,
          ),
          getTypeItem(context, MSXSpotDoOrderModel.market),
          // getTypeItem(context, MSXSpotDoOrderModel.profitLoss),
          // getTypeItem(context, MSXSpotDoOrderModel.tracking),
        ],
      ),
    );
  }

  Widget getTypeItem(BuildContext context, MSXSpotDoOrderModel itemOrderType) {
    return InkWell(
      onTap: () {
        onChanged.call(itemOrderType);
        Navigator.of(context).pop();
      },
      child: Container(
        width: double.infinity,
        color: itemOrderType == orderType
            ? context.cvColors().bgCommonQuaternary
            : context.cvColors().bgFirst,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Text(
          itemOrderType.getTypeName(context), // '限价单'  '市价单'
          style: context.font14().copyWith(
              color: itemOrderType == orderType
                  ? context.cvColors().textFirst
                  : context.cvColors().textSecond,
              fontWeight: MSXFontWeightXT.medium),
        ),
      ),
    );
  }
}

enum MSXSpotDoOrderModel {
  limit(0), //现价单
  market(1), //市价单
  profitLoss(2), //止盈止损
  tracking(3); //跟踪委托

  final int value;

  const MSXSpotDoOrderModel(this.value);

  static MSXSpotDoOrderModel? fromInt(int value) => MSXSpotDoOrderModel.values
      .firstOrNullWhere((element) => element.value == value);

  static MSXSpotDoOrderModel? fromString(String value) {
    switch (value) {
      case 'LIMIT':
        return limit;
      case 'MARKET':
        return market;
      case 'ENTRUST_PROFIT':
        return profitLoss;
      case 'ENTRUST_TRACK':
        return tracking;
    }
    return null;
  }

  //获取标题头
  String getTypeName(BuildContext context) {
    switch (this) {
      case MSXSpotDoOrderModel.limit:
        return context.l10n().limit_order;
      case MSXSpotDoOrderModel.market:
        return context.l10n().market_order;
      case MSXSpotDoOrderModel.profitLoss:
        return context.l10n().futures_tp_sl;
      case MSXSpotDoOrderModel.tracking:
        return context.l10n().futures_tracking;
    }
  }
  //埋点名称
  String getEventTypeName() {
    switch (this) {
      case MSXSpotDoOrderModel.limit:
        return '限价';
      case MSXSpotDoOrderModel.market:
        return '市价';
      case MSXSpotDoOrderModel.profitLoss:
        return '止盈止损';
      case MSXSpotDoOrderModel.tracking:
        return '跟踪委托';
    }
  }

  //获取提示文案
  String getCopyWriting(BuildContext context) {
    switch (this) {
      case MSXSpotDoOrderModel.limit:
        return context.l10n().limit_order_note;
      case MSXSpotDoOrderModel.market:
        return context.l10n().market_order_note;
      case MSXSpotDoOrderModel.profitLoss:
        return context.l10n().profit_loss_order_note;
      case MSXSpotDoOrderModel.tracking:
        return context.l10n().futures_tracking_tips;
    }
  }
}

/// 链上下单类型
enum MSXOnChainOrderType {
  market(1); //市价单

  final int value;

  const MSXOnChainOrderType(this.value);

  static MSXOnChainOrderType? fromInt(int value) => MSXOnChainOrderType.values
      .firstOrNullWhere((element) => element.value == value);

  static MSXOnChainOrderType? fromString(String value) {
    switch (value) {
      case 'MARKET':
        return market;
    }
    return null;
  }

  //获取标题头
  String getTypeName(BuildContext context) {
    switch (this) {
      case MSXOnChainOrderType.market:
        return context.l10n().market_order;
    }
  }

  //获取提示文案
  String getCopyWriting(BuildContext context) {
    switch (this) {
      case MSXOnChainOrderType.market:
        return context.l10n().market_order_note;
    }
  }
}
