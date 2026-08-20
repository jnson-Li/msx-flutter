import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_market_config_service.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_market_data_model.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_finance/msx_index.dart';

import 'package:msx/msx_apis/msx_config/msx_currency_config_repository.dart';

/// Savings (理财) 卡片
class MSXHomeSavingsCard extends StatefulWidget {
  const MSXHomeSavingsCard({super.key});

  @override
  State<MSXHomeSavingsCard> createState() => MSX_HomeSavingsCardState();
}

class MSX_HomeSavingsCardState extends State<MSXHomeSavingsCard> {
  // 标记是否已经加载过数据
  bool _hasLoadedData = false;

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MSXHomeMarketConfigService>(
      builder: (configService) {
        // 检查服务是否已初始化
        if (!Get.isRegistered<MSXHomeMarketConfigService>()) {
          Get.put<MSXHomeMarketConfigService>(MSXHomeMarketConfigService(), permanent: true);
        }

        return Obx(() {
          final financial = configService.financialData;
          final isLoading = configService.isLoading.value;

          // 如果正在加载且从未加载过数据，显示骨架占位
          if (isLoading && !_hasLoadedData) {
            return _buildSkeletonPlaceholder(context);
          }

          // 如果网络请求结束后为 null，直接返回空容器（不占空间）
          if (financial == null) {
            _hasLoadedData = false; // 重置加载状态
            return const SizedBox.shrink();
          }

          // 标记已经加载过数据
          _hasLoadedData = true;

          return _buildSavingsCard(context, financial);
        });
      },
    );
  }

  /// 构建 Savings 卡片
  Widget _buildSavingsCard(BuildContext context, MSXFinancialModel financial) {
    final currencyName = financial.currencyName ?? '';
    final minApy = financial.minApy ?? '';
    final maxApy = financial.maxApy ?? '';
    final productId = financial.productId;
    final financialType = financial.financialType;
    
    // 获取币种配置以获取图标
    final currencyConfig = MSXCurrencyConfigRepository().getCurrencyConfig(currency: currencyName.toLowerCase());
    final logoUrl = currencyConfig?.logo ?? '';

    // 标签显示为"定期"
    final typeLabel = context.l10n().finance_ding_qi;
    
    // 格式化 APR 显示：如果 minApy == maxApy，只显示单个值
    final apyText = (minApy.isNotEmpty && maxApy.isNotEmpty && minApy == maxApy)
        ? '$maxApy%'
        : '$minApy% - $maxApy%';

    return GestureDetector(
      onTap: () {
        if (productId != null && currencyName.isNotEmpty) {
          try {
            final path = MSXFinanceRouters.savingsPurchase(
              productId: productId.toString(),
              currency: currencyName,
            );
            context.push(path);
          } catch (e) {
          }
        }
      },
      child: Container(
        margin: const EdgeInsets.only(left: 16, top: 0, bottom: 12, right: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 标题行
            Row(
              children: [
                Text(
                  context.l10n().wallet_financial,
                  style: context.cvColors().textFirst.s14W600,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 币种信息行
            LayoutBuilder(
              builder: (context, constraints) {
                // 创建文本样式用于测量
                final currencyTextStyle = context.cvColors().textFirst.s16W500;
                final typeLabelTextStyle = context.cvColors().textFirst.s10W400;
                final apyTextStyle = context.cvColors().positive.s16W500;
                
                // 测量文本宽度
                final textPainter = TextPainter(
                  textDirection: TextDirection.ltr,
                  maxLines: 1,
                );
                
                // 测量币种名称宽度
                textPainter.text = TextSpan(
                  text: currencyName.toUpperCase(),
                  style: currencyTextStyle,
                );
                textPainter.layout();
                final currencyWidth = textPainter.size.width;
                
                // 测量定期标签宽度
                double typeLabelWidth = 0;
                if (typeLabel.isNotEmpty) {
                  textPainter.text = TextSpan(
                    text: typeLabel,
                    style: typeLabelTextStyle,
                  );
                  textPainter.layout();
                  typeLabelWidth = textPainter.size.width + 12 + 8; // 加上padding和间距
                }
                
                // 测量年化范围宽度
                textPainter.text = TextSpan(
                  text: apyText,
                  style: apyTextStyle,
                );
                textPainter.layout();
                final apyWidth = textPainter.size.width;
                
                // 测量按钮文本宽度
                final buttonText = context.l10n().home_finance_earn_btn;
                final buttonTextStyle = context.cvColors().textInverseMain.s14W500;
                textPainter.text = TextSpan(
                  text: buttonText,
                  style: buttonTextStyle,
                );
                textPainter.layout();
                final buttonTextWidth = textPainter.size.width;
                
                // 计算按钮实际宽度（文本宽度 + padding）
                const buttonPadding = 16.0 * 2; // horizontal padding
                const buttonSpacing = 8.0; // 按钮与内容的间距
                final buttonWidth = buttonTextWidth + buttonPadding;
                
                // 计算可用宽度（总宽度 - 图标宽度 - 图标间距 - 按钮宽度 - 按钮间距）
                final iconWidth = 28.0;
                const iconSpacing = 10.0;
                final availableWidth = constraints.maxWidth - iconWidth - iconSpacing - buttonWidth - buttonSpacing;
                
                // 判断是否需要换行
                // 币种名称 + 标签间距 + 标签宽度 + 年化间距 + 年化宽度
                final totalContentWidth = currencyWidth + (typeLabelWidth > 0 ? 8 : 0) + typeLabelWidth + 8 + apyWidth;
                final needWrap = totalContentWidth > availableWidth;
                
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 币种图标
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: logoUrl.isNotEmpty
                          ? MSXJCNetWorkImage(
                              logoUrl,
                              isCircle: true,
                              fit: BoxFit.fill,
                              placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                            )
                          : SvgPicture.asset(MsximageAsset.assetSvgMsxIconsCoinDefault),
                    ),
                    const SizedBox(width: 10),

                    // 币种名称和年化范围（左边整体作为一块）
                    Expanded(
                      child: needWrap
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // 第一行：币种名称和定期标签
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Text(
                                      currencyName.toUpperCase(),
                                      style: currencyTextStyle,
                                    ),
                                    if (typeLabel.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(3),
                                          color: context.cvColors().bgSecond,
                                        ),
                                        child: Text(
                                          typeLabel,
                                          style: typeLabelTextStyle,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                // 第二行：年化范围
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    apyText,
                                    style: apyTextStyle,
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Text(
                                  currencyName.toUpperCase(),
                                  style: currencyTextStyle,
                                ),
                                if (typeLabel.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(3),
                                      color: context.cvColors().bgSecond,
                                    ),
                                    child: Text(
                                      typeLabel,
                                      style: typeLabelTextStyle,
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                Text(
                                  apyText,
                                  style: apyTextStyle,
                                ),
                              ],
                            ),
                    ),

                    // Earn 按钮（右边作为一块）
                    GestureDetector(
                      onTap: () {
                        if (productId != null && currencyName.isNotEmpty) {
                          try {
                            final path = MSXFinanceRouters.savingsPurchase(
                              productId: productId.toString(),
                              currency: currencyName,
                            );
                            context.push(path);
                          } catch (e) {
                          }
                        }
                      },
                      child: Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.cvColors().textFirst,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Center(
                          child: Text(
                            context.l10n().home_finance_earn_btn,
                            style: context.cvColors().textInverseMain.s14W500,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// 构建骨架占位符
  Widget _buildSkeletonPlaceholder(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 16, top: 0, bottom: 12, right: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 标题行骨架
          IntrinsicHeight(
            child: Row(
              children: [
                Container(
                  width: 80,
                  height: 16,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 币种信息行骨架
          IntrinsicHeight(
            child: Row(
              children: [
                // 币种图标骨架
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                const SizedBox(width: 10),

                // 币种名称和年化范围区域骨架
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 币种名称骨架
                      Container(
                        width: 60,
                        height: 16,
                        decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 10),

                      // 年化范围骨架
                      Container(
                        width: 80,
                        height: 16,
                        decoration: BoxDecoration(
                          color: context.cvColors().bgSecond,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ),

                // Earn 按钮骨架
                Container(
                  width: 60,
                  height: 32,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

