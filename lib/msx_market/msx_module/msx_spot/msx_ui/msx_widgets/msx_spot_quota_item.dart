import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_company_name.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_percent_change.dart';
import 'package:msx/msx_widgets/msx_quota_coin_icon.dart';
import 'package:intl/intl.dart';

/// 现货行情item
class MSXSpotQuotaItem extends StatefulWidget {
  final MSXSpotQuotaListModel bean;
  final int index;

  /// 现货列表用来标记长按高亮。RWA 现货复用本行时不传，长按不做收藏。
  final MSXSpotQuotaListController? controller;
  final String? convertCoinUnit;
  final Function(LongPressStartDetails) onLongPress;
  final VoidCallback onTap;

  /// 长按收藏气泡打开期间保持 cellClick，和现货列表的按下态一致。
  final bool highlighted;

  const MSXSpotQuotaItem({
    super.key,
    required this.bean,
    required this.index,
    this.controller,
    required this.convertCoinUnit,
    required this.onLongPress,
    required this.onTap,
    this.highlighted = false,
  });

  // 静态样式缓存，避免重复创建
  static const EdgeInsets _itemPadding = EdgeInsets.symmetric(horizontal: 16);
  static const SizedBox _logoSpace = SizedBox(width: 8);
  static const SizedBox _horizontalSpace = SizedBox(width: 16);
  static const double _maxCurrencyWidth = 160; // 固定最大宽度，避免屏幕计算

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
        final pressedController = widget.controller;
        if (pressedController == null) {
          return;
        }
        setState(() {
          pressedController.onLongPressedIndex = null;
        });
      },
      child: Material(
        color: context.cvColors().bgFirst,
        child: InkWell(
          onTap: widget.onTap,
          splashColor: Colors.transparent,
          highlightColor: context.cvColors().cellClick,
          // CryptoCell：高 60、左右 16；logo 24 与文案间距 8，涨跌幅前间距 16
          child: Container(
            height: 60,
            alignment: Alignment.centerLeft,
            padding: MSXSpotQuotaItem._itemPadding,
            color: widget.highlighted ||
                    widget.controller?.onLongPressedIndex == widget.index
                ? context.cvColors().cellClick
                : Colors.transparent,
            child: Row(
              children: [
                MSXQuotaCoinIcon(
                  logo: widget.bean.logo,
                  symbol: widget.bean.baseCurrency,
                ),
                MSXSpotQuotaItem._logoSpace,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
    // 币种名 15 Medium，报价 13 Regular，基线间距 2
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: MSXSpotQuotaItem._maxCurrencyWidth,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              widget.bean.baseCurrencyDisplayName ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.cvColors().textFirst.s15W500,
            ),
          ),
          const SizedBox(width: 2),
          Text(
            '/${widget.bean.quoteCurrency?.toUpperCase() ?? ''}',
            style: context.cvColors().textSecond.s13W400,
          ),
        ],
      ),
    );
  }

  Widget _buildPrice(BuildContext context) {
    return Text(
      widget.bean.close ?? '--',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: context.cvColors().textFirst.s15W500,
    );
  }

  /// 名称下方：RWA 按语言展示公司名，普通现货仍展示标的币种。
  Widget _buildVolume(BuildContext context) {
    return Text(
      msxRwaCompanyLabel(
        chinese: MSXAppInfoManager().languageIsChinese(),
        companyNameZh: widget.bean.companyNameZh,
        companyNameEn: widget.bean.companyNameEn,
        baseCurrency: widget.bean.baseCurrency,
      ),
      style: context.cvColors().textSecond.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildConvertValue(BuildContext context) {
    return Text(
      widget.bean.convert == null
          ? '--'
          : '${widget.convertCoinUnit ?? 'USDT'}${widget.bean.convert}',
      style: context.cvColors().textSecond.s12W400,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildChangeRateButton(BuildContext context) {
    return MSXPercentChangeTag(
      change: widget.bean.cr,
      isOnline: widget.bean.isOnLine,
      width: 76,
      height: 28,
      borderRadius: 6,
    );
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
