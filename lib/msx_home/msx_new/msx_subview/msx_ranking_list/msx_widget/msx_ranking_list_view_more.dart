import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_constant.dart';

class MSXRankingListViewMore extends StatelessWidget {

  MSXRankingListViewMore({
    super.key, 
    required this.onTap,
    this.objId,
    this.objText,
  });

  final Function() onTap;
  final String? objId;
  final String? objText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        // 发送ViewMore点击埋点
        if (objId != null && objText != null) {
          MSXHomeEventsTracker.trackExploreCoinListClick(
            objId: objId!,
            objText: objText!,
            buttonName: 'ViewMore',
          );
        }
        // 执行原有的点击回调
        onTap();
      },
      child: Container(
        height: 32,
        decoration: BoxDecoration(
            color: context.cvColors().bgInput, borderRadius: BorderRadius.circular(6)),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              textAlign: TextAlign.center,
              context.l10n().see_more,
              style: context.cvColors().textFirst.s12W500,
            ),
          ],
        ),
      ),
    );
  }

}