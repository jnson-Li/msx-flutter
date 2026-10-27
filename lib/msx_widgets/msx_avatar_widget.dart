import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_user_head_widget.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';

class MSXAvatarWidget extends StatefulWidget {
  const MSXAvatarWidget({super.key, this.size = 48, this.avatar, this.isSelf = true});

  final double size;
  final String? avatar;
  final bool isSelf;

  @override
  State<MSXAvatarWidget> createState() => MSX_JcAvatarWidgetState();
}

class MSX_JcAvatarWidgetState extends State<MSXAvatarWidget> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    String headImgUrl = '';
    if (widget.isSelf) {
      headImgUrl = MSXUserInfoManager().getUserInfo()?.headImgUrl ?? (widget.avatar ?? '');
    } else {
      headImgUrl = widget.avatar ?? '';
    }

    return Stack(
      children: [
        Visibility(
          visible: headImgUrl.isNotEmpty,
          child: MSXUserHeadWidget(
            imageUrl: headImgUrl,
            size: widget.size,
          ),
        ),
        Visibility(
          visible: headImgUrl.isEmpty,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child:
            SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxUserHeadDefault),colorFilter: ColorFilter.mode(
            context.cvColors().textSecond, BlendMode.dstIn)),
          ),
        ),
      ],
    );
  }
}
