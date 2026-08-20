import 'package:dartx/dartx.dart';
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

enum MSXFinanceTagIconType {
  enjoy_left, vip_enjoy_left, // (vip)尊享--(推荐区)
  enjoy_right, vip_enjoy_right, // (vip)尊享--(列表区)
  hot, // 热门
  newbie, // 新手
  newbieOnly, // 新手专享
  rush, // 限时抢购
  level, //分级收益

  warming, // 预热中
  closed, // 已结束
  subscribing, // 申购中
  // preSbuscribing, // 预申购
  pending, // 待运行
  ongoing, // 运行中
  // mining, // 挖矿中

  warming_r, // 预热中
  closed_r, // 已结束
  subscribing_r, // 申购中
  // preSbuscribing, // 预申购
  pending_r, // 待运行
  ongoing_r, // 运行中
}

class MSXFinanceTagIconWidget extends StatefulWidget {
  const MSXFinanceTagIconWidget({super.key, required this.type,this.title});
  final MSXFinanceTagIconType type;

  /// 质押借贷的title只显示英文
  final String? title;

  @override
  State<MSXFinanceTagIconWidget> createState() => MSX_FinanceTagIconWidgetState();
}

class MSX_FinanceTagIconWidgetState extends State<MSXFinanceTagIconWidget> {

  bool get _languageIsChinese {
    return  MSXAppInfoManager().languageIsChinese();
  }

