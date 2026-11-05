import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/msx_pay/msx_widgets/msx_keyboard/msx_cexpay_custom_numeric_keyword.dart';
import 'package:msx/msx_pay/msx_pay/msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart';

class MSXPaySetPwdPage extends StatefulWidget{
  const MSXPaySetPwdPage({super.key});

  @override
  State<MSXPaySetPwdPage> createState() => MSXJuPaySetPwdPageState();
}

class MSXJuPaySetPwdPageState extends State<MSXPaySetPwdPage> {
  TextEditingController?  controller;
  @override
  void initState() {
    controller=TextEditingController();
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: (){
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Theme.of(context).colorScheme.inversePrimary,
          title: const Text('软键盘'),
        ),
        body:  Column(
          children: [
            const SizedBox(
              height: 20,
            ),
            Text('键盘调试页面',style: context.cvColors().textFirst.s26W700,),
            const SizedBox(height: 40),
            const Spacer(),
              MSXPayCustomNumericKeyword(
                controller??TextEditingController(),

              ),
            MSXCommonButton('下一步',onTap: (){
            showPayPassword(context,GlobalKey<MSXPayPasswordState>(), (num){
              XCMToast.message('num:${num}');
              Future.delayed(const Duration(seconds: 2), () {
                Navigator.of(context).pop();
              });
            });
            },)
          ],
        ),

      ),
    );

  }
}