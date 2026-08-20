


import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dashed_underline_painter_vertial.dart';
import 'package:msx/msx_widgets/msx_dialogs/msx_common_dialog_header_widget.dart';
import 'package:go_router/go_router.dart';
typedef ConfirmCallback = Function();

Future showThirdPayBottomSheet(
    BuildContext context, String title,List<Widget> steps,ConfirmCallback callback, double? height) {
  return showModalBottomSheet(
      isScrollControlled: true,
      isDismissible: true,
      context: context,
      barrierColor: context.cvColors().toastBackground,
      backgroundColor: context.cvColors().bgFirst,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return MSXThirdPayBottomSheetDialog(
          title: title,
          steps: steps,
          callback: callback,
          height: height,
        );
      });
}


class MSXThirdPayBottomSheetDialog extends StatefulWidget {
  const MSXThirdPayBottomSheetDialog(
      {super.key, required this.title, required this.steps,this.callback,this.height});

  final String title;
  final double? height;
  final List<Widget> steps;
  final ConfirmCallback? callback;

  @override
  State<StatefulWidget> createState() {
    return MSX_SThirdPayBottomSheetDialogState();
  }
}

class MSX_SThirdPayBottomSheetDialogState
    extends State<MSXThirdPayBottomSheetDialog> {

  int countDown=3;

  @override
  void initState() {
    super.initState();
    _startCountDown();
  }
  @override
  Widget build(BuildContext context) {
    final contentHeight =
        widget.height ?? 0 + 60 + MediaQuery
            .of(context)
            .padding
            .bottom;

    return SafeArea(
      bottom: true,
      child: Padding(
        padding: MediaQuery
            .of(context)
            .viewInsets,
        child: Container(
          height: widget.height == null ? null : contentHeight,
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: context
                  .cvColors()
                  .bgFirst),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              MSXCommonDialogHeaderWidget(),
              SizedBox(height: 6,),
              if (widget.title.isNotEmpty) SizedBox(
                height: 48.0,
                child: Text(
                  widget.title,
                  style: context.h11().copyWith(
                      color: context
                          .cvColors()
                          .textFirst,
                      fontWeight: MSXFontWeightXT.medium),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 20, right: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 44.0,
                      child: Text(
                        context
                            .l10n()
                            .third_pay_need_finish_step,
                        style: context
                            .h3()
                            .copyWith(color: context
                            .cvColors()
                            .textThird),
                      ),
                    ),
                    Stack(
                      children: [
                        Positioned(
                          left: 24,
                          right: 0,
                          top: 40,
                          bottom: 40,
                          child: CustomPaint(
                            painter: MSXDashedUnderlinePainterVertial(
                              color: context
                                  .cvColors()
                                  .textDisable,
                              strokeHeight: 3,
                              dashheight: 3,
                              dashSpace: 2,
                            ),
                            size: const Size(1, double.infinity),
                          ),),
                        Column(
                          children: [
                            ...widget.steps,
                          ],
                        )

                      ],
                    ),
                    Visibility(
                      visible: widget.steps.length==3,
                      child:Padding(
                      padding: const EdgeInsets.only(top: 24.0),
                      child: Text(
                        context
                            .l10n()
                            .third_pay_unsupport_credit,
                        style: context.h4(),
                      ),
                    ))
                   ,
                    const SizedBox(
                      height: 24,
                    ),
                   MSXCommonButton(
                       context
                           .l10n()
                           .confirm + ' ${countDown}S',
                     onTap: (){
                       if (widget.callback != null) {
                         context.pop();
                         widget.callback!();
                       }
                     },
                   ),
                    const SizedBox(
                      height: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  void _startCountDown(){
    Future.delayed(Duration(seconds: 1),(){
      if(countDown<=0){
        if (widget.callback != null) {
          context.pop();
          widget.callback!();
          return;
        }
      }
      setState(() {
        countDown--;
        _startCountDown();
      });
    });
  }
}