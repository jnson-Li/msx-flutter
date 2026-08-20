// ignore_for_file: public_member_api_docs, sort_constructors_first
/// 持有仓位的数据
class PositionEntity {
  // 开仓价格
  double price;
  // 浮动盈亏展示标题
  String pnlTitle;
  // 浮动盈亏数量
  String pnl;
  // 持仓大小
  String amount;
  // 是否盈利 亏 ：-1 不亏不盈： 0  盈：1
  int isPositive;

  OrderDirection orderDirection;

  PositionEntity(
      {required this.price,
      required this.pnl,
      required this.pnlTitle,
      required this.amount,
      required this.isPositive,
      required this.orderDirection});
}

class CurrentOrderEntity {
  // 委托订单价格
  double price;
  // 委托订单大小
  String amount;
  // 订单方向 做多还是做空
  OrderDirection orderType;
  // 订单名称
  String orderName;

  CurrentOrderEntity({
    required this.price,
    required this.amount,
    required this.orderType,
    required this.orderName,
  });
}

enum OrderDirection { buy, sell }

class HistoryOrderEntity {
  // 时间
  int time;
  // 订单方向
  OrderDirection orderType;
  HistoryOrderEntity({
    required this.time,
    required this.orderType,
  });
}
