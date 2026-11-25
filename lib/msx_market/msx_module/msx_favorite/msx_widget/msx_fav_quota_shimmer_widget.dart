import 'package:flutter/material.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';

class MSXFavQuotaShimmerWidget extends StatelessWidget {
  const MSXFavQuotaShimmerWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const MSXSpotListSkeleton(
      showTabHeader: false,
    );
  }
}
