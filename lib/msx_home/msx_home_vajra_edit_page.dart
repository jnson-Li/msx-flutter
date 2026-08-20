import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_extension/msx_color_extensions.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';
import 'package:msx/msx_home/msx_new/msx_controller/msx_vajra_card_controller.dart';
import 'package:msx/msx_home/msx_widget/msx_dialog/msx_home_vajra_dialog.dart';
import 'package:msx/msx_home/msx_widget/msx_home_vajra_widget.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import 'package:msx/msx_common/msx_app_version_manager.dart';

class MSXHomeVajraEditPage extends StatefulWidget {
  const MSXHomeVajraEditPage({super.key});

  @override
  State<MSXHomeVajraEditPage> createState() => MSXHomeVajraEditPageState();
}

class MSXHomeVajraEditPageState extends State<MSXHomeVajraEditPage>
    with LifecycleAware, LifecycleMixin {
  /// 金刚区
  List<MSXHomeVajraSectionModel>? _vajraSections;

  /// 自定义金刚区原始数据
  List<MSXHomeVajraWidgetModel>? _sourceCustomVajras;

  List<MSXHomeVajraWidgetModel>? _customVajras;

  bool _isEditing = false;

  @override
  void onLifecycleEvent(LifecycleEvent event) {
    switch (event) {
      case LifecycleEvent.push:
        break;
      case LifecycleEvent.visible:
        _loadAllVajra();
        if (MSXUserInfoManager().isLogin()) {
          _loadCustomVajra();
        }
        break;
      case LifecycleEvent.active:
        break;
      case LifecycleEvent.inactive:
        break;
      case LifecycleEvent.invisible:
        break;
      case LifecycleEvent.pop:
        break;
    }
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _isEditing
          ? () async {
              return _onPop();
            }
          : null,
      child: Scaffold(
        appBar: MSXJCAppBar(
          title: context.l10n().home_full_functionality,
          onWillPop: () {
            if (_isEditing) {
              return _onPop();
            }
            return true;
          },
        ),
        body: Column(
          children: [
            _buildSearch(),
            MSXUserInfoManager().isLogin()
                ? _customVajrasWidet(context)
                : const SizedBox(),
            Expanded(
                child: SingleChildScrollView(
              child: Column(
                children: _allVajraWidgets(context),
              ),
            ))
          ],
        ),
      ),
    );
  }

  /// 编辑时退出
  bool _onPop() {
    final sourceIds = _sourceCustomVajras
        ?.mapNotNull((e) => e.id?.toString())
        .toList()
        .join(',');
    final customIds =
        _customVajras?.mapNotNull((e) => e.id?.toString()).toList().join(',');
    if (sourceIds == customIds) {
      return true;
    } else {
      showHomeVajraDialog(context, type: 1, onCancel: () {
        setState(() {
          _customVajras =
              List.from(_sourceCustomVajras ?? <MSXHomeVajraWidgetModel>[]);
          _isEditing = false;
        });
      }, onConfirm: () {
        _editCustomVajras(popAfterSave: true);
      });
      return false;
    }
  }

  Widget _buildSearch() {
    if (_isEditing) {
      return SizedBox();
    }
    return InkWell(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
        decoration: BoxDecoration(
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(18),
        ),
        height: 36,
        child: Row(
          children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: SvgPicture.asset(
                  MsximageAsset.assetSvgMsxThirdIcThirdPaySeach,
                  colorFilter: ColorFilter.mode(
                      context.cvColors().iconFillColor, BlendMode.srcATop),
                  width: MSXUIConstants.px_16,
                  height: MSXUIConstants.px_16,
                )),
            Text(
              context.l10n().jc_search,
              style: context
                  .font16()
                  .copyWith(color: context.cvColors().textThird),
            )
          ],
        ),
      ),
      onTap: () {
        context.push(MSXRouterManifest.vajraSearchPath,
            extra: {"sourceList": _vajraSections});
      },
    );
  }

  List<Widget> btnList() {
    if (_isEditing) {
      return [
        InkWell(
          onTap: () {
            setState(() {
              _customVajras = List.from(
                  _sourceCustomVajras ?? <MSXHomeVajraWidgetModel>[]);
              _isEditing = false;
            });
          },
          child: Text(
            context.l10n().cancel,
            style: context.cvColors().textFirst.s13W400,
          ),
        ),
        const SizedBox(width: 12),
        Container(
            width: 1, height: 14, color: context.cvColors().divideSecondLine),
        const SizedBox(width: 12),
        InkWell(
          onTap: () {
            _editCustomVajras();
          },
          child: Text(
            context.l10n().futures_modify,
            style: context.cvColors().main.s13W400,
          ),
        ),
        const SizedBox(width: 20)
      ];
    } else {
      return [
        InkWell(
          onTap: () {
            setState(() {
              _isEditing = true;
            });
          },
          child: SvgPicture.asset(
            MsximageAsset.assetSvgMsxHomeEditLine,
            width: 16,
            height: 16,
            colorFilter: ColorFilter.mode(
                context.cvColors().textFirst, BlendMode.srcIn),
          ),
        ),
        InkWell(
          onTap: () {
            setState(() {
              _isEditing = true;
            });
          },
          child: Text(
            context.l10n().home_management,
            style: context.cvColors().textFirst.s13W400,
          ),
        ),
        const SizedBox(width: 20)
      ];
    }
  }

  /// 当前首页服务
  Widget _customVajrasWidet(BuildContext context) {
    final List<MSXHomeVajraWidgetModel> customVajras =
        List.from(_customVajras ?? <MSXHomeVajraWidgetModel>[]);
    if (_isEditing) {
      if (customVajras.length < 9) {
        customVajras.addAll(List.generate(
            9 - customVajras.length, (i) => MSXHomeVajraWidgetModel()));
      }
      customVajras
          .add(MSXHomeVajraWidgetModel(isNeedLogin: 0, link: 'vajra/reset'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 4, 4, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n().home_current_vajras,
                style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
              ),
              Offstage(
                offstage: !MSXUserInfoManager().isLogin(),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: btnList()),
              )
            ],
          ),
        ),
        _isEditing
            ? MSXHomeVajraWidget(
                items: customVajras,
                type: MSXHomeVajraWidgetShowType.editingMinus,
                onSelected: (vajra, state) {
                  setState(() {
                    if (vajra.link == 'vajra/reset') {
                      showHomeVajraDialog(context, type: 0, onConfirm: () {
                        var list = _getTopModelList();
                        _customVajras =
                            List.from(list ?? <MSXHomeVajraWidgetModel>[]);
                        _editCustomVajras(reset: true);
                      });
                    } else if (state == MSXEditVajraState.editMinus) {
                      if (_customVajras?.length == 4) {
                        XCMToast.message(context.l10n().home_vajra_toast_limit_min);
                        return;
                      }
                      _customVajras
                          ?.removeWhere((element) => element.id == vajra.id);
                    }
                  });
                },
              )
            : MSXHomeVajraWidget(
                items: _customVajras ?? [],
                type: MSXHomeVajraWidgetShowType.edit,
                onSelected: (vajra, state) {
                  if (vajra.isNeedLogin == 1 && !MSXUserInfoManager().isLogin()) {
                    pushToLogin();
                  } else {
                    pushTo(context, uri: vajra.link);
                  }
                },
              ),
        const SizedBox(height: 10),
      ],
    );
  }

  // 全部金刚区内容
  List<Widget> _allVajraWidgets(BuildContext context) {
    return _vajraSections?.map((e) {
          final items = e.sonList
              ?.map((e) => MSXHomeVajraWidgetModel.fromVajra(e))
              .toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                height: 20,
                child: Text(
                  e.name ?? '-',
                  style: context.h3().copyWith(fontWeight: MSXFontWeightXT.medium),
                ),
              ),
              MSXHomeVajraWidget(
                items: items,
                type: _isEditing
                    ? MSXHomeVajraWidgetShowType.editingPlus
                    : MSXHomeVajraWidgetShowType.edit,
                customItems: _customVajras ?? [],
                onSelected: (vajra, state) {
                  if (_isEditing) {
                    if (state == MSXEditVajraState.editPlus) {
                      setState(() {
                        _customVajras?.add(vajra);
                        if (_customVajras?.length == 9) {
                          XCMToast.message(context.l10n().home_vajra_toast_limit_max);
                        }
                      });
                    }
                  } else {
                    if (vajra.isNeedLogin == 1 &&
                        !MSXUserInfoManager().isLogin()) {
                      pushToLogin();
                    } else {
                      pushTo(context, uri: vajra.link);
                    }
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
          );
        }).toList() ??
        List.generate(3, (index) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                height: 20,
                alignment: Alignment.centerLeft,
                child:
                    const SizedBox(width: 80, height: 20).intoShimmer(context),
              ),
              const MSXHomeVajraWidget(
                items: null,
                type: MSXHomeVajraWidgetShowType.edit,
              ),
              const SizedBox(height: 10),
            ],
          );
        });
  }

  /// 金刚区
  void _loadCustomVajra() {
    MSXHomeRepository().getVajraDistrictCustomizeList().then((value) async {
      var datas = value;
      final isAuditing = await MSXAppVersionManager().isAuditing;
      if (Platform.isIOS && isAuditing) {
        datas = value?.filter((e) {
          return e.nameContent != 'NFT' && e.id != 41 && e.id != 42;
        }).toList();
      }
      updateHomeVajraData(datas ?? [], context);
      _sourceCustomVajras = datas
          ?.take(9)
          .map((e) => MSXHomeVajraWidgetModel.fromVajra(e))
          .toList();

      setState(() {
        _customVajras =
            List.from(_sourceCustomVajras ?? <MSXHomeVajraWidgetModel>[]);
      });
    }).onError((error, stackTrace) {
      // do somthing
    });
  }

  void updateHomeVajraData(List<MSXHomeVajraModel> datas, BuildContext context) {
    try {
      final c = Get.find<MSXVajraCardController>();
      c.updataVajraData(datas, context);
    } catch (e) {}
  }

  /// 首页服务简图
  Widget _compactVajraWidgets(List<MSXHomeVajraWidgetModel> vajras) {
    return SizedBox(
      height: 52,
      child: Align(
        child: Stack(
          alignment: Alignment.centerLeft,
          children: vajras.mapIndexed((index, item) {
            return Positioned(
              left: index * (52 - 4),
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                // decoration: BoxDecoration(
                //     color: context.cvColors().bgIconBg,
                //     borderRadius: const BorderRadius.all(Radius.circular(10)),
                //     border: Border.all(
                //         width: 2,
                //         color: context.cvColors().bgFirst,
                //         style: BorderStyle.solid)),
                child: Container(
                  alignment: Alignment.center,
                  height: 20,
                  child: MSXJCNetWorkImage(
                    item.icon ?? '',
                    placeholderWidget: Container(
                      color: Colors.transparent,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  void _loadAllVajra() {
    MSXHomeRepository().getVajraDistrictList().then((value) async {
      List<MSXHomeVajraSectionModel>? datas;
      final isAuditing = await MSXAppVersionManager().isAuditing;
      if (Platform.isIOS && isAuditing) {
        if (value != null) {
          datas = <MSXHomeVajraSectionModel>[];
          for (var e in value) {
            final data = MSXHomeVajraSectionModel(
                name: e.name,
                sonList: e.sonList?.filter((element) {
                  return element.nameContent != 'NFT' &&
                      element.id != 41 &&
                      element.id != 42;
                }).toList());
            datas.add(data);
          }
        }
      } else {
        datas = value;
      }
      setState(() {
        _vajraSections = datas;
      });
    }).onError((error, stackTrace) {
      // do somthing
    });
  }

  void _editCustomVajras({bool popAfterSave = false, bool reset = false}) {
    final sourceIds = _sourceCustomVajras
        ?.mapNotNull((e) => e.id?.toString())
        .toList()
        .join(',');
    final ids =
        _customVajras?.mapNotNull((e) => e.id?.toString()).toList().join(',');
    if (sourceIds != ids) {
      MSXHomeRepository().editVajraDistrict(ids: ids ?? '', reset: reset).then((value) {
        _loadCustomVajra();
        setState(() {
          _isEditing = false;
        });
        if (popAfterSave) {
          context.popHybrid();
        }
      }).onError((error, stackTrace) {
        XCMToast.error(context.l10n().failed);
      });
    } else {
      setState(() {
        _isEditing = false;
      });
    }
  }

  List<MSXHomeVajraWidgetModel>? _getTopModelList({int count = 4}) {
    if (_vajraSections?.isEmpty == true) {
      return [];
    }
    List<MSXHomeVajraModel> list = [];
    for (var m in _vajraSections!) {
      var l = m.sonList;
      if (l?.isNotEmpty == true) {
        list.addAll(l!);
      }
    }

    list.sort((a, b) => a.weights!.compareTo(b.weights!));
    return list
        .take(count)
        .map((e) => MSXHomeVajraWidgetModel.fromVajra(e))
        .toList();
  }
}
