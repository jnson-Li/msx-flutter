import 'package:msx/msx_apis/msx_third_pay/msx_pay_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';

typedef ToPayFuncation=Function(String orderId);

class MSXBuyCoinPartnersItemView extends StatelessWidget {
  const MSXBuyCoinPartnersItemView(
      {super.key,
     required this.orderId,
      required this.coinName,
      required this.time,
      required this.amount,
      required this.fiatUnit,
      required this.count,
      required this.crptoUnit,
      required this.status,
      required this.itemTap,
      required this.type,
      required this.symbol,
      required this.dealType,
      required this.channel,
      this.toPayFuncation
      });

  final String orderId;
  final String dealType;
  final String coinName;
  final String time;
  final String amount;
  final String fiatUnit;
  final String count;
  final String crptoUnit;
  final String status;
  final String symbol;
  final String channel;

  //1：场外交易 2：第三方支付
  final int type;
  final VoidCallback itemTap;
  final ToPayFuncation? toPayFuncation;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        //跳转详情页面
        itemTap.call();
      },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8,),
            getRowTemplate(context,context.l10n().wallet_fiat_order_id,orderId),
            getRowTemplate(context,context.l10n().time,time),
            getRowTemplate(context,context.l10n().third_party_channels,channel),
            Padding(
                padding: const EdgeInsets.only(left: 20.0,right: 20.0,top: 8),
                child: SizedBox(
                  height: 24.0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(context.l10n().jc_type,
                        style: context.font14().copyWith(
                            color: context.cvColors().textThird
                        ),
                      ),
                      Text("buy" == dealType.toLowerCase()
                          ? context.l10n().asset_seed_buy
                          : context.l10n().asset_seed_sell,
                        style: context.font14().copyWith(
                            color:"buy" == dealType.toLowerCase()? context.cvColors().green: context.cvColors().red
                        ),)
                    ],
                  ),
                ),
              ),

            getRowTemplate(context,context.l10n().jc_amounts,'${count} ${crptoUnit}'),
            getRowTemplate(context,context.l10n().jc_money,'${amount} ${fiatUnit}'),
            getRowTemplate(context,context.l10n().finance_order_status,getOrderStat(context,status)),
            toPay(context,status,orderId),
            const SizedBox(height: 16,),
            const MSXCommonDividerLine()
          ],
        ),

    );
  }

  Widget toPay(BuildContext context,String status,String orderId){
    bool isShowToPay=status.toUpperCase()=='PENDING';
    if(isShowToPay){
      return InkWell(
        onTap: (){
          if(toPayFuncation!=null) {
            toPayFuncation!(orderId);
          }
        },
        child: Padding(
          padding: const EdgeInsets.only(top: 8.0,left:20,right: 20.0),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.cvColors().bgSecond,
                    borderRadius: BorderRadius.circular(1000),
                  ),
                  child: Center(child: Text(
                                context.l10n().to_pay,style: context.font13().copyWith(
                                color: context.cvColors().textFirst,
                                fontWeight: MSXUIConstants.fontWeight500
                  ),)),
                ),
              )
            ],
          ),
        ),
      );
    }
    return Container();
  
  }

  String getOrderStat(BuildContext context,String status){
    if(status.toLowerCase()==MSXThirdPayStatus.PENDING.value){
      return context.l10n().wallet_deposit_pending;
    }else if(status.toLowerCase()==MSXThirdPayStatus.COMPLETED.value){
      return context.l10n().otc_order_pay_status_three;
    }else if(status.toLowerCase()==MSXThirdPayStatus.FAILED.value){
      return  context.l10n().closed;
    }
    return context.l10n().closed;
  }

  Widget getRowTemplate(BuildContext context,String title,String value){
    return Padding(
        padding: const EdgeInsets.only(left: 20.0,right: 20,top: 8),
        child: SizedBox(
          height: 24.0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title,
                style: context.font14().copyWith(
                    color: context.cvColors().textThird
                ),
              ),
              Text(value,
                style: context.font14().copyWith(
                    color: context.cvColors().textFirst
                ),)
            ],
          ),
        ),
      );
  }
}
