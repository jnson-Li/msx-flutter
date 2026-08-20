import 'package:auto_size_text/auto_size_text.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:intl/intl.dart';

/// 现货行情item
class MSXSpotQuotaItem extends StatefulWidget {
  final MSXSpotQuotaListModel bean;
  final int index;
  final MSXSpotQuotaListController controller;
  final String? convertCoinUnit;
  final Function(LongPressStartDetails) onLongPress;
  final VoidCallback onTap;

  const MSXSpotQuotaItem({
    super.key,
    required this.bean,
    required this.index,
    required this.controller,
    required this.convertCoinUnit,
    required this.onLongPress,
    required this.onTap,
  });

  // 静态样式缓存，避免重复创建
  static const EdgeInsets _itemPadding = EdgeInsets.symmetric(horizontal: 16);
  static const EdgeInsets _iconPadding = EdgeInsets.only(right: 2, top: 1);
  static const SizedBox _horizontalSpace = SizedBox(width: 28);
  static const double _maxCurrencyWidth = 160; // 固定最大宽度，避免屏幕计算

  // 涨跌幅按钮的固定样式
  static const double _buttonWidth = 80;

  static bool isShowStateTime = false;

  @override
  State<MSXSpotQuotaItem> createState() => MSX_JuSpotQuotaItemState();
}

class MSX_JuSpotQuotaItemState extends State<MSXSpotQuotaItem> {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: widget.onLongPress,
      onLongPressEnd: (details) {
        setState(() {
          widget.controller.onLongPressedIndex = null;
        });
      },
      child: Material(
        color: context.cvColors().bgFirst,
        child: InkWell(
          onTap: widget.onTap,
          splashColor: Colors.transparent,
          highlightColor: context.cvColors().bgSecond,
          child: Container(
            alignment: Alignment.centerLeft,
            padding: MSXSpotQuotaItem._itemPadding,
            color: widget.controller.onLongPressedIndex == widget.index
                ? context.cvColors().bgSecond
                : Colors.transparent,
            child: Row(
              children: [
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
                          // 自选标记（外层节点，加入轻微上移偏移）
                          if (widget.bean.isOptional == true)
                            Padding(
                              padding: MSXSpotQuotaItem._iconPadding,
                              child: SvgPicture.asset(
                                MsximageAsset.assetSvgMsxQuotaFavStarFill,
                                width: 12,
                                height: 12,
                              ),
                            ),
                          // 成交量（包含可选星标，采用基线/中线对齐）
                          Expanded(
                            child: _buildVolume(context),
                          ),
                          // 折合价值
                          MSXSpotQuotaItem.isShowStateTime
                              ? _buildStateTime(context)
                              : _buildConvertValue(context),
                        ],
                      ),
                    ],
                  ),
                ),
                MSXSpotQuotaItem._horizontalSpace,
                // 涨跌幅按钮
                _buildChangeRateButton(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrencyName(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: MSXSpotQuotaItem._maxCurrencyWidth, // 使用固定宽度，避免屏幕计算
      ),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
                text: widget.bean.baseCurrencyDisplayName ?? '',
                style: context.cvColors().textFirst.s16W500),
            TextSpan(
                text: ' / ${widget.bean.quoteCurrency?.toUpperCase() ?? ''}',
                style: context.cvColors().textThird.s12W400),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildPrice(BuildContext context) {
    return Text(
      widget.bean.close ?? '--',
      maxLines: 1,
      overflow: TextOverflow.ellipsis, // 添加溢出处理
      textAlign: TextAlign.end,
      style: context.cvColors().textFirst.s16W500,
    );
  }

  Widget _buildVolume(BuildContext context) {
    return Text(
      '${widget.bean.vol?.toAbbreviationString(context) ?? '--'} ${widget.bean.quoteCurrency?.toUpperCase()}',
      style: context.cvColors().textThird.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildConvertValue(BuildContext context) {
    return Text(
      widget.bean.convert == null
          ? '--'
          : '${widget.convertCoinUnit ?? 'USDT'}${widget.bean.convert}',
      style: context.cvColors().textThird.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildChangeRateButton(BuildContext context) {
    return MSXPercentChangeTag(change:widget.bean.cr, isOnline: widget.bean.isOnLine);
  }

  Widget _buildStateTime(BuildContext context) {
    return Text(
      DateFormat('yyyy/MM/dd HH:mm').format(
        DateTime.fromMillisecondsSinceEpoch(
            widget.bean.stateTime?.toInt() ?? 0),
      ),
      style: context.cvColors().textSecond.s12W400,
    );
  }
}
