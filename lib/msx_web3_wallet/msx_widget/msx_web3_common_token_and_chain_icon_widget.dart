import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';

class MSXWeb3CommonTokenAndChainIconWidget extends StatelessWidget {

  final String? tokenLogUrl;
  final bool? chainLogVisible;
  final String? chainLogUrl;

  const MSXWeb3CommonTokenAndChainIconWidget({super.key,
    required this.tokenLogUrl,
    required this.chainLogVisible,
    required this.chainLogUrl});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        MSXRoundedNetworkImage(
          context: context,
          imageUrl: tokenLogUrl,
          width: 30,
          height: 30,
          hasBorder: true,
        ),
        Visibility(
            visible: chainLogVisible == null ? true : chainLogVisible!,
            child: Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      color: context.cvColors().white),
                  padding: const EdgeInsets.all(1),
                  child: MSXRoundedNetworkImage(
                    context: context,
                    imageUrl: chainLogUrl,
                    width: 12,
                    height: 12,
                  ),
                ))),
      ],
    );
  }
}