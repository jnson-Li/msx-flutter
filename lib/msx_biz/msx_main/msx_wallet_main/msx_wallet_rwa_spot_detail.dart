import 'package:dartx/dartx.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_config/msx_spot_market_config_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_controller/msx_wallet_rwa_controller.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_new_funding_balance.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_rwa_spot_balance.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 单币种详情只从 RWA 账户中取资产，不能把账户总额或第一条 USDT 当作当前币余额。
MSXRwaSpotAssetRow? msxRwaSpotDetailAsset(
    String currency, Iterable<MSXRwaSpotAssetRow> rows) {
  final key = currency.trim().toLowerCase();
  return rows
      .where((row) => row.currency.trim().toLowerCase() == key)
      .firstOrNull;
}

/// 复用已有 RWA 资产状态与登录清理；外部注入的 Controller 由调用方管理。
class MSXWalletRwaSpotDetail extends StatefulWidget {
  const MSXWalletRwaSpotDetail(
      {super.key, required this.currency, this.controller, this.repository});

  final String currency;
  final MSXWalletRwaController? controller;
  final MSXWalletRepository? repository;

  @override
  State<MSXWalletRwaSpotDetail> createState() => _MSXWalletRwaSpotDetailState();
}

class _MSXWalletRwaSpotDetailState extends State<MSXWalletRwaSpotDetail> {
  late final MSXWalletRepository _repository;
  MSXWalletRwaController? _controller;
  late final String _tag = 'rwa-spot-detail-${identityHashCode(this)}';
  List<MSXSpotTicker24h> _markets = [];
  int _marketRequest = 0;
  bool _marketFailed = false;
  bool _wasVisible = false;
  String get _currency => widget.currency.trim().toLowerCase();
  bool get _valid => RegExp(r'^[a-z0-9][a-z0-9._-]{0,63}$').hasMatch(_currency);

  @override
  void initState() {
    super.initState();
    if (!_valid) return;
    _repository = widget.repository ?? MSXWalletRepository();
    _controller = widget.controller ??
        Get.put(
            MSXWalletRwaController(MSXWalletRwaAccountType.spot,
                repository: _repository),
            tag: _tag);
    _loadMarkets();
  }

  @override
  void dispose() {
    _marketRequest++;
    if (widget.controller == null && _controller != null) {
      Get.delete<MSXWalletRwaController>(tag: _tag);
    }
    super.dispose();
  }

