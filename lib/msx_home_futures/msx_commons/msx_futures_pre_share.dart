import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:rive/rive.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_share_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_enum/msx_futures_share_enum.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';

/// 显示预分享提示弹窗
Future<int?> showPreShareDialog({
  required BuildContext context,
  required MSXJCFuturesShareModel bean,
  required MSXFuturesShareType type,
  required MSXKlineMarketType coinType,
  // required String openPrice,
  // required String holdTime,
}) {
  // 如果当前有其他弹出框，先关闭其余所有的弹框，再弹出预分享弹框
  final navigator = Navigator.maybeOf(context, rootNavigator: true);
  if (navigator != null) {
    navigator.popUntil((route) {
      // 保留第一个非 PopupRoute（即页面路由），移除其上的所有弹窗路由
      return route is! PopupRoute;
    });
  }

  return showModalBottomSheet<int?>(
      isScrollControlled: false,
      isDismissible: true,
      enableDrag: true,
      context: context,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(8))),
      builder: (context) {
        return MSXFuturesShareTemplatePage(
          bean, type, coinType: coinType,
          // openPrice, holdTime
        );
      });
}

class MSXFuturesShareTemplatePage extends ConsumerStatefulWidget {
  final MSXJCFuturesShareModel bean;
  final MSXFuturesShareType type;
  final MSXKlineMarketType coinType;
  // final String openPrice;
  // final String holdTime;

  const MSXFuturesShareTemplatePage(this.bean, this.type,
      // this.openPrice, this.holdTime,
      {Key? key, required this.coinType})
      : super(key: key);

  @override
  ConsumerState<MSXFuturesShareTemplatePage> createState() => MSX_FuturesShareTemplateState();
}

class MSX_FuturesShareTemplateState extends ConsumerState<MSXFuturesShareTemplatePage> {
  // 获取本地缓存
  // final _localDataStore = LocalDataStore();
  File? file;
  RiveWidgetController? controller;
  var showRive = true;
  bool checkBox = false;

