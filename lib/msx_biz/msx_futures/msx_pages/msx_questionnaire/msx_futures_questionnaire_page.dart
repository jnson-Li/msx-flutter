import 'package:msx/msx_performance/msx_performance_page_route.dart';
import 'dart:io';

import 'package:dartx/dartx.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_theme/msx_typography.dart';
import 'package:image_picker/image_picker.dart';

import 'package:msx/msx_apis/msx_futures/msx_futures_questionnaire_repository.dart';
import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_untils/msx_permission_utils.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_biz/msx_futures/msx_pages/msx_questionnaire/msx_futures_questionnaire_ submitted_page.dart';
import 'package:msx/generated/jc_assets.dart';

class MSXFuturesQuestionnairePage extends ConsumerStatefulWidget {
  const MSXFuturesQuestionnairePage({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => MSX_FuturesQuestionnaireState();
}

class MSX_FuturesQuestionnaireState extends ConsumerState<MSXFuturesQuestionnairePage> {
  // 星级
  int _starLevel = 0;
  // 是否能提交
  bool _isValid = false;
  // 选中的标签
  final Set<int> _selectedIndices = <int>{};
  // 标签数组
  List<MSXFuturesQuestionnaireTagModel> _options = [];
  // 截图数组
  final List<XFile> _imageFileList = [];
  // 输入框控制器
  final _inputController = TextEditingController();

  final _keyEasyThrottleSubmit = "_keyEasyThrottleSubmit";

  // 接口获取标签列表
  void _fetchTagList() {
    // MSXFuturesQuestionnaireRepository().feedbackStatus().then((value) {});
    MSXFuturesQuestionnaireRepository().feedbackList().then((value) {
      setState(() {
        _options = value;
      });
    });
  }

  // 刷新提交按钮状态
  void _refreshValid() {
    // - 用户满意度必填；功能点、建议、截图非必填；
    // final valid = _selectedIndices.isNotEmpty && _inputController.text.isNotNullOrEmpty;
    setState(() {
      _isValid = _starLevel > 0;
    });
  }

  @override
  void initState() {
    super.initState();
    _fetchTagList();
  }

  @override
  Widget build(BuildContext context) {
    // _options = [
    //   '币种丰富度',
    //   '盘口深度',
    //   'K线图表',
    //   '交易页面',
    //   '下单流程',
    //   '杠杆保证金模式',
    //   '止盈止损',
    // ];
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().satisfication_title,
      ),
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          onPanDown: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          child: _body(),
        ),
      ),
    );
  }

  Widget _body() {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: _scrollWidget(),
            ),
          ),
          _bottomButtonWidget(),
        ],
      ),
    );
  }

  Widget _scrollWidget() {
    const border = InputBorder.none;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 47),
        // 您近期的合约下单体验如何？
        Center(
          child: Text(
            context.l10n().satisfication_question,
            style: context.h2().copyWith(fontWeight: MSXFontWeightXT.medium2, height: 1),
          ),
        ),
        const SizedBox(height: 24),
        // 评价星数
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            final flag = index < _starLevel;
            String icon = flag ? MsximageAsset.assetSvgMsxFuturesStarS : context.asset(MsximageAsset.assetSvgMsxFuturesStarN);
            return InkWell(
              onTap: () {
                setState(() {
                  _starLevel = index + 1;
                });
                _refreshValid();
              },
              child: Padding(
                padding: const EdgeInsets.only(left: 9, right: 9),
                child: SvgPicture.asset(icon),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        // ['很不满意', '不满意', '一般', '满意', '很满意']
        if (_starLevel > 0)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Builder(builder: (context) {
                List<String> list = [
                  context.l10n().satisfication_starText1,
                  context.l10n().satisfication_starText2,
                  context.l10n().satisfication_starText3,
                  context.l10n().satisfication_starText4,
                  context.l10n().satisfication_starText5,
                ];
                String text = list.elementAtOrNull(_starLevel - 1) ?? "";
                return Center(
                  child: Text(
                    text,
                    style: context.h2().copyWith(
                        fontWeight: MSXFontWeightXT.medium2, height: 1, color: context.cvColors().textDisable),
                  ),
                );
              }),
              const SizedBox(height: 27),
              Text(
                _starLevel > 3 ? context.l10n().satisfication_question2 : context.l10n().satisfication_question1,
                style: context.h3().copyWith(
                    fontWeight: MSXFontWeightXT.medium2, height: 1, color: context.cvColors().textSecond),
              ),
            ],
          ),
        const SizedBox(height: 20),
        // 标签列表
        if (_starLevel > 0) _tagListWidget(),
        const SizedBox(height: 20),
        // 建议内容输入框
        SizedBox(
          height: 200,
          child: TextField(
            controller: _inputController,
            expands: true,
            maxLength: 1000,
            maxLines: null,
            onChanged: (value) => _refreshValid(),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.fromLTRB(16, 16, 0, 16),
              filled: true,
              fillColor: context.cvColors().bgSecond,
              hintText: context.l10n().satisfication_placeholder,
              hintStyle: context.h3().copyWith(color: context.cvColors().textIconCommonQuaternary),
              counterStyle: context.h3().copyWith(color: context.cvColors().textDisable, height: 0.8),
              border: border,
              enabledBorder: border,
              focusedBorder: border,
              disabledBorder: border,
            ),
          ),
        ),
        const SizedBox(height: 15),
        // 截图
        _photosWidget(),
      ],
    );
  }

  ///构建每一个 ChoiceChip
  Widget _tagListWidget() {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: List<Widget>.generate(_options.length, (int index) {
        bool isSelect = _selectedIndices.contains(index);
        return InkWell(
          onTap: () {
            setState(() {
              if (!isSelect) {
                _selectedIndices.add(index);
              } else {
                _selectedIndices.remove(index);
              }
            });
            _refreshValid();
          },
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 3, 10, 3),
            decoration: BoxDecoration(
              color: isSelect ? context.cvColors().textIconBrandMain : context.cvColors().textIconCommonAuxiliary.withAlpha(20),
              borderRadius: BorderRadius.circular(4.0),
            ),
            child: Text(
              _options[index].desc,
              style: context.h4().copyWith(
                    height: 16.8/12,
                    fontWeight: FontWeight.w500,
                    color: isSelect
                        ? context.cvColors().textIconStaticButtonText
                        : context.cvColors().textDisable,
                  ),
            ),
          ),
        );
      }),
    );
  }

  Widget _photosWidget() {
    // 星级为1,2,,3显示
    if (_starLevel == 0 || _starLevel > 3) {
      return const SizedBox.shrink();
    }
    double screenWidth = MediaQuery.of(context).size.width;
    double width = (screenWidth - 32 - 12 * 2) / 3;

    List<Widget> children = [];
    final addWidget = InkWell(
      onTap: () {
        if (_imageFileList.length >= 3) {
          return;
        }
        _getImageFromGallery(onImageSelected: (p0) {
          setState(() {
            _imageFileList.add(p0);
          });
        });
      },
      child: Builder(builder: (context) {
        return Container(
          width: width,
          height: width,
          decoration: BoxDecoration(
            color: context.cvColors().bgSecond,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Center(
            child: SvgPicture.asset(context.asset(MsximageAsset.assetSvgMsxCopyAddIcon)),
          ),
        );
      }),
    );

    for (var i = 0; i < _imageFileList.length; i++) {
      // ignore: sdk_version_since
      XFile? file = _imageFileList.elementAtOrNull(i);
      DecorationImage? image;
      if (file != null) {
        image = DecorationImage(image: FileImage(File(file.path)), fit: BoxFit.fitWidth);
      }
      final child = Container(
        width: width,
        height: width,
        margin: EdgeInsets.only(right: i < 2 ? 12 : 0),
        decoration: BoxDecoration(
          image: image,
          color: context.cvColors().bgSecond,
          borderRadius: BorderRadius.circular(4),
        ),
      );
      children.add(child);
    }
    if (children.length < 3) {
      children.add(addWidget);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n().satisfication_jietu,
          style: context.h2().copyWith(
              fontWeight: MSXFontWeightXT.medium2, height: 19.6 / 14, color: context.cvColors().textDisable),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: width,
          child: Row(
            children: children,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '* ${context.l10n().satisfication_imgFormat}',
          style: context.h4().copyWith(
              fontWeight: MSXFontWeightXT.medium2, height: 16.8 / 12, color: context.cvColors().textDisable),
        ),
        const SizedBox(height: 33),
      ],
    );
  }

  // 提交按钮
  Widget _bottomButtonWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 0),
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () {
                // Navigator.push(
                //   context,
                //   MaterialPageRoute(builder: (context) => MSXFuturesQuestionnaireSubmittedPage()),
                // );
                _onSubmit();
              },
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _isValid ? context.cvColors().textIconBrandMain : context.cvColors().textIconBrandMainA40,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  context.l10n().submint,
                  style: context.h2().copyWith(
                        fontWeight: FontWeight.w600,
                        color: _isValid
                            ? context.cvColors().textIconStaticButtonText
                            : context.cvColors().textIconStaticDisabledButtonText,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension on MSX_FuturesQuestionnaireState {

  // 选择相册图片
  Future<void> _getImageFromGallery({
    Function(XFile)? onImageSelected,
  }) async {
    final XFile? image = await ImagePicker()
        .pickImage(
      source: ImageSource.gallery,
      maxHeight: 700,
      maxWidth: 700,
    ).onError((error, stackTrace) {
      MSXJCPermission.photos.permissionSettingPrompt(context);
      return null;
    });
    if (image != null) {
      onImageSelected?.call(image);
    }
  }

  // 点击提交按钮
  void _onSubmit() async {
    if (!_isValid) {
      return;
    }
    EasyThrottle.throttle(_keyEasyThrottleSubmit, const Duration(seconds: 2), () {
      _handleSubmit();
    });
  }

  // 处理提交逻辑
  void _handleSubmit() async {
    MSXLoading.show();
    // 获取图片地址
    List<String?> urlList = [];
    if (_imageFileList.isNotEmpty) {
      urlList = await _uploadImages();
    }
    logger.d(urlList.toString());
    // 请求提交接口
    String selectedTags = _selectedIndices.map((e) => _options[e].code).join(",");
    String imageUrls = urlList.join(",");
    MSXFuturesQuestionnaireRepository().feedback(
      satisfaction: _starLevel,
      labels: selectedTags,
      remark: _inputController.text,
      imageUrls: imageUrls,
    ).then((value) {
      MSXLoading.dismiss();
      // 跳转提交成功页面
      Navigator.push(
        context,
        MSXPerformancePageRoute(builder: (context) => const MSXFuturesQuestionnaireSubmittedPage()),
      );
    });
    MSXLoading.dismiss();
  }

  // 上传已选择的图片
  Future<List<String?>> _uploadImages() async {
    List<Future<String?>> futures = [];
    for (var image in _imageFileList) {
      futures.add(MSXFuturesQuestionnaireRepository().uploadImage(image));
    }
    return Future.wait(futures);
  }
}
