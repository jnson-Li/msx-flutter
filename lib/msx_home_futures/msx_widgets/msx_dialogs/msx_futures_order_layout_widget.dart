
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_order_layout_preference.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

class MSXJCFuturesOrderLayoutWidget extends ConsumerStatefulWidget {
  const MSXJCFuturesOrderLayoutWidget({
    super.key,
    this.onChanged,
  });
  ///
  final Function()? onChanged;

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSXJCFuturesOrderLayoutWidgetState();
}

class MSXJCFuturesOrderLayoutWidgetState extends ConsumerState<MSXJCFuturesOrderLayoutWidget> {
  // 获取本地缓存
  // final _localDataStore = LocalDataStore();
  //
  late MSXJCOrderLayoutType _orderLayoutType = MSXJCOrderLayoutType.left;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();



    final value = MSXFuturesOrderLayoutPreference.instance.value;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted){
        setState(() {
          _orderLayoutType = MSXJCOrderLayoutType.fromInt(value) ?? MSXJCOrderLayoutType.left;
        });
      }
    });

  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _optionWidget(orderLayoutType: MSXJCOrderLayoutType.left),
        const SizedBox(width: 20,),
        _optionWidget(orderLayoutType: MSXJCOrderLayoutType.right),
      ],
    );
  }

  /// 选项
  Widget _optionWidget({
    required MSXJCOrderLayoutType orderLayoutType,
  }) {
    /// -2是扣除边框的宽度
    double width = 108;
    double height = 140;
    double partWidth = (width - 18)/2 - 2;
    List<Widget> rowChildren = [];
    if(orderLayoutType == MSXJCOrderLayoutType.left) {
      rowChildren = [
        _tradeFormWidget(partWidth: partWidth),
        const SizedBox(width: 4,),
        _tradeBookWidget(partWidth: partWidth),
      ];
    } else {
      rowChildren = [
        _tradeBookWidget(partWidth: partWidth),
        const SizedBox(width: 4,),
        _tradeFormWidget(partWidth: partWidth),
      ];
    }
    Color borderColor = context.cvColors().inputBackground;
    Color textColor = context.cvColors().textDisable;
    if (orderLayoutType == _orderLayoutType) {
      borderColor = context.cvColors().main;
      textColor = context.cvColors().textIconStaticPrimaryBlack;
    }
    return InkWell(
      onTap: (){
        if (_orderLayoutType != orderLayoutType) {
          setState(() {
            _orderLayoutType = orderLayoutType;

            MSXFuturesOrderLayoutPreference.instance.save(_orderLayoutType.value);
          });
          widget.onChanged!();
        }
      },
      child: Column(
        children: [
          Container(
            width: width,
            height: height,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: context.cvColors().inputBackground,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Row(
              children: rowChildren,
            ),
          ),
          Container(
            width: width,
            margin: const EdgeInsets.only(top: 10, bottom: 20),
            child: Text(
              orderLayoutType.title(context),
              textAlign: TextAlign.center,
              style: context.h3().copyWith(
                  fontWeight: FontWeight.w500,
                  color: textColor,
                  height: 1
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 下单类型
  Widget _tradeFormWidget({
    required double partWidth,
  }) {
    return SizedBox(
      width: partWidth,
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: _thisDecoration(),
            )
          ),
          const SizedBox(height: 4,),
          Container(
            height: 18,
            decoration: _thisDecoration(color: context.cvColors().positive),
          ),
          const SizedBox(height: 4,),
          Container(
            height: 18,
            decoration: _thisDecoration(color: context.cvColors().negative),
          )
        ],
      ),
    );
  }

  /// 订阅的盘口信息
  Widget _tradeBookWidget({
    required double partWidth,
  }) {
    return SizedBox(
      width: partWidth,
      child: Column(
        children: [
          Expanded(
              child: Container(
                decoration: _thisDecoration(),
              )
          ),
          const SizedBox(height: 6,),
          Container(
            height: 90,
            decoration: _thisDecoration(),
          ),
        ],
      ),
    );
  }

  ///
  Decoration _thisDecoration({
    Color? color,
    double? radius,
  }) {
    return BoxDecoration(
      color: color ?? context.cvColors().bgFirst,
      borderRadius: BorderRadius.circular(radius ?? 4),
    );
  }


}
