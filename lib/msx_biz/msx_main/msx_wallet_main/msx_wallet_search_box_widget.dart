import 'package:dartx/dartx.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

/// 搜索框组件
class MSXWalletSearchBoxWidget extends StatefulWidget {
  final double? width; // 宽度
  final double? height; // 高度
  final ValueChanged<String>? onEditingComplete; // 编辑完成的事件回调
  final ValueChanged<String>? onCleanComplete; // 清除输入框事件回调
  final String? hintText; // 输入提示

  const MSXWalletSearchBoxWidget(
      {Key? key,
      this.height,
      this.width,
      this.hintText,
      this.onEditingComplete,
      this.onCleanComplete})
      : super(key: key);

  @override
  State<MSXWalletSearchBoxWidget> createState() => MSXWalletSearchWidgetState();
}

class MSXWalletSearchWidgetState extends State<MSXWalletSearchBoxWidget> {
  bool showClean = false;

  var controller = TextEditingController();
  bool _isExpan=false;
  double seachWidth=MSXUIConstants.px_28;
  bool animateing=false;
  @override
  void initState() {
    super.initState();
  }

  /// 清除查询关键词
  clearKeywords() {
    controller.text = "";
    widget.onCleanComplete?.call("");
    setState(() {
      animateing=true;
      showClean = false;
      _isExpan=false;
      seachWidth=MSXUIConstants.px_28;
    });
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
        duration: Duration(milliseconds: 800),
        curve: Curves.easeInOut,
        width: seachWidth,
        height: MSXUIConstants.px_28,
        alignment: Alignment.center,
        onEnd: (){
          setState(() {
            animateing=false;
            if(seachWidth==MSXUIConstants.px_28){
              _isExpan=false;
            }else{
              _isExpan = true;
            }
          });
        },
        decoration:
        _isExpan||animateing?BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(14)):null,
        child: [
          InkWell(
            onTap: (){
              setState(() {
                animateing=true;
                _isExpan=true;
                seachWidth=MSXUIConstants.px_150;
              });
            },
            child:Padding(
              padding: EdgeInsets.only(left: MSXUIConstants.px_8),
              child: SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsIconSearch, noDark: true),
                  width: MSXUIConstants.px_20,
                  height: MSXUIConstants.px_20,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textSecond, BlendMode.srcIn)),
            ),
          ),
          Expanded(
            child: _isExpan?Padding(
              padding: const EdgeInsets.only(bottom: 1.0),
              child: TextField(
                  controller: controller,
                  textAlignVertical: TextAlignVertical.center,
                  style: context.font14().copyWith(
                      fontWeight: FontWeight.w500,
                      height: 1.5,
                      color: context.cvColors().textFirst),
                  cursorHeight: 14,
                  decoration: InputDecoration(
                    hintText: widget.hintText ?? "",
                    hintStyle:context.cvColors().textThird.s12W500,
                    contentPadding: const EdgeInsets.all(0),
                    border: const OutlineInputBorder(borderSide: BorderSide.none),
                  ),
                  //搜索
                  onChanged: (value) {
                    widget.onEditingComplete?.call(controller.text);
                    setState(() {
                      if (controller.text.toString().isNotNullOrBlank) {
                        showClean = true;
                      } else {
                        showClean = false;
                      }
                    });
                  },
                  //搜索完成点击
                  onEditingComplete: () {
                    widget.onEditingComplete?.call(controller.text);
                  }),
            ):Container(),
          ),
          if (showClean || controller.text.toString().isNotNullOrBlank)
           InkWell(
                child: Padding(
                  padding: const EdgeInsets.only(right: MSXUIConstants.px_8),
                  child: SvgPicture.asset(
                    MsximageAsset.assetSvgMsxIconsSearchCleanIcon,
                    width: MSXUIConstants.px_20,
                    height:  MSXUIConstants.px_20,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird, BlendMode.srcATop),
                  ),
                ),
                onTap: clearKeywords,
              ),
        ].intoRow(
          crossAxisAlignment: CrossAxisAlignment.center
        ));
  }

}
