import 'package:msx/msx_widgets/msx_debounce_button.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:msx/msx_apis/msx_wallest/msx_wallets_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_wallets/msx_wallets_deposit_provide.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:intl/intl.dart';

import 'package:msx/msx_wallets/msx_models/msx_wallets_deposit_model.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXWallteShowMoreAddress extends ConsumerStatefulWidget {
  final String chainID;
  final String id; // 币种关联id
  final String hiddenAdd;
  final String address;
  const MSXWallteShowMoreAddress(
      {super.key,
      required this.chainID,
      required this.id,
      required this.hiddenAdd,
      required this.address});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return MSX_WallteShowMoreAddress();
  }
}

class MSX_WallteShowMoreAddress extends ConsumerState<MSXWallteShowMoreAddress> {
  final TextEditingController _textController = TextEditingController();
  int maxCharacterLimit = 20;
  int currenctLeng = 0;

  int maxAddress = 0;

  List<MSXWalletsMoreAddressModel> address = [];

  MSXWalletsDepositConfig? depositConfig;

  @override
  void initState() {
    MSXWalletsReposity().depositConfig().then((value) {
      setState(() {
        depositConfig = value;
      });
      int size = value.maxDepositAddrNum ?? 20;

      maxAddress = size;

      num chainIDNum = num.parse(widget.chainID);

      MSXWalletsReposity()
          .moreAddreessPage(size, chainIDNum.toInt())
          .then((value) {
        setState(() {
          address = value;
        });
      });
    });

    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(title: context.l10n().deposite_more_addree_title),
      body: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 10),
        child: Column(
          children: [
            getTips(),
            const SizedBox(
              height: 15,
            ),
            // getItem()
            Expanded(
              child: ListView(
                children: getAllItems(),
              ),
            ),
            getAddButton()
          ],
        ),
      ),
    );
  }

  Widget getAddButton() {
    if (widget.hiddenAdd == "1") {
      return const SizedBox();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: MSXDebounceButton(
        onPressed: () {
          if (maxAddress <= address.length) {
            return;
          }
          addNewAddress();
        },
        child: Opacity(
          opacity: maxAddress <= address.length ? 0.5 : 1,
          child: Container(
            height: 48,
            // color: context.cvColors().main,
            decoration: BoxDecoration(
                color: context.cvColors().main,
                borderRadius: BorderRadius.circular(24)),
            child: Center(
              child: Text(context.l10n().deposite_more_address_add,
                  style: context.font16().copyWith(
                        fontWeight: MSXFontWeightXT.medium2,
                        color: context.cvColors().textWhite,
                      )),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> getAllItems() {
    List<Widget> items = address.map((e) {
      return getItem(e);
    }).toList();

    if (items.isEmpty) {
      return List.generate(10, (index) {
        return SizedBox(
          height: 100,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned(
                  left: 32,
                  child: Text('***********', style: context.h7())
                      .intoShimmer(context)),
              Positioned(
                top: 80,
                left: 32,
                child: Text(
                  '*******',
                  style: context.h3(),
                ).intoShimmer(context),
              ),
            ],
          ),
        );
      });
    }

    return items;
  }

  Widget getItem(MSXWalletsMoreAddressModel item) {
    return Slidable(
      endActionPane: ActionPane(
        extentRatio: 0.22,
        motion: const ScrollMotion(),
        children: [
          CustomSlidableAction(
            backgroundColor: context.cvColors().bgFirst,
            padding: const EdgeInsets.only(top: 5, bottom: 5, right: 16),
            onPressed: (context) {
              showPop(item);
            },
            child: Container(
              decoration: BoxDecoration(
                  color: context.cvColors().main,
                  borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(4),
                      bottomRight: Radius.circular(4))),
              // color: context.cvColors().main,
              child: Center(
                child: SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsMoreAddressEdit),
              ),
            ),
          )
        ],
      ),
      child: InkWell(
        onTap: () {
          defaultAddress(item);
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(
                color: context.cvColors().inputBackground,
                borderRadius: BorderRadius.circular(4)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.address ?? '',
                        style: context.h7(),
                      ),
                      const SizedBox(
                        height: 15,
                      ),
                      item.remark == null
                          ? const SizedBox()
                          : Text(
                              item.remark ?? '',
                              style: context.h8(),
                            ),
                      item.remark == null
                          ? const SizedBox()
                          : const SizedBox(
                              height: 10,
                            ),
                      Text(
                        DateFormat('yyyy-MM-dd HH:mm:ss').format(
                            DateTime.fromMillisecondsSinceEpoch(
                                item.createdTimes?.toInt() ?? 0)),
                        style: context.h4(),
                      )
                    ],
                  ),
                ),
                const SizedBox(
                  width: 10,
                ),
                getDeafaultCheck(item)
                    ? SvgPicture.asset(MsximageAsset.assetSvgMsxWalletsMoreAddressCheck)
                    : const SizedBox()
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool getDeafaultCheck(MSXWalletsMoreAddressModel item) {
    if (widget.address.isEmpty) {
      return item.isDefault ?? false;
    }
    return item.address?.toUpperCase() == widget.address.toUpperCase();
  }

  showPop(MSXWalletsMoreAddressModel item) {
    _textController.text = item.remark ?? '';
    currenctLeng = (item.remark ?? '').length;
    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(10))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(
                  top: 22,
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: context.cvColors().bgFirst),
              child: SizedBox(
                height: 200,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: Text(
                          context.l10n().deposite_more_addree_edit_mark,
                          style: context
                              .h2()
                              .copyWith(fontWeight: MSXFontWeightXT.medium),
                        )),
                        InkWell(
                          onTap: () {
                            Navigator.of(context).pop();
                          },
                          child: Image.asset(
                              width: 20,
                              height: 20,
                              context.asset(
                                  MsximageAsset.assetWebpMsxIconsSearchCleanIcon)),
                        )
                      ],
                    ),
                    const SizedBox(
                      height: 18,
                    ),
                    Text(
                      context
                          .l10n()
                          .deposite_more_addree_tip_lenght
                          .format(["$currenctLeng", "$maxCharacterLimit"]),
                      style: context.h3().copyWith(
                          color: context.cvColors().textDisable),
                    ),
                    const SizedBox(
                      height: 8,
                    ),
                    Container(
                      height: 40,
                      color: context.cvColors().bgInputBoxBg,
                      child: Padding(
                          padding: const EdgeInsets.only(left: 12, right: 12),
                          child: TextField(
                              controller: _textController,
                              maxLength: maxCharacterLimit,
                              onChanged: (value) {
                                setState(() {
                                  currenctLeng = _textController.text.length;
                                });
                              },
                              style: context.h3(),
                              decoration: InputDecoration(
                                  counterText: '',
                                  border: InputBorder.none,
                                  hintText: context
                                      .l10n()
                                      .deposite_more_address_input_mark,
                                  hintStyle: context.h3().copyWith(
                                      color: context
                                          .cvColors()
                                          .textIconCommonQuaternary)))),
                    ),
                    const SizedBox(
                      height: 30,
                    ),
                    InkWell(
                      onTap: () {
                        if (currenctLeng == 0) {
                          return;
                        }
                        editRemark(_textController.text, item);
                        Navigator.of(context).pop();
                      },
                      child: Opacity(
                        opacity: currenctLeng == 0 ? 0.5 : 1.0,
                        child: Container(
                          height: 40,
                          decoration: BoxDecoration(
                              color: context.cvColors().main,
                              borderRadius: BorderRadius.circular(5)),
                          child: Center(
                            child: Text(
                              context.l10n().save,
                              style: context.h2().copyWith(
                                  fontWeight: MSXFontWeightXT.medium2,
                                  color: context.cvColors().textBlack),
                            ),
                          ),
                        ),
                      ),
                    )
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  editRemark(String remark, MSXWalletsMoreAddressModel item) async {
    MSXLoading.show();

    try {
      await MSXWalletsReposity().editAddreessRemark(item.id ?? '', remark);
      loadMoreAddreess();
    } catch (e) {
      MSXLoading.dismiss();
    }
  }

  loadMoreAddreess() async {
    try {
      num chainIDNum = num.parse(widget.chainID);

      final addressDetails = await MSXWalletsReposity()
          .moreAddreessPage(maxAddress, chainIDNum.toInt());

      MSXLoading.dismiss();
      setState(() {
        address = addressDetails;
      });
    } catch (e) {
      MSXLoading.dismiss();
      XCMToast.error(e.toString());
    }
  }

  addNewAddress() async {
    MSXLoading.show();
    try {
      await MSXWalletsReposity().getAddress(widget.id, true);
      loadMoreAddreess();
      ref.read(updateAddressProvide.notifier).state = true;
    } catch (e) {
      MSXLoading.dismiss();
    }
  }

  defaultAddress(MSXWalletsMoreAddressModel item) async {
    if (widget.hiddenAdd == "1") {
      context.popHybrid(item.address);
      return;
    }
    MSXLoading.show();
    ref.read(updateAddressProvide.notifier).state = true;

    try {
      await MSXWalletsReposity().defaultAddress(item.id ?? '');
      loadMoreAddreess();
    } catch (e) {
      MSXLoading.dismiss();
    }
  }

  // deint

  Widget getTips() {
    if (widget.hiddenAdd == "1") {
      return const SizedBox();
    }
    return Container(
      height: 36,
      color: context.cvColors().mainA10,
      child: Row(
        children: [
          const SizedBox(
            width: 16,
          ),
          SvgPicture.asset(
            MsximageAsset.assetSvgMsxWalletsFutureInfoAlert,
            width: 16,
            height: 16,
          ),
          const SizedBox(
            width: 6,
          ),
          Expanded(
            child: Text(
              context.l10n().deposite_more_address_max.format(["20"]),
              style: context.h4().copyWith(color: context.cvColors().main),
            ),
          )
        ],
      ),
    );
  }
}