  /// 公共行情与私有余额独立加载，旧请求和已退出页面的结果不再更新界面。
  Future<void> _loadMarkets() async {
    final request = ++_marketRequest;
    try {
      final markets = await _repository.getSpotCoinMarketConfig(_currency,
          product: MSXSpotProduct.rwa);
      if (!mounted || request != _marketRequest) return;
      setState(() {
        _markets = markets;
        _marketFailed = false;
      });
    } catch (error) {
      if (!mounted || request != _marketRequest) return;
      setState(() {
        _markets = [];
        _marketFailed = true;
      });
      logger.w('RWA asset detail markets failed: ${error.runtimeType}');
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_controller!.loadBalance(), _loadMarkets()]);
  }

  String _amount(String? value, int precision, bool visible) {
    if (!visible) return '******';
    return value?.toDecimalString(scale: precision) ?? '--';
  }

  @override
  Widget build(BuildContext context) {
    if (!_valid) {
      return Scaffold(
          appBar: const MSXJCAppBar(),
          body: Center(child: Text(context.l10n().invalid_params)));
    }
    final controller = _controller!;
    return Obx(() {
      final row = msxRwaSpotDetailAsset(_currency, controller.visibleAssets);
      final config = controller.currencies
          .where((item) => item.currency?.toLowerCase() == _currency)
          .firstOrNull;
      final precision = config?.maxPrecision ?? 8;
      final visible = controller.isShowAsset.value;
      final kind = controller.balanceKind.value;
      final title = row?.title ?? _currency.toUpperCase();
      final asset = row?.asset;
      return Scaffold(
        appBar: MSXJCAppBar(title: title),
        body: LifecycleWrapper(
          onLifecycleEvent: (event) {
            if (event != LifecycleEvent.visible) return;
            if (_wasVisible) _refresh();
            _wasVisible = true;
          },
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  // 资产摘要：币种图标、数量及可用/冻结均来自同一条 RWA 资产。
                  Row(children: [
                    SizedBox(
                        width: 32,
                        height: 32,
                        child: row?.logo == null
                            ? SvgPicture.asset(
                                MsximageAsset.assetSvgMsxIconsCoinDefault)
                            : MSXJCNetWorkImage(row!.logo!, isCircle: true)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(
                            row?.fullName.isNotEmpty == true
                                ? row!.fullName
                                : title,
                            style: context.cvColors().textFirst.s16W500)),
                    IconButton(
                        onPressed: controller.changeAssetStatus,
                        icon: Icon(
                            visible ? Icons.visibility : Icons.visibility_off)),
                  ]),
                  const SizedBox(height: 20),
                  Text(context.l10n().wallet_total_asset,
                      style: context.cvColors().textThird.s14W400),
                  Text(_amount(asset?.totalAmount, precision, visible),
                      style: context.cvColors().textFirst.s28W600),
                  Text(
                      '≈ ${_amount(asset?.convertUsdtAmount, 2, visible)} USDT',
                      style: context.cvColors().textThird.s12W400),
                  const SizedBox(height: 20),
                  _line(context, context.l10n().available,
                      _amount(asset?.availableAmount, precision, visible)),
                  _line(context, context.l10n().not_available,
                      _amount(asset?.frozenAmount, precision, visible)),
                  if (asset != null) ...[
                    _line(context, context.l10n().not_avaliable_spot,
                        _amount(asset.trade, precision, visible)),
                    if (asset.costPrice != null)
                      _line(
                          context,
                          context.l10n().on_chain_kline_asset_cost_price,
                          _amount(asset.costPrice, 8, visible)),
                    if (asset.profit != null)
                      _line(context, context.l10n().ct_floating_profit_loss,
                          _amount(asset.profit, 8, visible)),
                  ],
                  if (kind == MSXNewFundingBalanceKind.failed)
                    TextButton(
                        onPressed: _refresh,
                        child: Text(
                            '${context.l10n().wallet_new_funding_load_failed} · ${context.l10n().auth_retry}')),
                  const Divider(height: 32),
                  // 市场卡片只展示 RWA 交易对；详情返回交易时始终携带 RWA 身份。
                  Text(context.l10n().wallet_go_trade,
                      style: context.cvColors().textFirst.s16W500),
                  for (final market in _markets) _marketTile(context, market),
                  if (_marketFailed)
                    TextButton(
                        onPressed: _loadMarkets,
                        child: Text(context.l10n().auth_retry)),
                  const SizedBox(height: 16),
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(context.l10n().spot_all_order),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: kind != MSXNewFundingBalanceKind.success
                          ? null
                          : () => context.push(
                              MSXRouterManifest.spotAllOrdersPage(
                                  bizType: MSXBizType.spot,
                                  product: MSXSpotProduct.rwa))),
                ]),
          ),
        ),
        // RWA 标的没有链上充提契约，不复用普通币种的充提、理财或保险库入口。
        bottomNavigationBar: SafeArea(
            child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: MSXUIConstants.commonPageMarginPro,
              vertical: MSXUIConstants.px_10),
          child: Row(children: [
            if (_currency == 'usdt') ...[
              Expanded(
                  child: MSXGeneralButton(
                label: context.l10n().wallet_transfer_f,
                style: MSXGeneralButtonStyle.secondary,
                expanded: true,
                enabled: kind == MSXNewFundingBalanceKind.success,
                onTap: () => pushToTransfer(
                    from: 'RWA_SPOT', to: 'FUND', currency: 'usdt'),
              )),
              const SizedBox(width: MSXUIConstants.px_12),
            ],
            Expanded(
                child: MSXGeneralButton(
              label: context.l10n().home_trade,
              style: MSXGeneralButtonStyle.primary,
              expanded: true,
              enabled: _markets.isNotEmpty,
              onTap: () => pushToSpotTrade(
                  symbol: _markets.firstOrNull?.symbol, rwa: true),
            )),
          ]),
        )),
      );
    });
  }

  Widget _line(BuildContext context, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: context.cvColors().textThird.s14W400),
          Text(value, style: context.cvColors().textFirst.s14W500),
        ]),
      );

  Widget _marketTile(BuildContext context, MSXSpotTicker24h market) {
    final config = MSXSpotMarketConfigRepository.forProduct(MSXSpotProduct.rwa)
        .peekSpotMarketConfig(symbol: market.symbol ?? '');
    return ListTile(
        contentPadding: EdgeInsets.zero,
        title:
            Text(config?.displayName ?? market.symbol?.toUpperCase() ?? '--'),
        trailing:
            Text(_amount(market.close, config?.pricePrecision ?? 3, true)),
        onTap: () => pushToSpotTrade(symbol: market.symbol, rwa: true));
  }
}
