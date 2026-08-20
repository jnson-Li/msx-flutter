import 'dart:async';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFinanceBannerItemWidget extends ConsumerStatefulWidget {
  const MSXFinanceBannerItemWidget({
    super.key,
    this.width,
    // this.tagPath,
    this.tagIcon,
    this.coinPath,
    // this.timeList,
    this.startTime,
    this.isHot,
    this.isNew,
    required this.index,
    required this.title,
    required this.value,
    required this.subTitle,
    required this.subValue,
    required this.isShowInfo,
    required this.onTap,
    this.onTapInfo,
  });
  final int index;
  final double? width;
  // final String? tagPath;
  final Widget? tagIcon;
  final String? coinPath;
  final bool? isHot;
  final bool? isNew;

  final String title;
  final String value;
  final String subTitle;
  final String subValue;
  final int? startTime;
  final bool isShowInfo;
  final Function(int)? onTap;
  final Function()? onTapInfo;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FinanceBannerItemWidgetState();
}

class MSX_FinanceBannerItemWidgetState extends ConsumerState<MSXFinanceBannerItemWidget> {
  List<String>? timeList;
  int _seconds = 0;
  late Timer _timer;

  List<String> _second2DHMS(int sec) {
    List<int> dhmsList = [];
    if (sec > 0) {
      int day = sec ~/ 86400;
      int hour = (sec % 86400) ~/ 3600;
      int minute = (sec % 3600) ~/ 60;
      int second = sec % 60;
      dhmsList = [day, hour, minute, second];
      return dhmsList.map((e) => "$e".padLeft(2, "0")).toList();
    }
    return [];
  }

  @override
  void dispose() {
    // 在组件销毁时取消计时器
    _timer.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _seconds = widget.startTime?.diffSecondsSinceNow() ?? 0;

    // 创建一个1秒间隔的计时器
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds > 0) {
        _seconds--;
      } else {
        _timer.cancel(); // 倒计时结束后取消计时器
        return;
      }
      final list = _second2DHMS(_seconds);
      setState(() {
        timeList = list;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    // final tagIcon = widget.tagPath;
    return InkWell(
      onTap: () {
        if (widget.onTap != null) {
          widget.onTap!(widget.index);
        }
      },
      child: Stack(
        children: [
          _cardWidget(),
          Positioned(
            top: widget.isHot == true ? 2 : 4,
            left: (widget.isNew == true || widget.isHot == true) ? 3 : 0,
            // child: SvgPicture.asset("assets/finance/$tagIcon"),
            child: widget.tagIcon ?? Container(),
          )
        ],
      ),
    );
  }

  Widget _cardWidget() {
    final titleStyle =
        context.h3().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w700);
    final valueStyle =
        context.h3().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w600);
    // final coinIcon = widget.coinPath ?? "finance_icon_coin.svg";
    return Container(
      width: widget.width ?? 224,
      margin: const EdgeInsets.only(left: 3, right: 6, top: 4),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: context.cvColors().bgStrokeTertiaryLine, width: 0.6),
      ),
      child: Column(
        children: [
          Container(
            constraints: const BoxConstraints(minHeight: 26),
            child: Row(
              children: [
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: _timeWidget(context),
                ),
              ],
            ),
          ),
          Container(
            // constraints: BoxConstraints(maxHeight: 36),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 26,
                  height: 26,
                  child: MSXJCNetWorkImage(
                    widget.coinPath ?? "",
                    isCircle: true,
                    fit: BoxFit.fill,
                    // placeholderWidget: SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 26),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      widget.title,
                      maxLines: 2,
                      style: titleStyle,
                    ),
                  ),
                ),
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 26, maxWidth: 100),
                    alignment: Alignment.centerRight,
                    child: Text(
                      widget.value,
                      style: valueStyle,
                      maxLines: 2,
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.visible,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 2,
                  child: InkWell(
                    onTap: () {
                      if (widget.isShowInfo && widget.onTapInfo != null) {
                        widget.onTapInfo!();
                      }
                    },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        children: [
                          Text(
                            widget.subTitle,
                            style: titleStyle.copyWith(color: context.cvColors().main),
                          ),
                          Visibility(
                            visible: widget.isShowInfo,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 2, right: 8),
                              child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxFinanceInfo)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      widget.subValue,
                      style: valueStyle.copyWith(fontSize: 16),
                      maxLines: 2,
                      overflow: TextOverflow.clip,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _timeWidget(BuildContext context) {
    if (timeList == null || timeList!.length < 4) {
      return Container();
    }
    final signStyle =
        context.h4().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w400);
    return SizedBox(
      height: 20,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _timeItemWidget(
            context,
            timeList![0],
          ),
          SizedBox(
            width: 12,
            child: Center(child: Text(":", style: signStyle)),
          ),
          _timeItemWidget(context, timeList![1]),
          SizedBox(
            width: 12,
            child: Center(child: Text(":", style: signStyle)),
          ),
          _timeItemWidget(context, timeList![2]),
          SizedBox(
            width: 12,
            child: Center(child: Text(":", style: signStyle)),
          ),
          _timeItemWidget(context, timeList![3]),
        ],
      ),
    );
  }

  Widget _timeItemWidget(BuildContext context, String title) {
    final titleStyle =
        context.h4().copyWith(color: context.cvColors().textFirst, fontWeight: FontWeight.w500);
    final bgColor = context.cvColors().blackWhiteA8;
    return Container(
      alignment: Alignment.center,
      constraints: const BoxConstraints(minWidth: 20),
      // width: 20,
      height: 20,
      color: bgColor,
      child: Text(title, style: titleStyle),
    );
  }
}
