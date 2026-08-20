import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_search_box_widget.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_personal_center_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXPersonalChoosePayoutMethodsPage extends StatefulWidget {
  const MSXPersonalChoosePayoutMethodsPage({
    super.key,
  });

  @override
  State<MSXPersonalChoosePayoutMethodsPage> createState() =>
      MSXPersonalChoosePayoutMethodsPageState();
}

class MSXPersonalChoosePayoutMethodsPageState
    extends State<MSXPersonalChoosePayoutMethodsPage> {
  List<MSXAllPaymentMethodModel> methodList = [];
  List<MSXAllPaymentMethodModel> rawMethodList = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    MSXLoading.show();
    isLoading = true;
    MSXP2pRepository().getAllPayConfigList().then((value) {
      MSXLoading.dismiss();
      setState(() {
        isLoading = false;
        if (value != null) {
          methodList = value;
          rawMethodList = value;
        }
      });
    }).onError((error, stackTrace) {
      MSXLoading.dismiss();
      setState(() {
        isLoading = false;
      });
    });
  }

  /// 清空搜索
  clearData(value) {
    setState(() {
      methodList = rawMethodList;
    });
  }

  /// 查询数据
  searchData(value) {
    if (value.toString().trim().isNotEmpty) {
      _searchSelectData(value);
    } else {
      clearData("");
    }
  }

  void _searchSelectData(String searchContent) {
    // 查询数据
    List<MSXAllPaymentMethodModel> searchMethodList = [];
    for (var element in rawMethodList) {
      if (element.payName?.isNotEmpty == true &&
          element.payName
                  ?.toUpperCase()
                  .contains(searchContent.toUpperCase()) ==
              true) {
        searchMethodList.add(element);
      }
    }
    setState(() {
      methodList = searchMethodList;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: MSXJCAppBar(title: context.l10n().otc_select_pay_method),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(
                height: 10,
              ),
              MSXSearchBoxWidget(
                hintText: context.l10n().jc_search,
                onChange: searchData,
                onCleanComplete: clearData,
              ),
              const SizedBox(
                height: 10,
              ),
              if (isLoading == false)
                Expanded(
                    child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: methodList.isEmpty ? 1 : methodList.length,
                  itemBuilder: _itemBuilder,
                ))
            ],
          ),
        ));
  }

  Widget? _itemBuilder(BuildContext context, int index) {
    if (methodList.isEmpty) {
      return const MSXEmptyDataWidget();
    }

    final value = methodList[index];
    return InkWell(
      onTap: () {
        List<MSXColumnModel>? columns = value.columns;
        columns?.forEach((element) {
          element.columnValue = "";
          element.columnId = element.id;
        });
        MSXEditAddPayoutMethodsModel bean = MSXEditAddPayoutMethodsModel(
            editId: null,
            icon: value.icon,
            payId: value.id.toString(),
            payName: value.payName,
            status: 0,
            columns: columns);
        MSXP2pRouters()
            .startPersonalEditAddPayoutMethods(context, model: bean)
            .then((value) {
          if (value != null && value == true) {
            context.popHybrid(true);
          }
        });
      },
      child: Column(
        children: [
          // const SizedBox(height: 15),
          Padding(
            padding: EdgeInsets.only(
                top: MSXUIConstants.px_16, bottom: MSXUIConstants.px_16),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: MSXJCNetWorkImage(
                    value.icon ?? "",
                    fit: BoxFit.fill,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                    child: Text(value.payName ?? "",
                        style: context.font16().copyWith(
                            color: context.cvColors().textFirst,
                            fontWeight: FontWeight.w500))),
                SvgPicture.asset(
                  context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                      noDark: true),
                  colorFilter: ColorFilter.mode(
                      context.cvColors().textDisable,
                      BlendMode.srcIn),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }
}
