import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

import '../../../../../msx_k_line/msx_widget/msx_favorite_button.dart';

/// 现货行情item
class MSXSpotQuotaPopupItem extends StatelessWidget {
  final MSXSpotQuotaListModel bean;
  final int index;
  final MSXSpotQuotaListController? controller;
  final String? convertCoinUnit;
  final VoidCallback onTap;
  final Function() onSelectOptional;
  final bool isShowRank;

  const MSXSpotQuotaPopupItem({
    super.key,
    required this.bean,
    required this.index,
    required this.controller,
    required this.convertCoinUnit,
    required this.onTap,
    required this.onSelectOptional,
    this.isShowRank = false,
  });

  // 静态样式缓存，避免重复创建
  static const EdgeInsets _itemPadding =
      EdgeInsets.symmetric(horizontal: 16, vertical: 9);
  static const double _maxCurrencyWidth = 160; // 固定最大宽度，避免屏幕计算

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cvColors().bgFirst,
      child: InkWell(
        onTap: onTap,
        splashColor: Colors.transparent,
        highlightColor: context.cvColors().bgSecond,
        child: Container(
          height: 60,
          padding: controller != null && !isShowRank
              ? const EdgeInsets.only(right: 16, top: 9, bottom: 9)
              : _itemPadding,
          child: Row(
            children: [
              // 排名数字显示
              Visibility(
                visible: isShowRank,
                child: Container(
                  width: 17,
                  margin: const EdgeInsets.only(right: 12),
                  child: Text(
                    '${index + 1}',
                    style: (index < 3
                        ? context.cvColors().orange.s14W500
                        : context.cvColors().textFirst.s14W500),
                    textAlign: TextAlign.left,
                  ),
                ),
              ),
              Visibility(
                visible: controller != null && !isShowRank,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSelectOptional,
                  child: Container(
                    height: 40,
                    width: 28,
                    alignment: Alignment.centerLeft,
                    margin: const EdgeInsets.only(left: 16),
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxKStar),
                      width: 16,
                      height: 16,
                      colorFilter: ColorFilter.mode(
                          bean.isOptional == true ||
                                  controller?.tabBean.id ==
                                      MSXQuotaItemIdEnum.optional.value
                              ? context.cvColors().main
                              : context.cvColors().textDisable,
                          BlendMode.srcATop),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        _buildCurrencyName(context),
                        Expanded(
                          child: _buildPrice(context),
                        ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // 成交量（包含可选星标，采用基线/中线对齐）
                        Expanded(
                          child: _buildVolume(context),
                        ),
                        // 涨跌幅
                        _buildChangeRate(context),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyName(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: _maxCurrencyWidth, // 使用固定宽度，避免屏幕计算
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
                text: bean.baseCurrencyDisplayName ?? '',
                style: context
                    .cvColors()
                    .textFirst
                    .s16W500
                    .copyWith(height: 1.5)),
            TextSpan(
                text: ' / ${bean.quoteCurrency?.toUpperCase() ?? ''}',
                style: context
                    .cvColors()
                    .textThird
                    .s12W400
                    .copyWith(height: 1.333)),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildPrice(BuildContext context) {
    return Text(
      bean.close ?? '--',
      maxLines: 1,
      overflow: TextOverflow.ellipsis, // 添加溢出处理
      textAlign: TextAlign.end,
      style: context.cvColors().textFirst.s16W500,
    );
  }

  Widget _buildVolume(BuildContext context) {
    return Text(
      '${bean.vol?.toAbbreviationString(context) ?? '--'} ${bean.quoteCurrency?.toUpperCase()}',
      style: context.cvColors().textThird.s12W400.copyWith(height: 1.333),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildChangeRate(BuildContext context) {
    final isNegative = bean.cr?.contains('-') == true;
    final color =
        isNegative ? context.cvColors().negative : context.cvColors().positive;

    return AutoSizeText(
      bean.cr ?? '--',
      style: context
          .cvColors()
          .white
          .s12W500
          .copyWith(color: color, height: 1.333),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
