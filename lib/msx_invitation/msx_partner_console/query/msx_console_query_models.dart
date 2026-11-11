import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';

/// 可查询的用户（选择 UID、上级合伙人等浮层的选项），包含当前合伙人自己。
class MSXQueryUser {
  const MSXQueryUser({
    required this.uid,
    required this.nickname,
    this.isSelf = false,
  });

  final String uid;
  final String nickname;

  /// 用户树根节点，即当前合伙人自己
  final bool isSelf;

  /// 与 Web 一致：有名称时为「UID(名称)」，没有名称只展示 UID
  String get display {
    final name = nickname.trim();
    return name.isEmpty ? uid : '$uid($name)';
  }
}

/// 合约持仓。数量 [contracts]、[closable]、[totalPosition] 为后端原始「张」数，
/// 展示时不做面值换算；价格、价值、保证金和盈亏为 USDT 原始十进制字符串。
class MSXPositionRow {
  const MSXPositionRow({
    required this.uid,
    required this.symbol,
    required this.isLong,
    required this.contracts,
    required this.entryPrice,
    required this.markPrice,
    required this.unrealizedPnl,
    required this.leverage,
    this.isCross = true,
    this.closable = '0',
    this.value = '0',
    this.margin = '0',
    this.totalPosition = '0',
    this.liquidationPrice = '0',
    this.bankruptcyPrice = '0',
    this.realizedPnl = '0',
    this.pnl = '0',
    this.updatedAt,
  });

  final String uid;
  final String symbol;
  final bool isLong;
  final String contracts;
  final String entryPrice;
  final String markPrice;
  final String unrealizedPnl;
  final int leverage;

  /// 全仓为 true，逐仓为 false
  final bool isCross;

  /// 可平量（张）
  final String closable;
  final String value;
  final String margin;
  final String totalPosition;
  final String liquidationPrice;
  final String bankruptcyPrice;
  final String realizedPnl;
  final String pnl;
  final DateTime? updatedAt;
}

/// 充提操作类型。
enum MSXTransferType { deposit, withdraw }

extension MSXTransferTypeX on MSXTransferType {
  String label(Lt l10n) => this == MSXTransferType.deposit
      ? l10n.partner_console_deposit
      : l10n.partner_console_withdraw;
}

/// 一条充提记录，数量为原始十进制字符串。
class MSXTransferRow {
  const MSXTransferRow({
    required this.uid,
    required this.nickname,
    required this.type,
    required this.coin,
    required this.amount,
    required this.time,
    this.opType,
    this.userType = '',
  });

  final String uid;
  final String nickname;
  final MSXTransferType type;
  final String coin;
  final String amount;
  final DateTime time;

  /// 接口操作类型：0 充值、1 提现、2 买入、3 卖出、4 转入、5 转出、6 JuPay 卖币；缺失时为空
  final int? opType;

  /// 用户类型，接口下发的本地化描述 roleDesc
  final String userType;
}

/// 充提操作类型的展示文案，与 Web 端「操作类型」「类型」两列一致。
class MSXTransferLabels {
  MSXTransferLabels._();

  /// 接口 opType 全部取值，顺序与 Web operateList 一致，用于筛选「操作类型」
  static const opTypes = [0, 1, 2, 3, 4, 5, 6];

  /// 「操作类型」列：充值 / 提现 / 买入 / 卖出 / 转入 / 转出 / JuPay 卖币
  static String operation(Lt l10n, MSXTransferRow row) =>
      operationOf(l10n, row.opType) ?? row.type.label(l10n);

  /// opType 对应的操作类型文案，未知取值返回 null
  static String? operationOf(Lt l10n, int? opType) {
    switch (opType) {
      case 0:
        return l10n.partner_console_deposit;
      case 1:
        return l10n.partner_console_withdraw;
      case 2:
        return l10n.partner_console_op_buy;
      case 3:
        return l10n.partner_console_op_sell;
      case 4:
        return l10n.partner_console_op_transfer_in;
      case 5:
        return l10n.partner_console_op_transfer_out;
      case 6:
        return l10n.partner_console_op_jupay_sell;
      default:
        return null;
    }
  }

  /// 「类型」列：链上充值 / 链上提币 / OTC 买币 / OTC 卖币 / 内部转账充值 / 内部转账提币
  static String category(Lt l10n, MSXTransferRow row) {
    switch (row.opType) {
      case 0:
        return l10n.partner_console_cash_type_onchain_deposit;
      case 1:
        return l10n.partner_console_cash_type_onchain_withdraw;
      case 2:
        return l10n.partner_console_cash_type_otc_buy;
      case 3:
        return l10n.partner_console_cash_type_otc_sell;
      case 4:
        return l10n.partner_console_cash_type_internal_deposit;
      case 5:
      case 6:
        return l10n.partner_console_cash_type_internal_withdraw;
      default:
        return '--';
    }
  }
}

/// 充提汇总（USDT）。
class MSXTransferSummary {
  const MSXTransferSummary({required this.deposit, required this.withdraw});

  final String deposit;
  final String withdraw;
}

/// 用户类型。
enum MSXQueryUserType { directClient, partner }

extension MSXQueryUserTypeX on MSXQueryUserType {
  String label(Lt l10n) => this == MSXQueryUserType.partner
      ? l10n.partner_console_role_partner
      : l10n.partner_console_role_direct_client;
}

/// 一行资产，金额均为 USDT 原始十进制字符串。
class MSXAssetRow {
  const MSXAssetRow({
    required this.uid,
    required this.nickname,
    required this.total,
    required this.spot,
    required this.futures,
    required this.userType,
    required this.parentPartner,
    this.wealth = '0',
    this.userTypeLabel = '',
  });

