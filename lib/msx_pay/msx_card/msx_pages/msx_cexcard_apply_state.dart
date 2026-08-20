
import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/generated/jc_assets.dart';

import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';

class MSXCardApplyComplete extends StatefulWidget{
  @override
  State<StatefulWidget> createState() {
    return MSX_JuCardApplyCompleteState();
  }
}


class MSX_JuCardApplyCompleteState extends State<MSXCardApplyComplete>{
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.cvColors().bgFirst,
      appBar: MSXJCAppBar(),
      body: _applyStateWidget(),
    );
  }

  Widget _applyStateWidget(){
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(height: 40,width: double.infinity,),
        SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxJucardJcApplySuccess),height: 64,width: 64,),
        SizedBox(height: 16,),
        Text(context.l10n().jucard_commit_success,style: context.font16().copyWith(
          fontWeight: MSXFontWeightXT.w500
        ),),
        SizedBox(height: 8,),
        Text(context.l10n().jucard_apply_progress_des,style: context.font14().copyWith(
            fontWeight: MSXFontWeightXT.w400,
            color: context.cvColors().textThird
        ),),
        SizedBox(height: 24,),
        Container(
          width: 156,
          height: 44,
          decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1000,),
            border: Border.all(
              color: context.cvColors().borderStrong,
              width: 1,
            ),
        ),
        child: InkWell(
          onTap: (){
            MSXCardRouters.startJuCardApplyRecords(context);
          },
          child: Center(
             child: Text(context.l10n().jucard_apply_mine,style: context.font16().copyWith(
              fontWeight: MSXFontWeightXT.w500,
              color: context.cvColors().textFirst
            ),),
          ),
        ),
        )
    ],);
    
  }
  
}