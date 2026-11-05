import 'dart:io';

import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_upgrade/msx_localization_utils.dart';
import 'package:msx/msx_pay/msx_card/msx_common/msx_commons_params.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';
import 'package:msx/msx_pay/msx_card/msx_repository/msx_cexcard_repository.dart';

class MSXCardApplyRecords extends StatefulWidget {

  const MSXCardApplyRecords({super.key});


  @override
  State<StatefulWidget> createState() {
    return MSX_JuCardApplyRecordsState();
  }

}

class MSX_JuCardApplyRecordsState extends State<MSXCardApplyRecords> {
  List<MSXCardState>? _mMSXCardState;
  @override
  void initState() {
    super.initState();
    reqeustApplyStatus();
  }

  void reqeustApplyStatus(){
    MSXLoading.show();
    MSXCardRepository().requestMSXCardState(MSXUserInfoManager().userId??'').then((value){
      MSXLoading.dismiss();
      setState(() {
        _mMSXCardState=value;
      });
    }).onError((error,stackTree){
      MSXLoading.dismiss();
    });

  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context
          .cvColors().bgFirst,
      appBar: MSXJCAppBar(title: context.l10n().msx_card_apply_mine,),
      body: _applyRecords(),
    );
  }

  ///申请记录
  Widget _applyRecords() {
    return Padding(
      padding: EdgeInsets.only(top: 16.0,left: 16,right: 16,bottom: Platform.isIOS ? 36 : 20),
      child: ListView.builder(
          itemCount: _mMSXCardState?.length??0,
          itemBuilder: (BuildContext context,int index){
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: _recordItem(index),
            );
          }),
    );
  }

  Widget _recordItem(int index) {
    return InkWell(
      onTap: (){
        MSXCardState? mMSXCardState = _mMSXCardState?[index];
        //申请通过
        if(mMSXCardState?.status==MSX_CARD_STATUS_ACTIVE){
          MSXCardRouters.startMSXCardApplySuccess(context,mMSXCardState?.applicationId??'');
          return;
        }
        if(mMSXCardState?.status==MSX_CARD_STATUS_REJECTED||mMSXCardState?.status==MSX_CARD_STATUS_PLATFORM_REJECTED){
          String rejectReason = mMSXCardState?.rejectReason?? context.l10n().msx_card_apply_failed_hint;
          var value = MSXLocalizationUtils.getString(context, rejectReason);
          MSXCardRouters.startMSXCardApply(context,status: mMSXCardState?.status,applicationId: mMSXCardState?.applicationId,hint: value);
        }else{
          MSXCardRouters.startMSXCardApply(context,status: mMSXCardState?.status,applicationId: mMSXCardState?.applicationId,hint: '');

        }
      },
      child: Container(
        padding: const EdgeInsets.all(16.0),
        width: double.infinity,
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MSXUIConstants.px_8),
            border: Border.all(width: 1, color: context
                .cvColors()
                .borderGutter)
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n().msx_card_virtual_card, style: context.font16().copyWith(
                          fontWeight: MSXFontWeightXT.w700
                      ),),
                      const SizedBox(width: 4,),
                      Container(
                        padding: const EdgeInsets.only(left: MSXUIConstants.px_4,
                            top: MSXUIConstants.px_1,
                            bottom: MSXUIConstants.px_1,
                            right: MSXUIConstants.px_4),
                        decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            color:_getMSXCardStatusColorBg(index) ),
                        child: Padding(
                          padding: const EdgeInsets.only(left: 2.0,right: 2.0,top: 2.0,bottom: 1.0),
                          child: Text(_getMSXCardStatusText(index), style: context.font10().copyWith(
                              color: _getMSXCardStatusColorText(index)
                          ),),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 4,),
                  Text(_mMSXCardState?[index].updatedAt??'', style: context.font12().copyWith(
                      color: context
                          .cvColors()
                          .textThird
                  ))
                ],
              ),
            ),
            SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon),height: 12,width: 12,)
          ],
        ),
      ),
    );
  }

  String _getMSXCardStatusText(int index){
    if(_mMSXCardState?[index].status==MSX_CARD_STATUS_INIT||_mMSXCardState?[index].status==MSX_CARD_STATUS_APPROVED){
      return context.l10n().msx_card_appling;
    }else if(_mMSXCardState?[index].status==MSX_CARD_STATUS_REJECTED||_mMSXCardState?[index].status==MSX_CARD_STATUS_PLATFORM_REJECTED){
      return context.l10n().msx_card_apply_fail;
    }else if(_mMSXCardState?[index].status==MSX_CARD_STATUS_ACTIVE){
      return context.l10n().otc_application_passed;
    }
    return context.l10n().msx_card_appling;
  }


  Color _getMSXCardStatusColorBg(int index){
    if(_mMSXCardState?[index].status==MSX_CARD_STATUS_INIT||_mMSXCardState?[index].status==MSX_CARD_STATUS_APPROVED){
      return context.cvColors().orangeA10;
    }else if(_mMSXCardState?[index].status==MSX_CARD_STATUS_REJECTED||_mMSXCardState?[index].status==MSX_CARD_STATUS_PLATFORM_REJECTED){
      return context.cvColors().redA10;
    }else if(_mMSXCardState?[index].status==MSX_CARD_STATUS_ACTIVE){
      return context.cvColors().greenA10;
    }
    return context.cvColors().orangeA10;
  }
  Color _getMSXCardStatusColorText(int index){
    if(_mMSXCardState?[index].status==MSX_CARD_STATUS_INIT||_mMSXCardState?[index].status==MSX_CARD_STATUS_APPROVED){
      return context.cvColors().orange;
    }else if(_mMSXCardState?[index].status==MSX_CARD_STATUS_REJECTED||_mMSXCardState?[index].status==MSX_CARD_STATUS_PLATFORM_REJECTED){
      return context.cvColors().red;
    }else if(_mMSXCardState?[index].status==MSX_CARD_STATUS_ACTIVE){
      return context.cvColors().green;
    }
    return context.cvColors().orange;
  }
}
