import 'package:msx/msx_common/msx_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_home_futures/msx_tools/msx_screen_util.dart';

class MSXJCCurrentBugProgressWidget extends ConsumerStatefulWidget {
  MSXJCCurrentBugProgressWidget({
    super.key,
    this.title,
    required this.value,
    this.bottomMainValue,
    this.bottomSubValue,
    this.bottomValue,
  });

  // 标题
  final String? title;

  // 进度（0~1）
  final double value;

  String? bottomValue = "";

  // 底部的值
  String? bottomMainValue = "";
  // 底部的值
  String? bottomSubValue = "";

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JCCurrentBugProgressWidgetState();
  }
}

class MSX_JCCurrentBugProgressWidgetState extends ConsumerState<MSXJCCurrentBugProgressWidget> {
  //
  final _globalKey = GlobalKey();

  // 当前视图的宽度
  late double _currentWidth = 0.0;

  ///
  late double _value = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        Rect? containerRect = _globalKey.globalPaintBounds;
        _currentWidth = containerRect?.width ?? (kJCScreenUtil.screenWidth - 16 * 2);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    _initValue(); // 修复刷新页面没有更新进度
    return _buildContextWidget();
  }

  void _initValue() {
    _value = widget.value;
    if (_value > 1) {
      _value = 1;
    } else if (_value < 0) {
      _value = 0;
    }
  }

  Widget _buildContextWidget() {
    String progressBarValue = (_value * 100).decimal.formatString(digits: 2);
    return Container(
      key: _globalKey,
      margin: EdgeInsets.only(top: widget.title == null ? 0 : 0, bottom: 0),
      child: Column(
        children: [
          if (widget.title != null)
            rowTwoTitleWidget(
                context: context,
                leftTitle: widget.title,
                leftTitleStyle: context.font16().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500,
                      height: 1,
                    )),
          if (widget.title != null)
            const SizedBox(
              height: 8,
            ),
          _progressBarWidget(),
          const SizedBox(
            height: 8,
          ),
          Row(
            children: [
              widget.bottomValue != null ?
                Text(widget.bottomValue ?? "",
                    style: context.h4().copyWith(
                      color: context.cvColors().textFirst,
                      fontWeight: FontWeight.w500,
                      height: 1,
                    ),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ))
              :
                  RichText(
                    text:
                    TextSpan(
                      text: widget.bottomMainValue,
                      style: context.font12().copyWith(
                        color: context
                            .cvColors()
                            .textFirst,
                        fontWeight: FontWeight.w500,
                        height: 1.33,
                      ),
                      children: <TextSpan>[
                        TextSpan(
                            text: widget.bottomSubValue,
                            style: context.font12().copyWith(
                              color: context
                                  .cvColors()
                                  .textSecond,
                              fontWeight: FontWeight.w500,
                              height: 1.33,
                            )),
                      ],
                    ),
                  ),
              const Expanded(child: SizedBox()),
              Text("$progressBarValue%",
                  style: context.h4().copyWith(
                        color: context.cvColors().main,
                        fontWeight: FontWeight.w500,
                        height: 1,
                      ),
                  strutStyle: const StrutStyle(
                    forceStrutHeight: true,
                  )),
            ],
          )
        ],
      ),
    );
  }

  // 进度条
  Widget _progressBarWidget() {
    return Container(
      width: _currentWidth,
      height: 8,
      decoration: BoxDecoration(
        color: context.cvColors().bgTagGrey,
        borderRadius: BorderRadius.circular(21),
      ),
      child: Row(
        children: [
          Container(
            height: 8,
            width: (_currentWidth * _value),
            decoration: BoxDecoration(
              color: context.cvColors().main,
              borderRadius: BorderRadius.circular(21),
            ),
          ),
        ],
      ),
    );
  }
}
