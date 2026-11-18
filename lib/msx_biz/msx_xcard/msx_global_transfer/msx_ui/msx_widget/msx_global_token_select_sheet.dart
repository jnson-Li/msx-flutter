import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_biz/msx_country_code/msx_widget/msx_country_flag_widget.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_controller/msx_global_transfer_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_data/msx_global_transfer_strings.dart';

/// 全球速汇 - 币种选择弹窗
///
/// 严格对齐设计稿 `速汇04币种展开APP.png` 与 Web 端 `GlobalTokenSelect.jsx`：
/// 1. 顶部栏：左侧粗体 "选择代币" 标题，右侧关闭按钮 `×`；
/// 2. 全圆角胶囊搜索框（高度 42，圆角 21，背景 bgSecond），支持中英文与代码模糊检索；
/// 3. 币种卡片列表：每项带圆角 12px 边框（未选中为细灰边框 borderSubtle，选中为深黑/亮白边框 textFirst）；
/// 4. 卡片内部布局：左侧 36x36 圆形国家/币种本地国旗 Logo + 币种名称与简称代码，右侧展示汇率数值与换算关系。
Future<void> showGlobalTokenSelectBottomSheet(
  BuildContext context, {
  VoidCallback? onCurrencySelected,
}) {
  final controller = Get.find<MSXGlobalTransferController>();
  controller.currencySearchKeyword.value = '';

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.cvColors().bgFirst,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => _MSXGlobalTokenSelectSheet(
      controller: controller,
      onCurrencySelected: onCurrencySelected,
    ),
  );
}

class _MSXGlobalTokenSelectSheet extends StatefulWidget {
  final MSXGlobalTransferController controller;
  final VoidCallback? onCurrencySelected;

  const _MSXGlobalTokenSelectSheet({
    required this.controller,
    this.onCurrencySelected,
  });

  @override
  State<_MSXGlobalTokenSelectSheet> createState() =>
      _MSXGlobalTokenSelectSheetState();
}

