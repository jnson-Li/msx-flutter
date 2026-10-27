import 'package:dartx/dartx_io.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_pay/msx_p2p/msx_ui/msx_personal_center/msx_widget/msx_payment_method_item_widget.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_personal_center_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';

class MSXPayoutMethodsPage extends StatefulWidget {
  const MSXPayoutMethodsPage({
    super.key,
  });

  @override
  State<MSXPayoutMethodsPage> createState() => MSXPayoutMethodsPageState();
}

class MSXPayoutMethodsPageState extends State<MSXPayoutMethodsPage> {
  ///支付列表
  late List<MSXP2pPayMethodModel?> _listPaymentMethod = [];
  bool isLoading=true;
  @override
  void initState() {
    super.initState();

    /// 获取用户支付列表
    getUserPayList();
  }

  void getUserPayList() async {
    EasyLoading.show();
    MSXP2pRepository().getUserPayList().then((value) {
      EasyLoading.dismiss();
      if (value != null) {
        setState(() {
           isLoading=false;
          _listPaymentMethod = value;
        });
      }
    });
  }

  editMethods(MSXP2pPayMethodModel value) {
    MSXEditAddPayoutMethodsModel bean = MSXEditAddPayoutMethodsModel(
        editId: value.id,
        icon: value.icon,
        payId: value.payId.toString(),
        payName: value.payName,
        status: value.status,
        columns: value.columns);
    MSXP2pRouters()
        .startPersonalEditAddPayoutMethods(context, model: bean)
        .then((value) {
      if (value != null && value == true) {
        /// 更新支付列表
        getUserPayList();
      }
    });
  }

  /// 修改激活方式状态
  changeActivationStatus(MSXP2pPayMethodModel value) {
    MSXLoading.show();
    if (value.id != null && value.id.isNotNullOrBlank) {
      int changeStatus = value.status == 0 ? 1 : 0;
      MSXP2pRepository()
          .changeMethodStatus(id: value.id!, status: changeStatus)
          .then((value) {
        MSXLoading.dismiss();
        XCMToast.success(context.l10n().success);
        getUserPayList();
      }).onError((error, stackTrace) {
        MSXLoading.dismiss();
      });
    }
  }

  /// 删除支付方式
  deleteMethods(MSXP2pPayMethodModel bean) async {
    showBasicDialog(
      context: context,
      title: context.l10n().jc_reminder,
      content: context.l10n().otc_delete_pay_method,
      positiveText: context.l10n().jc_sure,
      negativeText: context.l10n().cancel,
      positiveOnPressed: () {
        MSXLoading.show();
        MSXP2pRepository().deleteP2pMethod(id: bean.id).then((value) {
          XCMToast.success(context.l10n().success);
          Navigator.of(context).pop();
          MSXLoading.dismiss();

          /// 更新支付列表
          getUserPayList();
        }).onError((error, stackTrace) {
          MSXLoading.dismiss();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Expanded(
        child: ListView.builder(
      padding: const EdgeInsets.only(top: 12),
      shrinkWrap: true,
      itemCount: _listPaymentMethod.isEmpty ? 1 : _listPaymentMethod.length,
      itemBuilder: _paymentMethodItem,
    ));
  }

  Widget _paymentMethodItem(BuildContext context, int index) {
   if(isLoading){
     return Container();
   }
    if (_listPaymentMethod.isEmpty) {
      return const MSXEmptyDataWidget();
    }
    final value = _listPaymentMethod[index];
    Widget item = MSXPaymentMethodItemWidget(
      modelBean: value!,
      onEdit: editMethods,
      onDelete: deleteMethods,
      onChangeStatus: changeActivationStatus,
    );
    return item;
  }
}
