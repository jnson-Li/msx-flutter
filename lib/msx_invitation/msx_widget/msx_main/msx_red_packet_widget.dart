import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXRedPacketWidget extends StatelessWidget {
  const MSXRedPacketWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        context.push(MSXRouterManifest.redPacketMainPath);
      },
      child: Container(
        decoration: ShapeDecoration(
          color: context.cvColors().bgFirst,
          shadows: [
            BoxShadow(
                color: context.cvColors().blackShadow,
                offset: const Offset(2, 2),
                blurRadius: 1,
                spreadRadius: 0.0),
          ],
          shape: RoundedRectangleBorder(
              side:
                  BorderSide(width: 1, color: context.cvColors().blackWhiteA8),
              borderRadius: const BorderRadius.all(Radius.circular(10))),
        ),
        margin: const EdgeInsets.only(top: 15, left: 16, right: 16),
        padding: const EdgeInsets.fromLTRB(12, 16, 20, 16),
        child: Column(
          children: [
            Align(
                alignment: Alignment.centerLeft,
                child: Text(context.l10n().red_packet_send,
                    style: context.h3().copyWith(fontWeight: FontWeight.w600))),
            const SizedBox(
              height: 10,
            ),
            Row(
              children: [
                Expanded(
                    child: Text(
                  context.l10n().red_packet_get_reward,
                  style: TextStyle(
                      fontSize: 12,
                      color: context.cvColors().textSecond),
                )),
                const SizedBox(
                  width: 10,
                ),
                Image.asset(
                    context.asset("assets/invitation/red_packet_in_icon.webp"),
                    width: 62,
                    height: 57)
              ],
            ),
            const SizedBox(
              height: 8,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Image.asset(
                MsximageAsset.assetWebpMsxInvitationRedPacketArrowIcon,
                width: 34,
                height: 15,
              ),
            )
          ],
        ),
      ),
    );
  }
}