class _MSXGlobalTokenSelectSheetState
    extends State<_MSXGlobalTokenSelectSheet> {
  final TextEditingController _searchController = TextEditingController();

  /// 超主权或非单一国家法币代码集合（避免误截取前两位展示错误国家旗帜）
  static const Set<String> _supranationalCurrencies = {
    'EUR',
    'XAF',
    'XOF',
    'XCD',
    'XPF',
    'XDR',
    'SDR',
  };

  /// 超主权法币内置圆形 SVG 图标映射（对应 assets/images/currency/ 下的本地矢量图标）
  static const Map<String, String> _supranationalCurrencySvgAssets = {
    'EUR': ImagesCurrencyAsset.assetSvgEur,
    'XAF': ImagesCurrencyAsset.assetSvgXaf,
    'XOF': ImagesCurrencyAsset.assetSvgXof,
  };

  /// 常见法币代码与 ISO 3166-1 alpha-2 国家代码显式映射表（优先使用本地内置国旗资源）
  static const Map<String, String> _currencyToCountryCode = {
    'AUD': 'AU',
    'BDT': 'BD',
    'CAD': 'CA',
    'CNY': 'CN',
    'CNH': 'CN',
    'GBP': 'GB',
    'HKD': 'HK',
    'SGD': 'SG',
    'JPY': 'JP',
    'KRW': 'KR',
    'MNT': 'MN',
    'USD': 'US',
    'INR': 'IN',
    'IDR': 'ID',
    'MYR': 'MY',
    'PHP': 'PH',
    'THB': 'TH',
    'TWD': 'TW',
    'VND': 'VN',
    'NZD': 'NZ',
    'CHF': 'CH',
    'SEK': 'SE',
    'NOK': 'NO',
    'DKK': 'DK',
    'PLN': 'PL',
    'TRY': 'TR',
    'AED': 'AE',
    'SAR': 'SA',
    'BRL': 'BR',
    'MXN': 'MX',
    'ZAR': 'ZA',
  };

  @override
  void initState() {
    super.initState();
    widget.controller.currencySearchKeyword.value = '';
  }

  @override
  void dispose() {
    _searchController.dispose();
    widget.controller.currencySearchKeyword.value = '';
    super.dispose();
  }

  /// 根据服务端币种对象解析对应的国家二字码，避免拼接第三方外部 CDN 国旗地址
  String _resolveCountryShortName(dynamic item, String payoutCurrency) {
    final explicitCountry =
        item['countryCode']?.toString().trim().toUpperCase() ?? '';
    if (explicitCountry.isNotEmpty &&
        !_supranationalCurrencies.contains(explicitCountry) &&
        explicitCountry != 'EU') {
      return explicitCountry;
    }
    final upper = payoutCurrency.trim().toUpperCase();
    if (upper.isEmpty || _supranationalCurrencies.contains(upper)) {
      return '';
    }
    final mapped = _currencyToCountryCode[upper];
    if (mapped != null) {
      return mapped;
    }
    return upper.length >= 2 ? upper.substring(0, 2) : upper;
  }

  /// 解析超主权法币内置圆形 SVG 图标路径（如 EUR -> assets/images/currency/EUR.svg）
  String? _resolveCurrencySvgAsset(String payoutCurrency) {
    final upper = payoutCurrency.trim().toUpperCase();
    if (upper.isEmpty) return null;
    return _supranationalCurrencySvgAssets[upper];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.cvColors();
    final controller = widget.controller;

    // 币种选择半屏弹窗主体：包含标题栏、胶囊搜索输入框与可滚动的币种汇率卡片列表
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 顶部标题栏：左侧展示“选择代币”，右侧展示关闭按钮（对齐 速汇04币种展开APP.png）
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                MSXGlobalTransferStrings.tr(context, 'select_token'),
                style: context.font18().copyWith(
                      fontWeight: MSXFontWeightXT.bold,
                      color: colors.textFirst,
                    ),
              ),
              InkWell(
                key: const Key('token_select_close_btn'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).pop(),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 22,
                    color: colors.textFirst,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // 搜索框区域：全圆角胶囊样式，绑定本地 TextEditingController 并在关闭时释放
          Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: colors.bgSecond,
              borderRadius: BorderRadius.circular(21),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  size: 20,
                  color: colors.textDisable,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    key: const Key('token_select_search_input'),
                    controller: _searchController,
                    onChanged: (val) =>
                        controller.currencySearchKeyword.value = val,
                    style: context.font14().copyWith(color: colors.textFirst),
                    decoration: InputDecoration(
                      hintText:
                          MSXGlobalTransferStrings.tr(context, 'search_token'),
                      hintStyle:
                          context.font14().copyWith(color: colors.textDisable),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 币种列表区域：带圆形本地币种国旗 Logo 与圆角卡片边框，选中项高亮黑白边框
          Expanded(
            child: Obx(() {
              final list = controller.filteredCurrencies;
              if (list.isEmpty) {
                return Center(
                  child: Text(
                    MSXGlobalTransferStrings.tr(context, 'no_records'),
                    style: context.font14().copyWith(color: colors.textDisable),
                  ),
                );
              }

              final langCode =
                  MSXGlobalTransferStrings.getCurrentLanguageCode(context);
              final isZh = langCode.startsWith('zh');

              return ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (itemCtx, index) {
                  final item = list[index];
                  final payoutCurrency =
                      item['payoutCurrency']?.toString() ?? '';
                  final isSelected =
                      controller.selectedCurrency.value?['payoutCurrency'] ==
                          payoutCurrency;
                  final rawRate = item['exchangeRate']?.toString().trim() ?? '';
                  final exchangeRate = rawRate.isNotEmpty ? rawRate : '--';
                  final nameZh = item['currencyNameZh']?.toString() ?? '';
                  final nameEn = item['currencyNameEn']?.toString() ?? '';
                  final displayName = isZh
                      ? (nameZh.isNotEmpty ? nameZh : nameEn)
                      : (nameEn.isNotEmpty ? nameEn : nameZh);
                  final countryShortName =
                      _resolveCountryShortName(item, payoutCurrency);
                  final currencySvgAsset =
                      _resolveCurrencySvgAsset(payoutCurrency);
                  final rawFlagUrl = item['flagUrl']?.toString().trim() ?? '';
                  final flagUrl = rawFlagUrl.isNotEmpty ? rawFlagUrl : null;

                  return Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: Key('token_select_item_$payoutCurrency'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        controller.selectCurrency(item);
                        widget.onCurrencySelected?.call();
                        Navigator.of(context).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? colors.textFirst
                                : colors.borderSubtle,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // 左侧：圆形本地币种国旗 Logo + 币种名称与简称代码（弹性收缩防超长币种名称溢出）
                            Expanded(
                              child: Row(
                                children: [
                                  MSXCountryFlagWidget(
                                    key: Key(
                                      'token_select_logo_$payoutCurrency',
                                    ),
                                    shortName: countryShortName,
                                    flagUrl: flagUrl,
                                    width: 36,
                                    height: 36,
                                    fit: BoxFit.cover,
                                    isCircle: true,
                                    placeholderWidget: currencySvgAsset != null
                                        ? SvgPicture.asset(
                                            currencySvgAsset,
                                            key: Key(
                                              'token_select_currency_svg_$payoutCurrency',
                                            ),
                                            width: 36,
                                            height: 36,
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName.isNotEmpty
                                              ? displayName
                                              : payoutCurrency,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: itemCtx.font16().copyWith(
                                                fontWeight:
                                                    MSXFontWeightXT.w500,
                                                color: colors.textFirst,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          payoutCurrency,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: itemCtx.font12().copyWith(
                                                color: colors.textDisable,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),

                            // 右侧：实时汇率数值与换算参考信息
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  exchangeRate,
                                  style: itemCtx.font16().copyWith(
                                        fontWeight: MSXFontWeightXT.w500,
                                        color: colors.textFirst,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  rawRate.isNotEmpty &&
                                          payoutCurrency.isNotEmpty
                                      ? '1 USD=$exchangeRate $payoutCurrency'
                                      : '--',
                                  style: itemCtx.font12().copyWith(
                                        color: colors.textDisable,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
