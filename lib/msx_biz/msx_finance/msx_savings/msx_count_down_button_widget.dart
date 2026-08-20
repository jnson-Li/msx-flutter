import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXCountDownButtonWidget extends ConsumerStatefulWidget {
  const MSXCountDownButtonWidget({
    super.key,
    required this.values,
    this.themeMode = ThemeMode.system,
  });

  final List<int> values;
  final ThemeMode themeMode;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_JcCountDownButtonWidgetState();
  }
}

class MSX_JcCountDownButtonWidgetState extends ConsumerState<MSXCountDownButtonWidget> {
  @override
  Widget build(BuildContext context) {
    return _buildContextWidget();
  }

  Widget _buildContextWidget() {
    List<Widget> rowchildren = [];
    for (var index = 0; index < widget.values.length; index++) {
      if(index==0){
        if(widget.values[index]!=0){
          rowchildren.add(
            _timePartWidget(
              value: "${zeroFill(widget.values[index])}${context.l10n().day}",
            ),
          );
        }

      }else if(index ==1){
        if(widget.values[index]!=0){

          rowchildren.add(
            _timePartWidget(
              value: "${zeroFill(widget.values[index])}${context.l10n().hour}",
            ),
          );
        }

      }else if(index ==2){
        if(widget.values[index]!=0){
          rowchildren.add(
            _timePartWidget(
              value: "${zeroFill(widget.values[index])}${context.l10n().minute}",
            ),
          );
        }

      }else{
        if(widget.values[index]!=0){
          rowchildren.add(
            _timePartWidget(
              value: "${zeroFill(widget.values[index])}${context.l10n().second}",
            ),
          );
        }
      }

      if (index != 3) {
        if(index ==0 && widget.values[index]!=0){
          rowchildren.add(
            _timeSeparatorWidget(),
          );
        }else if(index == 1 && widget.values[index]!=0){
          rowchildren.add(
            _timeSeparatorWidget(),
          );
        }else if(index == 2 && widget.values[index]!=0){
          rowchildren.add(
            _timeSeparatorWidget(),
          );
        }

      }
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: rowchildren,
    );
  }

  Widget _timePartWidget({
    required String value,
  }) {
    return Container(
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: context.font16().copyWith(
          color: context.cvColors().textIconRebateHints,
          fontWeight: FontWeight.w500,
          height: 1,
        ),
      ),
    );
  }

  /// 时间分隔符
  Widget _timeSeparatorWidget() {
    return Container(
      width: 5,
      height: 20,
      // color: context.cvColors().bgButtonGray,
      alignment: Alignment.center,
      child: Text(
        ":",
        textAlign: TextAlign.center,
        style: context.font16().copyWith(
          color:  context.cvColors().textIconRebateHints,
          height: 1,
          fontWeight: FontWeight.w500
        ),
        // strutStyle: const StrutStyle(
        //   forceStrutHeight: true,
        // ),
      ),
    );
  }

  /// 补零
  String zeroFill(int i) {
    return i >= 10 ? "$i" : "0$i";
  }
}
