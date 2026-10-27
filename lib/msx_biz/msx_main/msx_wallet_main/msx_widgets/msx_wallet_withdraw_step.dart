import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_enum/msx_wallet_type_enum.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_spot_detail_model.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_shared/msx_components/msx_Tag/msx_commom_index.dart';
import 'package:intl/intl.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWalletWithdrawStep extends StatefulWidget {
  final MSXWalletsBillWithdrawDetailModel detailModel;

  const MSXWalletWithdrawStep({super.key, required this.detailModel});

  @override
  State<StatefulWidget> createState() {
    return MSXWalletWithdrawStepState();
  }
}

class MSXWalletWithdrawStepState extends State<MSXWalletWithdrawStep> {
  late MSXWalletsBillWithdrawDetailModel withdrawDetail;
  List<MSXWithdrawStatus> stepList = [];
  int isAllowUrge = 0;
  int isUrge = 0;
  bool haveRequest = false;

  @override
  void initState() {
    super.initState();
  }

  dealStepAmount() {
    withdrawDetail = widget.detailModel;
    int isAuditAgain = withdrawDetail.isAuditAgain ?? 0;
    if (!haveRequest) {
      isUrge = withdrawDetail.isUrge ?? 0;
    }
    isAllowUrge = withdrawDetail.isAllowUrge ?? 0;

    stepList = [];
    if (withdrawDetail.type == 1) {
      if (isAuditAgain == 0) {
        stepList.addAll([
          MSXWithdrawStatus.submit,
          MSXWithdrawStatus.audit,
          MSXWithdrawStatus.success,
        ]);
      } else {
        stepList.addAll([
          MSXWithdrawStatus.submit,
          MSXWithdrawStatus.audit,
          MSXWithdrawStatus.review,
          MSXWithdrawStatus.success,
        ]);
      }
    } else {
      if (isAuditAgain == 0) {
        stepList.addAll([
          MSXWithdrawStatus.submit,
          MSXWithdrawStatus.audit,
          MSXWithdrawStatus.transferCoin,
          MSXWithdrawStatus.success,
        ]);
      } else {
        stepList.addAll([
          MSXWithdrawStatus.submit,
          MSXWithdrawStatus.audit,
          MSXWithdrawStatus.review,
          MSXWithdrawStatus.transferCoin,
          MSXWithdrawStatus.success,
        ]);
      }
    }
  }
   // TODO: 更改 进度条的样式
  @override
  Widget build(BuildContext context) {
    dealStepAmount();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(
          height: 20,
        ),
        Padding(
          padding: const EdgeInsetsGeometry.fromLTRB(16,0,0,0),
          child: Text(
            context.l10n().wallet_withdraw_can_amount_title,
            style: context.h4(),
          ),
        ),
        const SizedBox(
          height: 4,
        ),
        Padding(
          padding: const EdgeInsetsGeometry.fromLTRB(16,0,0,0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Text(
                (withdrawDetail.getWithdrawAmount()).toDecimalString() ?? '',
                style: context.display3().copyWith(fontWeight: MSXFontWeightXT.medium2),
              ),
              const SizedBox(
                width: 4,
              ),
              Text(
                (withdrawDetail.currency ?? '').toUpperCase(),
                style: context.display3().copyWith(fontWeight: MSXFontWeightXT.medium2),
              ),
            ],
          ),
        ),
        const SizedBox(
          height: 20,
        ),
        Container(
          height: 1,
          color: context.cvColors().inputBackground,
        ),
        getStepView(),
      ],
    );
  }

  Widget getStepView() {
    int statusValue = withdrawDetail.status ?? -1;
    MSXWithdrawStatus current = MSXWithdrawStatusExtension.value(statusValue);
    if (current == MSXWithdrawStatus.hasAudit) {
      current = MSXWithdrawStatus.transferCoin;
    }
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
      color: context.cvColors().bgFirst,
      child: SizedBox(
        width: 200,
        child: Column(
          children: stepList.map((e) => getStepItem(e, current)).toList(),
        ),
      )
    );
  }

  prodWithdrawContent() {
    showBasicDialog(
        context: context,
        title: context.l10n().tips,
        content: context.l10n().withdraw_apply_prod_tips,
        positiveText: context.l10n().jc_sure);
  }

  prodWithdrawRequest() {
    MSXWalletRepository().withdrawUrge(withdrawDetail.id ?? '').then((value) {
      setState(() {
        haveRequest = true;
        isUrge = 1;
      });
      prodWithdrawContent();
    }, onError: (error) {});
  }

  Widget getStepItem(MSXWithdrawStatus status, MSXWithdrawStatus current) {
    int index = stepList.indexOf(status);
    int currentIndex = stepList.indexOf(current);

    bool isMore = currentIndex >= index;
    bool isLessCurrent = index < currentIndex;

    switch (status) {
      case MSXWithdrawStatus.submit:
        var date = DateTime.fromMillisecondsSinceEpoch(
            withdrawDetail.createdTimes ?? 0);
        var formatter = DateFormat('yyyy/MM/dd HH:mm:ss');
        String saveData = formatter.format(date);
        return Row(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 4),
                  child: SvgPicture.asset(
                      isMore
                          ? MsximageAsset.assetSvgMsxQuotaSelectIcon
                          : MsximageAsset.assetSvgMsxQuotaUnselectIcon,
                      width: 24,
                      height: 24,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textFirst,
                          BlendMode.srcATop)),
                ),
                Container(
                  height: 50,
                  width: 2,
                  color: isLessCurrent
                      ? context.cvColors().textFirst
                      : context.cvColors().buttonDisabledColor,
                )
              ],
            ),
            const SizedBox(
              width: 20,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(status.text(context),
                    style: context.h3().copyWith(
                          fontWeight: MSXFontWeightXT.medium2,
                        )),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  saveData,
                  style: context.h4(),
                )
              ],
            ),
          ],
        );
      case MSXWithdrawStatus.audit:
        Widget auditWidget = const SizedBox();
        if (isAllowUrge == 1) {
          if (isUrge == 1) {
            auditWidget = Text(
              context.l10n().withdraw_apply_prod_finish,
              style: context.h4(),
            );
          } else {
            auditWidget = InkWell(
              onTap: () {
                prodWithdrawRequest();
              },
              child: Text(
                context.l10n().withdraw_apply_prod,
                style: context.h4().copyWith(
                    color: context.cvColors().main,
                    decoration: TextDecoration.underline,
                    decorationColor: context.cvColors().main),
              ),
            );
          }
        }

        return Row(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 4),
                  child: MSXCommomIndex(index: index.toString(),isReach: isMore)
                ),
                Container(
                  height: 50,
                  width: 2,
                  color: isLessCurrent
                      ? context.cvColors().mainA40
                      : context.cvColors().blackWhiteA8,
                )
              ],
            ),
            const SizedBox(
              width: 20,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(status.text(context),
                    style: context.h3().copyWith(
                          fontWeight: MSXFontWeightXT.medium2,
                        )),
                const SizedBox(
                  height: 2,
                ),
                auditWidget
              ],
            ),
          ],
        );
      case MSXWithdrawStatus.review:
        return Row(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 4),
                    child: MSXCommomIndex(index: index.toString(),isReach: isMore)
                ),
                Container(
                  height: 50,
                  width: 2,
                  color: isLessCurrent
                      ? context.cvColors().mainA40
                      : context.cvColors().blackWhiteA8,
                )
              ],
            ),
            const SizedBox(
              width: 20,
            ),
            InkWell(
              onTap: () {
                showBasicDialog(
                    context: context,
                    title: context.l10n().tips,
                    content: context.l10n().withdraw_apply_review_tips,
                    positiveText: context.l10n().jc_sure);
              },
              child: Row(
                children: [
                  Text(status.text(context),
                      style: context.h3().copyWith(
                            fontWeight: MSXFontWeightXT.medium2,
                          )),
                  const SizedBox(
                    width: 4,
                  ),
                  SvgPicture.asset(
                      width: 16,
                      height: 16,
                      context.asset(
                        MsximageAsset.assetSvgMsxWalletsApplyRechargeQuestion,
                      ))
                ],
              ),
            ),
          ],
        );
      case MSXWithdrawStatus.transferCoin:
        return Row(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              children: [
                Padding(
                    padding: const EdgeInsets.only(top: 2, bottom: 4),
                    child: MSXCommomIndex(index: index.toString(),isReach: isMore)
                ),
                Container(
                  height: 50,
                  width: 2,
                  color: isLessCurrent
                      ? context.cvColors().mainA40
                      : context.cvColors().blackWhiteA8,
                )
              ],
            ),
            const SizedBox(
              width: 20,
            ),
            Text(status.text(context),
                style: context.h3().copyWith(
                      fontWeight: MSXFontWeightXT.medium2,
                    )),
          ],
        );
      case MSXWithdrawStatus.success:
        return Row(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 4),
                child: MSXCommomIndex(index: index.toString(),isReach: isMore)
            ),
            const SizedBox(
              width: 20,
            ),
            Text(status.text(context),
                style: context.h3().copyWith(
                      fontWeight: MSXFontWeightXT.medium2,
                    )),
          ],
        );

      default:
        return Container();
    }
  }
}
