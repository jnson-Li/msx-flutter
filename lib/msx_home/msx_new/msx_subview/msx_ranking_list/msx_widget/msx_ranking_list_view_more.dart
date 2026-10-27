import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_home/msx_new/msx_track/msx_home_events_tracker.dart';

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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Container(
          height: 40,
          width: double.infinity,
          decoration: BoxDecoration(
            color: context.cvColors().btnSoft,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            context.l10n().see_more,
            textAlign: TextAlign.center,
            style: context.cvColors().textFirst.s14W500.copyWith(height: 1.3),
          ),
        ),
      ),
    );
  }

}