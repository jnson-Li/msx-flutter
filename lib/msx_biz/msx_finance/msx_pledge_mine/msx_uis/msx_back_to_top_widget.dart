import 'package:msx/msx_biz/msx_finance/msx_common/msx_finance_public_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXJCBackToTopWidget extends StatefulWidget {
  const MSXJCBackToTopWidget({
    super.key,
    required this.controller,
  });

  //
  final ScrollController controller;

  @override
  State<MSXJCBackToTopWidget> createState() => MSX_JCBackToTopWidgetState();
}

class MSX_JCBackToTopWidgetState extends State<MSXJCBackToTopWidget> {
  // 是否显示底部的按钮
  bool _isShowBackToTop = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_isScroll);
  }

  @override
  void dispose() {
    super.dispose();
    widget.controller.removeListener(_isScroll);
  }

  void _isScroll() {
    final bool toShow =
        widget.controller.offset > MediaQuery.of(context).size.height / 2;
    if (toShow ^ _isShowBackToTop) {
      setState(() {
        _isShowBackToTop = toShow;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
        bottom: MediaQuery.of(context).padding.bottom + 16,
        right: 16,
        child: Offstage(
          offstage: !_isShowBackToTop,
          child: GestureDetector(
            onTap: () {
              widget.controller.animateTo(0,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeIn);
            },
            child: Container(
              height: 46,
              width: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  // color: context.cvColors().bgFirst,
                  borderRadius: const BorderRadius.all(Radius.circular(23)),
                  boxShadow: [
                    BoxShadow(
                      color: context.cvColors().blackWhiteA8,
                      blurRadius: 2, // 阴影模糊程度
                      spreadRadius: 0, // 阴影扩散程度
                    ),
                  ]),
              child: SvgPicture.asset(
                context.assetNoDark(MsximageAsset.assetSvgMsxFinanceBackToTop),
                width: 46,
                height: 46,
              ),
            ),
          ),
        ));
  }
}
