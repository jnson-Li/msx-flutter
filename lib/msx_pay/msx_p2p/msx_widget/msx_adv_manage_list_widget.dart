import 'package:auto_size_text/auto_size_text.dart';
import 'package:dartx/dartx.dart';
import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';
import 'package:msx/msx_apis/msx_config/msx_p2p_market_config_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:r_dotted_line_border/r_dotted_line_border.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';

class MSXAdvManageListWidgetModel {
  String? id;

  /// 交易类型 0、卖 1、买
  int? types;

  int? status;

  /// 市场
  String? market;

  /// 法币符号
  String? symbol;

  /// 实际可以交易的数量(减去手续费)
  String? amount;

  /// 最小交易数量
  num? minTradeAmount;

  /// 最大交易数量
  num? maxTradeAmount;

  /// 价格
  num? price;

  /// 广告分享Code
  String? shareCode;

  /// 支付方式（仅payName，icon 有值）
  List<MSXP2pPayMethodModel>? pays;

  MSXAdvManageListWidgetModel({
    this.id,
    this.types,
    this.status,
    this.market,
    this.symbol,
    this.amount,
    this.minTradeAmount,
    this.maxTradeAmount,
    this.price,
    this.shareCode,
    this.pays,
  });

  MSXAdvManageListWidgetModel.fromModel(MSXAdvModel model) {
    id = model.id;
    types = model.types;
    status = model.status;
    market = model.market;
    symbol = model.symbol;
    amount = model.amount;
    minTradeAmount = model.minTradeAmount;
    maxTradeAmount = model.maxTradeAmount;
    price = model.price;
    shareCode = model.shareCode;
    pays = model.pays;
  }
}

class MSXAdvManageListWidget extends StatefulWidget {
  MSXAdvManageListWidget({
    super.key,
    required this.model,
    this.p2pUserInfoModel,
    this.onEdit,
    this.onList,
    this.onCancel,
    this.onShare,
  });

  final MSXAdvManageListWidgetModel model;

  /// p2p用户信息
  MSXP2pUserInfoModel? p2pUserInfoModel;

  /// 编辑
  final VoidCallback? onEdit;

  /// 分享
  final VoidCallback? onShare;

  /// 上架
  final VoidCallback? onList;

  /// 下架
  final VoidCallback? onCancel;

  @override
  State<MSXAdvManageListWidget> createState() => MSX_AdvManageListWidgetState();
}

class MSX_AdvManageListWidgetState extends State<MSXAdvManageListWidget> {
  /// 购买/出售
  String get title {
    return widget.model.types == 0
        ? context.l10n().asset_seed_sell
        : context.l10n().asset_seed_buy;
  }

  /// 已购买/出售额度
  String get alreadAmount {
    return widget.model.types == 0
        ? '${widget.p2pUserInfoModel?.merchant?.sellAmount ?? ''}USDT'
        : '${widget.p2pUserInfoModel?.merchant?.buyAmount ?? ''}USDT';
  }

  /// 每日购买/出售额度
  String get dailyAmount {
    return widget.model.types == 0
        ? '${widget.p2pUserInfoModel?.merchant?.dailySellAmount ?? ''}USDT'
        : '${widget.p2pUserInfoModel?.merchant?.dailyBuyAmount ?? ''}USDT';
  }

