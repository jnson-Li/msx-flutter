import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXAddIconWidget extends StatelessWidget {
  const MSXAddIconWidget({super.key, this.addClick});


  final VoidCallback? addClick;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: addClick,
      child: IntrinsicWidth(
        child: Container(
          height: 36,
          margin: const EdgeInsets.only(top: 12, bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: context.cvColors().divideSecondLine),
          ),
          child: Center(
            child: RichText(
              text: TextSpan(
                children: [
                  WidgetSpan(
                    child: SvgPicture.asset(
                      width: 16,
                      height: 16,
                      context.asset(MsximageAsset.assetSvgMsxWalletsWeb3Add2, noDark: true),
                      colorFilter: ColorFilter.mode(
                        context.cvColors().iconFillColor,
                        BlendMode.srcATop,
                      ),
                    ),
                  ),
                  const WidgetSpan(child: SizedBox(width: 2)),
                  TextSpan(
                    text: context.l10n().add_coin,
                    style: context.font14(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
