import 'package:flutter/material.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_ui/msx_widgets/msx_spot_list_skeletion.dart';

class MSXSpotQuotaShimmerWidget extends StatelessWidget {
  const MSXSpotQuotaShimmerWidget({
    Key? key,
    this.isPopup = false,
  }) : super(key: key);

  final bool isPopup;

  @override
  Widget build(BuildContext context) {
    return MSXSpotListSkeleton(isPopup: isPopup);
  }
}
