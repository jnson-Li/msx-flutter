import 'package:flutter/material.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_web3_wallet/msx_widget/msx_row_two_button_widget2.dart';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_common_utils.dart';

import 'package:msx/msx_web3_wallet/msx_service/msx_web3_chain_service.dart';
import 'package:msx/msx_web3_wallet/msx_util/msx_round_img_utils.dart';

class MSXSignWalletConnectWidget extends StatelessWidget {
  final String message;
  final String? nonce;
  final String rawData;
  final int chainId;
  final String address;
  final String walletName;

  const MSXSignWalletConnectWidget(
      {super.key,
      required this.message,
      this.nonce,
      required this.rawData,
      required this.chainId,
      required this.address,
      required this.walletName});

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;
    final chainIcon = MSXChainService.ins.allChainInfo
        .firstWhere((element) => element.chainId == chainId)
        .icon;
    final chainName = MSXChainService.ins.allChainInfo
        .firstWhere((element) => element.chainId == chainId)
        .name;
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 2),
            child: InkWell(
              onTap: () {
                Navigator.pop(context, false);
              },
              child: Align(
                alignment: Alignment.topRight,
                child: Container(
                  height: 28,
                  width: 28,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    color: context.cvColors().bgFirst,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: size.height * 0.018),
          SvgPicture.asset(
            width: 62,
            height: 62,
            context.asset(MsximageAsset.assetSvgMsxWeb3IcWalletConnect, noDark: true),
          ),
          SizedBox(height: size.height * 0.015),
          Text(
            "Signature for website",
            style: context.font18().medium(),
          ),
          SizedBox(height: size.height * 0.008),
          Text(
            "https://www.juchain.org/en",
            style: context
                .font16()
                .regular()
                .copyWith(color: context.cvColors().blackWhiteA80),
          ),
          SizedBox(height: size.height * 0.01),
          Container(
              height: 30,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  MSXRoundedNetworkImage(
                    context: context,
                    imageUrl: chainIcon,
                    width: 32,
                    height: 32,
                  ),
                  SizedBox(
                    width: size.width * 0.02,
                  ),
                  Text(chainName,
                      style: context
                          .font16()
                          .medium()
                          .copyWith(color: context.cvColors().blackWhiteA80))
                ],
              )),
          SizedBox(height: size.height * 0.04),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Signature Information",
              style: context.font16().regular(),
            ),
          ),
          SizedBox(height: size.height * 0.01),
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
            child: Container(
              width: size.width,
              padding: EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                  border: Border.all(
                    color: context.cvColors().borderSubtle,
                  ),
                  borderRadius: BorderRadius.circular(12)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: RichText(
                        text: TextSpan(
                            children: _highlightMessage(
                                message: message, context: context))),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: size.height * 0.012,
                    ),
                    child: MSXCommonDividerLine(),
                  ),
                  Visibility(
                    visible: nonce!.isNotEmpty,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              SizedBox(
                                width: size.width * 0.2,
                                child: Text(
                                  "Nonce",
                                  style: context.font16().regular().copyWith(
                                      color: context.cvColors().blackWhiteA80),
                                ),
                              ),
                              SizedBox(
                                width: size.width * 0.5,
                                child: Text(nonce!),
                              )
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: size.height * 0.02,
                          ),
                          child: MSXCommonDividerLine(),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Raw data",
                          style: context.font16().regular().copyWith(
                              color: context.cvColors().blackWhiteA80),
                        ),
                        Icon(Icons.arrow_forward_ios,
                            size: 16, color: context.cvColors().blackWhiteA80)
                      ],
                    ),
                  )
                ],
              ),
            ),
          ),
          SizedBox(height: size.height * 0.01),
          Card(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 2,
            child: Container(
              width: size.width,
              padding: EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              decoration: BoxDecoration(
                  border: Border.all(
                    color: context.cvColors().borderSubtle,
                  ),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "My Account",
                    style: context
                        .font16()
                        .regular()
                        .copyWith(color: context.cvColors().blackWhiteA80),
                  ),
                  Row(
                    children: [
                      Text(
                        walletName,
                        style: context
                            .font16()
                            .regular()
                            .copyWith(color: context.cvColors().blackWhiteA60),
                      ),
                      SizedBox(
                        width: size.width * 0.01,
                      ),
                      Text(
                        MSXCommonUtils.formatLongString(address),
                        style: context
                            .font14()
                            .regular()
                            .copyWith(color: context.cvColors().blackWhiteA80),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Spacer(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MSXRowTwoButtonWidget2(
                rightBtnEnable: true,
                leftClick: () {
                  Navigator.pop(context, false);
                },
                rightTxt: context.l10n().confirm,
                rightClick: () {
                  Navigator.pop(context, true);
                },
              ),
            ),
          )
        ],
      ),
    );
  }

  List<TextSpan> _highlightMessage({
    required String message,
    required BuildContext context,
  }) {
    // Regex to detect URLs (simple version)
    final urlRegex = RegExp(r'((https?:\/\/)|(www\.))[^\s]+');
    final matches = urlRegex.allMatches(message);

    List<TextSpan> spans = [];
    int start = 0;

    for (final match in matches) {
      // Text before URL
      if (match.start > start) {
        spans.add(TextSpan(
          text: message.substring(start, match.start),
          style: context
              .font16()
              .copyWith(color: context.cvColors().blackWhiteA80),
        ));
      }

      // Highlighted URL
      spans.add(TextSpan(
        text: match.group(0),
        style: context
            .font16()
            .medium()
            .copyWith(color: context.cvColors().linkNormal),
      ));

      start = match.end;
    }

    // Remaining text
    if (start < message.length) {
      spans.add(TextSpan(
        text: message.substring(start),
        style:
            context.font16().copyWith(color: context.cvColors().blackWhiteA80),
      ));
    }

    return spans;
  }
}

