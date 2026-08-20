import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCommonListErrorWidget extends StatelessWidget {
  const MSXCommonListErrorWidget(
      {super.key, this.errorImgPath, required this.onClick});

  final String? errorImgPath;
  final Function() onClick;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SvgPicture.asset(
            errorImgPath ?? MsximageAsset.assetSvgMsxWeb3IcWeb3Error,
            width: 100,
            height: 100,
          ),
          Text(
            context.l10n().load_error,
            style: context.color3Size12(),
          ),
          const SizedBox(
            height: 32,
          ),
          InkWell(
            onTap: onClick,
            child: Container(
              padding: const EdgeInsets.only(
                  left: 40, right: 40, top: 10, bottom: 10),
              decoration: BoxDecoration(
                color: context.cvColors().bgSecond,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                context.l10n().reload_again,
                style: context.font15(),
              ),
            ),
          )
        ],
      ),
    );
  }
}
