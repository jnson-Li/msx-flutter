import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_widgets/msx_image.dart';

class MSXWalletsRechargeAd extends StatefulWidget {
  final MSXHomeAppFloatAd ad;
  const MSXWalletsRechargeAd({super.key, required this.ad});

  @override
  State<StatefulWidget> createState() {
    return MSX_WalletsRechargeAd();
  }
}

class MSX_WalletsRechargeAd extends State<MSXWalletsRechargeAd> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 24, start: 16, end: 16, bottom: 30),
      child: AspectRatio(
        aspectRatio: 343 / 88.0,
        child: InkWell(
          onTap: () {
             pushTo(context, uri: widget.ad.link);
          },
          child: Container(
            clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                  color: context.cvColors().bgIconBg,
                  borderRadius: BorderRadius.circular(5)),
              child: MSXJCNetWorkImage(
                fit: BoxFit.fitWidth,
                widget.ad.imgFormatUrl ?? '',
                placeholderWidget: Container(
                  color: context.cvColors().bgInputBoxBg,
                ),
              ),
          ),
        ),
      ),
    );
  }
}
