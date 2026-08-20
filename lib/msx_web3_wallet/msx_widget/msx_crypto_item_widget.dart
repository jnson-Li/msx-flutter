import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:msx/msx_web3_wallet/msx_model/chain_info.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_number_utils.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:flutter_svg/svg.dart';

import 'package:msx/msx_web3_wallet/msx_model/web3_model.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXCryptoItemWidget extends StatefulWidget {
  bool showRigtIcon;
  TokenModel? model;
  String? walletAddress;
  ChainInfo? chainInfo;

  MSXCryptoItemWidget({this.showRigtIcon = false, this.model, this.walletAddress, this.chainInfo});

  @override
  State<StatefulWidget> createState() {
    return MSX_CryptoItemState();
  }
}

class MSX_CryptoItemState extends State<MSXCryptoItemWidget> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64.0,
      child: Row(
        children: [
          // SizedBox(
          //   height: 32,
          //   width: 32,
          //   child: MSXJCNetWorkImage(
          //     '',
          //     isCircle: true,
          //     fit: BoxFit.fill,
          //     placeholderWidget:
          //         SvgPicture.asset(MsximageAsset.assetSvgMsxFinanceIconCoin),
          //   ),
          // ),
          MSXRoundedNetworkImage(
            context: context,
            imageUrl: widget.model?.icon ?? "",
            width: 32,
            height: 32,
          ),
          const SizedBox(
            width: 12,
          ),
          Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  widget.model?.symbol ?? "",
                  style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w500),
                ),
                const SizedBox(
                  height: 2,
                ),
                Container(
                  height: 15,
                  padding: EdgeInsets.only(left: 4, right: 4,top: 1),
                  decoration: BoxDecoration(color: context.cvColors().bgThird,
                      borderRadius:BorderRadius.circular(4)),
                  child:Center(
                    child: Text(
                      widget.chainInfo?.chain ?? "",
                      style: context.font11().copyWith(color: context.cvColors().textSecond),
                    ),
                  ),
                )
              ]),
          Spacer(),
          Text(
            MSXNumberUtils.commonFormatNumber(input:widget.model?.tokenBalance ?? "",decimalDigits: 8),
            style: context.font16().copyWith(fontWeight: MSXFontWeightXT.w500),
          ),
          // SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxWeb3IcWeb3TradeAdd))
        ],
      ),
    );
  }
}