  final String uid;
  final String nickname;
  final String total;
  final String spot;
  final String futures;
  final MSXQueryUserType userType;
  final String parentPartner;

  /// 理财账户（USDT）
  final String wealth;

  /// 接口下发的用户类型描述 roleLevelDesc；为空时按 [userType] 展示
  final String userTypeLabel;
}

/// 订单所属市场。
enum MSXOrderMarket { contract, spot }

/// 交易类型：合约为开多 / 开空 / 平多 / 平空，现货为买入 / 卖出。
enum MSXOrderSide { openLong, openShort, closeLong, closeShort, buy, sell }

extension MSXOrderSideX on MSXOrderSide {
  String label(Lt l10n) {
    switch (this) {
      case MSXOrderSide.openLong:
        return l10n.partner_console_open_long;
      case MSXOrderSide.openShort:
        return l10n.partner_console_open_short;
      case MSXOrderSide.closeLong:
        return l10n.partner_console_close_long;
      case MSXOrderSide.closeShort:
        return l10n.partner_console_close_short;
      case MSXOrderSide.buy:
        return l10n.partner_console_buy;
      case MSXOrderSide.sell:
        return l10n.partner_console_sell;
    }
  }

  static List<MSXOrderSide> of(MSXOrderMarket market) =>
      market == MSXOrderMarket.contract
          ? const [
              MSXOrderSide.openLong,
              MSXOrderSide.openShort,
              MSXOrderSide.closeLong,
              MSXOrderSide.closeShort,
            ]
          : const [MSXOrderSide.buy, MSXOrderSide.sell];
}

/// 一条成交订单。合约 [quantity] 为原始「张」数，现货为币数量。
class MSXOrderRow {
  const MSXOrderRow({
    required this.orderId,
    required this.tradeId,
    required this.symbol,
    required this.side,
    required this.price,
    required this.quantity,
    required this.time,
    required this.uid,
    this.feeCoin = '',
    this.fee = '0',
    this.rebate = '0',
    this.isRisk = false,
  });

  final String orderId;
  final String tradeId;
  final String symbol;
  final MSXOrderSide side;
  final String price;
  final String quantity;
  final DateTime time;
  final String uid;
  final String feeCoin;
  final String fee;

  /// 合约订单的返佣金额（USDT）
  final String rebate;

  /// 命中风控策略被取消返佣，返佣展示为 0 并附说明
  final bool isRisk;
}

/// 充提筛选。
class MSXTransferFilter {
  const MSXTransferFilter({
    this.keyword = '',
    this.uid = '',
    this.nickname = '',
    this.opType,
    this.range = const MSXConsoleDateRange.all(),
  });

  /// 筛选条关键词，同时匹配 UID 和昵称
  final String keyword;
  final String uid;
  final String nickname;

  /// 接口 opType 原值（见 [MSXTransferLabels.opTypes]），为空表示全部
  final int? opType;
  final MSXConsoleDateRange range;

  MSXTransferFilter copyWith({
    String? keyword,
    String? uid,
    String? nickname,
    int? Function()? opType,
    MSXConsoleDateRange? range,
  }) {
    return MSXTransferFilter(
      keyword: keyword ?? this.keyword,
      uid: uid ?? this.uid,
      nickname: nickname ?? this.nickname,
      opType: opType == null ? this.opType : opType(),
      range: range ?? this.range,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXTransferFilter &&
      other.keyword == keyword &&
      other.uid == uid &&
      other.nickname == nickname &&
      other.opType == opType &&
      other.range == range;

  @override
  int get hashCode => Object.hash(keyword, uid, nickname, opType, range);
}

/// 资产筛选。
class MSXAssetFilter {
  const MSXAssetFilter({
    this.keyword = '',
    this.uid = '',
    this.nickname = '',
    this.parentUid,
    this.userType,
  });

  final String keyword;
  final String uid;
  final String nickname;
  final String? parentUid;
  final MSXQueryUserType? userType;

  MSXAssetFilter copyWith({
    String? keyword,
    String? uid,
    String? nickname,
    String? Function()? parentUid,
    MSXQueryUserType? Function()? userType,
  }) {
    return MSXAssetFilter(
      keyword: keyword ?? this.keyword,
      uid: uid ?? this.uid,
      nickname: nickname ?? this.nickname,
      parentUid: parentUid == null ? this.parentUid : parentUid(),
      userType: userType == null ? this.userType : userType(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXAssetFilter &&
      other.keyword == keyword &&
      other.uid == uid &&
      other.nickname == nickname &&
      other.parentUid == parentUid &&
      other.userType == userType;

  @override
  int get hashCode => Object.hash(keyword, uid, nickname, parentUid, userType);
}

/// 订单筛选。
class MSXOrderFilter {
  const MSXOrderFilter({
    this.keyword = '',
    this.side,
    this.symbol,
    this.range = const MSXConsoleDateRange.all(),
  });

  /// UID 或合伙人名称
  final String keyword;
  final MSXOrderSide? side;
  final String? symbol;
  final MSXConsoleDateRange range;

  MSXOrderFilter copyWith({
    String? keyword,
    MSXOrderSide? Function()? side,
    String? Function()? symbol,
    MSXConsoleDateRange? range,
  }) {
    return MSXOrderFilter(
      keyword: keyword ?? this.keyword,
      side: side == null ? this.side : side(),
      symbol: symbol == null ? this.symbol : symbol(),
      range: range ?? this.range,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is MSXOrderFilter &&
      other.keyword == keyword &&
      other.side == side &&
      other.symbol == symbol &&
      other.range == range;

  @override
  int get hashCode => Object.hash(keyword, side, symbol, range);
}
