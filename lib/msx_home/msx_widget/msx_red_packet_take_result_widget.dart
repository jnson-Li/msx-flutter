import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';

Future<dynamic> showJuBitRedPacketTakeResultDialog(BuildContext context,
    {required MSXRedPacketTakeResultState state,
    String? amount,
    String? failureReason,
    VoidCallback? onFinanceDetail}) {
  return showDialog(
    context: context,
    builder: (context) {
      return Center(
        child: MSXRedPacketTakeResultWidget(
          state: state,
          amount: amount,
          failureReason: failureReason,
          onFianceDetail: onFinanceDetail,
        ),
      );
    },
  );
}

enum MSXRedPacketTakeResultState {
  /// 成功
  success,

  /// 受限
  limit,

  /// 已领完
  empty,

  /// 过期
  expire,

  /// 重复领取
  repeat,

  /// 未定义
  unknow;

  String imagePath(BuildContext context) {
    switch (this) {
      case MSXRedPacketTakeResultState.success:
        return context.asset(MsximageAsset.assetWebpMsxHomeRedPacketTakeSuccess,
            noDark: true);
      case MSXRedPacketTakeResultState.limit:
        return context.asset(MsximageAsset.assetWebpMsxHomeRedPacketLimitError,
            noDark: true);
      case MSXRedPacketTakeResultState.empty:
        return context.asset(MsximageAsset.assetWebpMsxHomeRedPacketEmptyError,
            noDark: true);
      case MSXRedPacketTakeResultState.expire:
        return context.asset(MsximageAsset.assetWebpMsxHomeRedPacketExpireError,
            noDark: true);
      case MSXRedPacketTakeResultState.repeat:
        return context.asset(MsximageAsset.assetWebpMsxHomeRedPacketRepeatError,
            noDark: true);
      case MSXRedPacketTakeResultState.unknow:
        return context.asset('assets/home/red_packet_expire_error.png',
            noDark: true);
    }
  }
}

class MSXRedPacketTakeResultWidget extends StatelessWidget {
  const MSXRedPacketTakeResultWidget({
    super.key,
    required this.state,
    this.amount,
    this.failureReason,
    this.onFianceDetail,
  });

  final MSXRedPacketTakeResultState state;

  final String? amount;

  final String? failureReason;

  final VoidCallback? onFianceDetail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(10)),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Offstage(
                  offstage: state != MSXRedPacketTakeResultState.success,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          context.l10n().red_packet_congratulation,
                          textAlign: TextAlign.center,
                          style: context.h3().copyWith(
                              color: context.cvColors().textDisable),
                        ),
                        const SizedBox(height: 9),
                        Text(
                          amount ?? '-',
                          style: context
                              .display3()
                              .copyWith(fontWeight: MSXFontWeightXT.medium),
                        )
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image(
                      width: 165,
                      image: AssetImage(
                        state.imagePath(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state == MSXRedPacketTakeResultState.success
                          ? context.l10n().red_packet_get_succeed_tips
                          : failureReason ?? '-',
                      textAlign: TextAlign.center,
                      style: context.h3().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                  ],
                ),
                SizedBox(
                    height: state == MSXRedPacketTakeResultState.success ? 7 : 32),
                InkWell(
                  onTap: () {
                    context.popHybrid();
                    if (state == MSXRedPacketTakeResultState.success) {
                      onFianceDetail?.call();
                    }
                  },
                  child: Container(
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: context.cvColors().main,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      state == MSXRedPacketTakeResultState.success
                          ? context.l10n().recharge_fast_look_now
                          : context.l10n().confirm,
                      style: context.h7().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium),
                    ),
                  ),
                )
              ],
            ),
            Positioned(
              top: 0,
              right: 0,
              child: Offstage(
                offstage: state != MSXRedPacketTakeResultState.success,
                child: InkWell(
                  onTap: () {
                    context.popHybrid();
                  },
                  child: SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxHomeClose, noDark: true),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                      context.cvColors().blackWhite,
                      BlendMode.srcATop,
                    ),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