  @override
  Widget build(BuildContext context) {
    String status;
    switch (widget.model.status) {
      case 1:
        status = context.l10n().otc_issue_status_1;
        break;
      case 2:
        status = context.l10n().otc_issue_status_2;
        break;
      case 4:
        status = context.l10n().otc_issue_status_3;
        break;
      case 0:
      case 3:
      default:
        status = context.l10n().otc_issue_status_0;
        break;
    }
    final config = MSXP2pMarketConfigRepository()
        .getP2pMarketConfig(market: widget.model.market ?? '');
    final currencyConfig = MSXCurrencyConfigRepository()
        .getCurrencyConfig(currency: config?.symbol ?? '');
    final displayName =
        currencyConfig?.displayName ?? config?.symbol?.toUpperCase() ?? '';
    final coinDecimal = config?.coinDecimal;
    final priceDecimal = config?.priceDecimal;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              color: context.cvColors().bgStrokePrimaryLine, width: 0.5),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: context.font14().copyWith(
                            color: widget.model.types == 0
                                ? context.cvColors().red
                                : context.cvColors().green),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        displayName,
                        style: context
                            .font14()
                            .copyWith(color: context.cvColors().textFirst),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        '${widget.model.symbol ?? ''}',
                        style: context.font14().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: MSXUIConstants.fontWeight500),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${widget.model.price?.toDecimalString(scale: priceDecimal ?? 4) ?? '--'}',
                        style: context.font21(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${context.l10n().count}',
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().textSecond),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${widget.model.amount?.toDecimalString(scale: coinDecimal ?? 4) ?? '--'} $displayName',
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().textFirst),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${context.l10n().otc_limit_amount}',
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().textSecond),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${widget.model.minTradeAmount?.toDecimalString(scale: coinDecimal ?? 4) ?? '--'} ~ ${widget.model.maxTradeAmount?.toDecimalString(scale: coinDecimal ?? 4) ?? '--'} $displayName',
                        style: context
                            .font12()
                            .copyWith(color: context.cvColors().textFirst),
                      ),
                    ],
                  ),
                ],
              ),
              _buildStatusText(status)
            ],
          ),
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: _paysWidgets(context),
                ),
                Wrap(
                  spacing: 8,
                  children: _actionWidgets(context),
                ),
              ])
        ],
      ),
    );
  }

  Widget _buildStatusText(String status) {
    /// 已隐藏状态
    if (widget.model.status == 4) {
      return InkWell(
        onTap: () {
          showBasicDialog(
              context: context,
              contentIsCenter: true,
              title: context.l10n().tips,
              content: context.l10n().otc_issue_status_3_tips.format([
                title,
                alreadAmount,
                widget.p2pUserInfoModel?.simple?.levelType?.title(context) ??
                    '',
                title,
                dailyAmount
              ]),
              positiveText: context.l10n().i_know);
        },
        child: Container(
          decoration: BoxDecoration(
            border: RDottedLineBorder(
              dottedLength: 3,
              dottedSpace: 2,
              bottom: BorderSide(
                color: context.cvColors().textSecond,
              ),
            ),
          ),
          child: Text(
            status,
            style: context
                .font12()
                .copyWith(color: context.cvColors().textSecond),
          ),
        ),
      );
    } else {
      return Text(
        status,
        style:
            context.font12().copyWith(color: context.cvColors().textSecond),
      );
    }
  }

  List<Widget> _paysWidgets(BuildContext context) {
    final pays = widget.model.pays;
    return pays
            ?.mapNotNull((element) => element.icon)
            .map((e) => SizedBox(
                  width: 16,
                  height: 16,
                  child: MSXJCNetWorkImage(e),
                ))
            .toList() ??
        [];
  }

  /* status 状态
  OFF(0, "已下架"),
  已上架
  ON(1, "已上架"),
  停止接单
  STOP_RECEIVE(2, "停止接单")
  系统自动下架
  AUTO_OFF(3, "系统自动下架"),
  AUTO_HIDE(4, "已隐藏"),
  */

  List<Widget> _actionWidgets(BuildContext context) {
    List<Widget> list;
    switch (widget.model.status) {
      case 1:
        list = [
          _delistWidget(context),
        ];
        break;
      case 2:
        list = [
          _listWidget(context),
          _delistWidget(context),
        ];
        break;
      case 4:
        list = [
          _delistWidget(context),
        ];
        break;
      case 0:
      case 3:
      default:
        list = [
          _editWidget(context),
          _listWidget(context),
        ];
        break;
    }
    if (widget.model.shareCode.isNotNullOrBlank) {
      list.add(_actionWidget(
        context,
        title: context.l10n().c2c_ad_share,
        onTap: widget.onShare,
      ));
    }
    return list;
  }

  // 编辑
  Widget _editWidget(BuildContext context) {
    return _actionWidget(
      context,
      title: context.l10n().jc_edit,
      onTap: widget.onEdit,
    );
  }

  // 上架
  Widget _listWidget(BuildContext context) {
    return _actionWidget(
      context,
      title: context.l10n().otc_issue_buttom_2,
      onTap: widget.onList,
    );
  }

  // 下架
  Widget _delistWidget(BuildContext context) {
    return _actionWidget(
      context,
      title: context.l10n().otc_issue_buttom_1,
      onTap: widget.onCancel,
    );
  }

  Widget _actionWidget(BuildContext context,
      {required String title, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(16),
        ),
        child: AutoSizeText(
          title,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              context.font11().copyWith(color: context.cvColors().textFirst),
        ),
      ),
    );
  }
}

class MSXAdvManageListShimmerWidget extends StatelessWidget {
  const MSXAdvManageListShimmerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
              color: context.cvColors().bgStrokePrimaryLine, width: 0.5),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 80, height: 16).intoShimmer(context),
              const SizedBox(width: 40, height: 14).intoShimmer(context),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(width: 100, height: 11).intoShimmer(context),
                  const SizedBox(height: 6),
                  const SizedBox(width: 100, height: 11).intoShimmer(context),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const SizedBox(width: 30, height: 11).intoShimmer(context),
                  const SizedBox(height: 3),
                  const SizedBox(width: 60, height: 18).intoShimmer(context),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(width: 120, height: 30).intoShimmer(context),
              const SizedBox(width: 80, height: 30).intoShimmer(context),
            ],
          ),
        ],
      ),
    );
  }
}
