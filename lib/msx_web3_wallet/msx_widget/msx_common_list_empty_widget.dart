import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCommonListEmptyWidget extends StatelessWidget {
  const MSXCommonListEmptyWidget(
      {super.key, this.emptyImgPath, this.emptyTitle, this.emptyContent, this.childWidget, this.callback,
      this.margTop = 120});

  final String? emptyImgPath;
  final String? emptyTitle;
  final String? emptyContent;
  final Widget? childWidget;
  final VoidCallback? callback;
  final double margTop;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
         SizedBox(
          height: margTop,
        ),
        SvgPicture.asset(
           emptyImgPath ??context.asset(MsximageAsset.assetSvgMsxWalletsWeb3EmptyList),
          width: 88,
          height: 88,
        ),
        Text(
          emptyTitle ?? context.l10n().has_not_deal,
          style: context
              .font14()
              .copyWith(color: context.cvColors().textThird),
        ),
        const SizedBox(
          height: 12,
        ),
        Container(
          padding: const EdgeInsets.only(left: 20, right: 20),
          child: Text(
            emptyContent ?? context.l10n().had_not_deal_content,
            textAlign: TextAlign.center,
            style: context
                .font14()
                .copyWith(color: context.cvColors().textThird),
          ),
        ),
        lastWidget(),
      ],
    );
  }

  Widget lastWidget(){
    return InkWell(
      onTap: callback,
      child: childWidget ?? const SizedBox(),
    );
  }
}