  @override
  Widget build(BuildContext context) {
    // 下载3倍png图, 暂不支持svg图片拉伸
    String path = "assets/finance/$_iconPath.png";
    if (widget.type == MSXFinanceTagIconType.newbieOnly || widget.type == MSXFinanceTagIconType.rush || widget.type == MSXFinanceTagIconType.level) {
      path = context.asset(path);
    }

    final minWidth = _centerSlice.right + _padding.right;
    double minHeight = 16 + _padding.top + _padding.bottom;
    

    return Container(
      constraints: BoxConstraints(minHeight: minHeight, minWidth: minWidth),
      decoration: BoxDecoration(
        image: DecorationImage(
          scale: 3,
          centerSlice: _centerSlice,
          image: AssetImage(path),
        ),
      ),
      child: Container(
        // color: Colors.green.shade100,
        padding: _padding,
        child: Center(
          child: Text(
            _title.isNotEmpty ? _title :  widget.type.name.capitalize() ,
            // "Hot",
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: _color,
            ),
          ),
        ),
      ),
    );
  }

  Color get _color {
    switch (widget.type) {
      case MSXFinanceTagIconType.newbieOnly:
        return context.cvColors().textIconBrandGreen;
      case MSXFinanceTagIconType.vip_enjoy_right:
      case MSXFinanceTagIconType.enjoy_right:
        return context.cvColors().bgChartOrange;
      case MSXFinanceTagIconType.rush:
        return context.cvColors().textIconBrandRed;
      default:
        return Colors.white;
    }
  }

  Rect get _centerSlice {
    switch (widget.type) {
      case MSXFinanceTagIconType.hot:
        return const Rect.fromLTRB(14, 0, 37, 18);
      case MSXFinanceTagIconType.newbie:
      case MSXFinanceTagIconType.enjoy_left:
      case MSXFinanceTagIconType.vip_enjoy_left:
        return const Rect.fromLTRB(16, 6, 37, 10);
      case MSXFinanceTagIconType.newbieOnly:
      case MSXFinanceTagIconType.rush:
      case MSXFinanceTagIconType.enjoy_right:
      case MSXFinanceTagIconType.vip_enjoy_right:
        return const Rect.fromLTRB(22, 8, 37, 8.5);

      default:
        return const Rect.fromLTRB(14, 0, 37, 16);
    }
  }

  EdgeInsets get _padding {
    
    switch (widget.type) {
      case MSXFinanceTagIconType.hot:
        return EdgeInsets.only(left: 16, right: 7, top: _languageIsChinese ? 1 : 2, bottom: _languageIsChinese ? 1 : 0);
      case MSXFinanceTagIconType.newbie:
      case MSXFinanceTagIconType.enjoy_left:
      case MSXFinanceTagIconType.vip_enjoy_left:
        return const EdgeInsets.only(left: 18, right: 7);
      case MSXFinanceTagIconType.newbieOnly:
      case MSXFinanceTagIconType.rush:
      case MSXFinanceTagIconType.enjoy_right:
      case MSXFinanceTagIconType.vip_enjoy_right:
        return const EdgeInsets.only(left: 8, right: 18);

      case MSXFinanceTagIconType.warming_r:
      case MSXFinanceTagIconType.closed_r:
      case MSXFinanceTagIconType.subscribing_r:
      case MSXFinanceTagIconType.pending_r:
      case MSXFinanceTagIconType.ongoing_r:
        return EdgeInsets.only(left: 11, right: 9, bottom: _languageIsChinese ? 2 : 1, top: 1);

      default:
        return EdgeInsets.only(left: 8, right: 11, bottom: _languageIsChinese ? 2 : 1, top: 1);
    }
  }

  String get _title {
    switch (widget.type) {
      case MSXFinanceTagIconType.enjoy_left:
      case MSXFinanceTagIconType.enjoy_right:
        return context.l10n().finance_enjoy;
      case MSXFinanceTagIconType.vip_enjoy_left:
      case MSXFinanceTagIconType.vip_enjoy_right:
        return context.l10n().finance_vip_enjoy;
      case MSXFinanceTagIconType.hot:
        return widget.title ?? context.l10n().tag_hot;
      case MSXFinanceTagIconType.newbie:
        return context.l10n().tag_newbie;
      case MSXFinanceTagIconType.newbieOnly:
        return context.l10n().tag__newbie_only;
      case MSXFinanceTagIconType.rush:
        return context.l10n().tag_rush;
      case MSXFinanceTagIconType.level:
        return context.l10n().finance_level;

      case MSXFinanceTagIconType.warming:
      case MSXFinanceTagIconType.warming_r:
        return context.l10n().tag_warming;
      case MSXFinanceTagIconType.closed:
      case MSXFinanceTagIconType.closed_r:
        return context.l10n().tag_closed;
      case MSXFinanceTagIconType.subscribing:
      case MSXFinanceTagIconType.subscribing_r:
        return context.l10n().tag_subscribing;
      case MSXFinanceTagIconType.pending:
      case MSXFinanceTagIconType.pending_r:
        return context.l10n().tag_pending;
      case MSXFinanceTagIconType.ongoing:
      case MSXFinanceTagIconType.ongoing_r:
        return context.l10n().tag_ongoing;
    }
  }

  String get _iconPath {
    switch (widget.type) {
      case MSXFinanceTagIconType.enjoy_left:
      case MSXFinanceTagIconType.vip_enjoy_left:
        return "tag_enjoy_left";
      case MSXFinanceTagIconType.enjoy_right:
      case MSXFinanceTagIconType.vip_enjoy_right:
        return "tag_enjoy_right";
      case MSXFinanceTagIconType.hot:
        return "tag_hot";
      case MSXFinanceTagIconType.newbie:
        return "tag_newbie";
      case MSXFinanceTagIconType.newbieOnly:
        return "tag_newbie_only";
      case MSXFinanceTagIconType.rush:
        return "tag_rush";
      case MSXFinanceTagIconType.level:
        return "tag_level";

      case MSXFinanceTagIconType.warming:
        return "tag_warming_l";
      case MSXFinanceTagIconType.closed:
        return "tag_closed_l";
      case MSXFinanceTagIconType.subscribing:
        return "tag_subscribing_l";
      case MSXFinanceTagIconType.pending:
        return "tag_pending_l";
      case MSXFinanceTagIconType.ongoing:
        return "tag_ongoing_l";

      case MSXFinanceTagIconType.warming_r:
        return "tag_warming_r";
      case MSXFinanceTagIconType.closed_r:
        return "tag_closed_r";
      case MSXFinanceTagIconType.subscribing_r:
        return "tag_subscribing_r";
      case MSXFinanceTagIconType.pending_r:
        return "tag_pending_r";
      case MSXFinanceTagIconType.ongoing_r:
        return "tag_ongoing_r";
    }
  }
}