  @override
  void setState(VoidCallback fn) {
    if (mounted) {
      super.setState(fn);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initRive();
    });
  }

  Future<void> _initRive() async {
    file = await File.asset(
      MsximageAsset.assetRivMsxRiveRibbon,
      riveFactory: Factory.rive,
    );
    controller = RiveWidgetController(file!);
    setState(() {});
    Future.delayed(const Duration(seconds: 2), () {
      setState(() {
        showRive = false;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    super.dispose();
    controller?.dispose();
    file?.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 350,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (controller != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                  height: 260,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                    color: context.cvColors().layerModel,
                  ),
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    kJCScreenUtil.sheetBottomPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: context.cvColors().divideSecondLine,
                          borderRadius: const BorderRadius.all(Radius.circular(MSXUIConstants.px_2)),
                        ),
                        height: MSXUIConstants.px_4,
                        width: MSXUIConstants.px_33,
                      ),
                      const SizedBox(height: 15),
                      _buildTitle(),
                      const SizedBox(height: 12),
                      // 判断显示单仓/多仓内容
                      widget.type != MSXFuturesShareType.multiple
                          ? _buildSingleContent()
                          : _buildMultipleContent(),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: () {
                          context.popHybrid();
                          showShareDialog(
                              coinType: widget.coinType,
                              context: context,
                              type: widget.type,
                              bean: widget.bean,
                              shareTime: DateTime.now().millisecondsSinceEpoch,
                              // 开仓价格
                              priceText: "--");
                        },
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                              color: context.cvColors().bgInversePrimary,
                              borderRadius: BorderRadius.circular(24)),
                          child: Center(
                            child: Text(
                              context.l10n().jc_share,
                              style: context.cvColors().textInverseMain.s16W400,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      MSXCheckboxView(
                        value: checkBox,
                        isCenter: true,
                        paddingTop: 0,
                        onChanged: (value) {

                          MSXMMKVUtil.setBool(profitAlertsIsOn, !value!);
                          setState(() {
                            checkBox = value;
                          });
                        },
                        title: context.l10n().no_tips_reset,
                        textStyle:
                            context.font14().copyWith(color: context.cvColors().textSecond),
                      ),
                    ],
                  )),
            ),
          // 加载绑定属性的动画
          if (controller != null && showRive)
            Positioned.fill(
                child: RiveWidget(
              controller: controller!,
              fit: Fit.fitHeight, // for responsive layouts
              // alignment: Alignment.bottomCenter,
              // layoutScaleFactor: 2,
            ))
        ],
      ),
    );
  }

  _buildTitle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "${widget.bean.value} ${widget.bean.buySymble}",
          style: context.cvColors().positive.s26W600,
        ),
        Text(
          " (${widget.bean.futuresRoiValue})",
          style: context.cvColors().positive.s16W500,
        )
      ],
    );
  }

  _buildSingleContent() {
    var bean = widget.bean;
    var positionText =
        "${bean.symbol.replaceAll("_", "/").toUpperCase()} ${bean.leverageLabel} ${bean.positionSideLabel}";
    var value =
        "${bean.value.replaceAll(RegExp(r'^[+-]'), "")} ${bean.buySymble} (${bean.futuresRoiValue})";
    var subText1 = "";
    var subText2 = "";
    var subText3 = "";
    if (bean.rawRoi <= Decimal.fromInt(20)) {
      subText1 = context.l10n().pre_share_content_11; // "恭喜，您的 "
      subText2 = context.l10n().pre_share_content_12; // " 经历 %1\$s，稳健收获 "
      subText3 = context.l10n().pre_share_content_13; // "。精准预测，分享这份洞察！"
    } else if (bean.rawRoi <= Decimal.fromInt(80)) {
      subText1 = context.l10n().pre_share_content_21; // "恭喜您! "
      subText2 = context.l10n().pre_share_content_22; // " 持仓 %1\$s，出色盈利 "
      subText3 = context.l10n().pre_share_content_23; // "。战绩太强了，晒一下！"
    } else {
      subText1 = context.l10n().pre_share_content_31; // "牛！您的 "
      subText2 = context.l10n().pre_share_content_32; // " 奋战 %1\$s，狂揽 "
      subText3 = context.l10n().pre_share_content_33; // "。神级操作，秀一下战绩！"
    }
    return RichText(
      textAlign: TextAlign.left,
      text: TextSpan(style: context.cvColors().textFirst.s14W400, children: [
        TextSpan(text: subText1),
        TextSpan(text: positionText, style: context.cvColors().textWarning.s14W600),
        // TextSpan(text: subText2.format([widget.holdTime])),
        TextSpan(text: subText2),
        TextSpan(text: value, style: context.cvColors().positive.s14W600),
        TextSpan(text: subText3),
      ]),
    );
  }

  Widget _buildMultipleContent() {
    var bean = widget.bean;
    var value =
        "${bean.value.replaceAll(RegExp(r'^[+-]'), "")} ${bean.buySymble} (${bean.futuresRoiValue})";
    var subText1 = context.l10n().pre_share_content_41; // "您平仓的 "
    var subText2 = context.l10n().pre_share_content_42; // " %1\$s 个仓位 "
    var subText3 = context.l10n().pre_share_content_43; // "总盈利 "
    var subText4 = context.l10n().pre_share_content_44; // "。出色的资产管理能力"

    return RichText(
      textAlign: TextAlign.left,
      text: TextSpan(style: context.cvColors().textFirst.s14W400, children: [
        TextSpan(text: subText1),
        TextSpan(
            text: subText2.format([bean.positions.toString()]),
            style: context.cvColors().textWarning.s14W600),
        TextSpan(text: subText3),
        TextSpan(text: value, style: context.cvColors().positive.s14W600),
        TextSpan(text: subText4),
      ]),
    );
  }
}
