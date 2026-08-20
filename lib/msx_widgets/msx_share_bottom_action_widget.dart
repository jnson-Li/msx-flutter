import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXShareBottomActionWidget extends StatelessWidget {
  const MSXShareBottomActionWidget(
      {super.key, required this.onSave, required this.onShare});

  final VoidCallback onSave;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: context.cvColors().bgFirst,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(15),
          topRight: Radius.circular(15),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Center(
                child: Container(
                  height: MSXUIConstants.px_50,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.only(left: 30, right: 30),
                  child: Text(
                    context.l10n().jc_dialog_share_title,
                    style: context.font18(),
                  ),
                ),
              ),
              Positioned(
                  right: 20,
                  top: 8,
                  child: InkWell(
                    onTap: () {
                      context.popHybrid();
                    },
                    child: SvgPicture.asset(
                      context.assetNoDark(MsximageAsset.assetSvgMsxIconsClose),
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().iconFillColor, BlendMode.srcIn),
                    ),
                  )),
            ],
          ),
          const SizedBox(height: MSXUIConstants.px_12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              InkWell(
                onTap: onSave,
                child: Column(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius: BorderRadius.circular(24), // 圆角半径
                      ),
                      alignment: Alignment.center,
                      child: SvgPicture.asset(
                        MsximageAsset.assetSvgMsxIconsShareShareIcon,
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcATop),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.l10n().jc_save_pic,
                      style: context.font12().copyWith(
                          color: context.cvColors().textFirst),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: MSXUIConstants.px_50,
              ),
              InkWell(
                onTap: onShare,
                child: Column(
                  children: [
                    Container(
                      height: 48,
                      width: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.cvColors().bgSecond,
                        borderRadius: BorderRadius.circular(24), // 圆角半径
                      ),
                      child: SvgPicture.asset(
                        MsximageAsset.assetSvgMsxIconsShareSaveIcon,
                        width: 24,
                        height: 24,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textFirst,
                            BlendMode.srcATop),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.l10n().jc_share,
                      style: context.font12().copyWith(
                          color: context.cvColors().textFirst),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: MSXUIConstants.px_20),
        ],
      ),
    );
  }
}
