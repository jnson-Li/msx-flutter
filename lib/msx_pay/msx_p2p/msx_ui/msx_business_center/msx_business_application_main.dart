import 'package:auto_size_text/auto_size_text.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:dartx/dartx.dart';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_repository.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_untils/msx_help_center.dart';

import 'package:msx/msx_apis/msx_public/msx_country_code_repository.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_transfer/msx_enum/msx_transfer_account_enum.dart';
import 'package:msx/msx_widgets/msx_image.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_business_equities_level_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_onboarding_guide_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_model/msx_personal_center_model.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_enum.dart';
import 'package:msx/msx_pay/msx_p2p/msx_p2p_routers.dart';
import 'package:msx/msx_pay/msx_p2p/msx_repository/msx_p2p_repository.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_add_merchant_contact_dialog.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_p2p_business_equities.dart';
import 'package:msx/msx_pay/msx_p2p/msx_widget/msx_p2p_seleect_business_equities.dart';

class MSXBusinessApplicationMainPage extends StatefulWidget {
  const MSXBusinessApplicationMainPage({
    super.key,
  });

  @override
  State<MSXBusinessApplicationMainPage> createState() =>
      MSXBusinessApplicationMainPageState();
}

class MSXBusinessApplicationMainPageState
    extends State<MSXBusinessApplicationMainPage> {
  List<MSXOnboardingGuideModel> listModel = [];

  /// 商家权益列表
  List<MSXBusinessEquitiesLevelModel> businessLevelList = [];

  final CarouselSliderController _controller = CarouselSliderController();
  int currentPage = 0;

  /// 页面展示数据
  //审核状态
  MSXBusinessApplicationStatus reviewStatus =
      MSXBusinessApplicationStatus.notCertified;

  // 审核失败原因
  String unPassMsg = '';

  //是否实名认证
  bool authentication = false;

  //姓名
  String name = "";

  //所属国家
  String countryLogo = "";
  String country = "";

  //可发布法币
  String publishFiat = "";

  //法币数量配置
  String fiatName = "";

  // String fiatCount = "";

  /// 现货资产
  String spotUsdtAssets = '0';

  //是否需要划转
  bool needTransfer = true;

  //是否勾选协议
  bool checked = false;

  // 是否添加联系方式
  bool isHavePhone = false;

  //是否满足可提交条件
  bool _submitEnable = false;

  /// 是否是tg
  bool isTg = false;

  /// 联系方式
  String contactInformation = '';

  /// 当前认证商家信息
  MSXMerchantUserInfoResp? merchantUserInfo;

  /// 选中的等级model
  MSXBusinessEquitiesLevelModel? selectedBusinessLevelModel;

  //  /// 当前等级model
  MSXBusinessEquitiesLevelModel? currentBusinessLevelModel;

  String? _currentUserDefaultEmail;

  @override
  void initState() {
    super.initState();
    _getBondsConfig();
    _loadData();
    _setupUserData();
  }

  void _setupUserData() {
    _currentUserDefaultEmail = MSXUserInfoManager().getUserInfo()?.email;
  }

  void _loadData() {
    List<Future> futures = [];
    futures.addAll([
      _getBusinessLevelList(),
      _requestSpotAsset(),
    ]);

    Future.wait(futures).then((value) => _getMerchantInfo());
  }

  /// 获取轮播图数据
  void _getGuideModel() {
    // SchedulerBinding.instance.addPostFrameCallback((_) {
    // });
    List<MSXOnboardingGuideModel> listData = [];
    MSXOnboardingGuideModel modelOne = MSXOnboardingGuideModel(
        assetsUrl: MsximageAsset.assetPngMsxP2pMerchantCertificationOne,
        title: context.l10n().otc_banner_permission_title,
        content: context.l10n().otc_banner_permission_content);

    MSXOnboardingGuideModel modelTwo = MSXOnboardingGuideModel(
        assetsUrl: MsximageAsset.assetPngMsxP2pMerchantCertificationTwo,
        title: context.l10n().otc_banner_serve_title,
        content: context.l10n().otc_banner_serve_content);

    MSXOnboardingGuideModel modelTwoNew = MSXOnboardingGuideModel(
        assetsUrl: MsximageAsset.assetPngMsxP2pMerchantCertificationTwo,
        title: context.l10n().otc_banner_serve_title,
        content: context.l10n().c2c_merchant_exclusive_customer_service);

    MSXOnboardingGuideModel modelThree = MSXOnboardingGuideModel(
        assetsUrl: MsximageAsset.assetPngMsxP2pMerchantCertificationThree,
        title: context.l10n().otc_banner_flow_title,
        content: context.l10n().otc_banner_flow_content);
    if (reviewStatus == MSXBusinessApplicationStatus.auditSuccess) {
      listData = [modelOne, modelTwoNew, modelThree];
    } else {
      listData = [modelOne, modelTwo, modelThree];
    }
    setState(() {
      listModel = listData;
    });
  }

  /// 法币配置
  void _getBondsConfig() {
    fiatName = 'USDT';
    // MSXP2pRepository().getBondsConfig().then((value) {
    //   setState(() {
    //     fiatName = value?.name?.toUpperCase() ?? "";
    //     // fiatCount = value?.number.toString() ?? "";
    //   });
    // });
  }

  /// 获取商家权益列表
  Future<void> _getBusinessLevelList() async {
    try {
      var levelList = await MSXP2pRepository().getBusinessLevelList();
      final filterList =
          levelList?.filter((element) => ((element.level ?? 0) > 0)).toList() ??
              [];
      if (mounted) {
        setState(() {
          businessLevelList = filterList;
        });
      }
    } catch (e) {
    }
  }

  /// 获取现货资产
  Future<void> _requestSpotAsset() async {
    try {
      /// 获取现货资产
      final walletSpotViewModel =
          await MSXTransferRepository().getSpotSingleAmount('usdt');
      if (walletSpotViewModel?.assets?.isNotEmpty == true) {
        spotUsdtAssets =
            walletSpotViewModel?.assets?[0]?.availableAmount ?? '0';
      }
    } catch (e) {
    }
  }

  /// 商家信息
  void _getMerchantInfo() {
    MSXP2pRepository().getMerchantUserInfo().then((value) {
      if (value == null) {
        setState(() {
          authentication = false;
          _getGuideModel();
        });
      } else {
        if (value.isKycPass == 0) {
          //未实名认证
          setState(() {
            authentication = false;
          });
          if (value.realName == null || value.realName!.isNullOrBlank) {
            setState(() {
              name = '--';
              country = '--';
            });
          } else {
            setState(() {
              name = value.realName ?? "--";
            });
            getCountry(value);
          }
        } else {
          //已实名认证
          setState(() {
            authentication = true;
            name = value.realName ?? "--";
          });
          getCountry(value);
        }
        //设置审核状态
        setState(() {
          reviewStatus =
              MSXBusinessApplicationStatus.fromInt(value.userMerchantStatus) ??
                  MSXBusinessApplicationStatus.notCertified;
        });
        _getGuideModel();
        // 审核失败时显示失败原因
        if (reviewStatus == MSXBusinessApplicationStatus.auditFailed) {
          setState(() {
            unPassMsg = value.unPassMsg ?? "";
          });
        }
        if (reviewStatus == MSXBusinessApplicationStatus.notCertified) {
          setState(() {
            if (businessLevelList.isNotEmpty) {
              selectedBusinessLevelModel = businessLevelList.first;
            }
          });
        }

        //设置可发布的法币
        // if (value.avaCurrencyList != null &&
        //     value.avaCurrencyList!.isNotEmpty) {
        //   // StringBuffer buffer = StringBuffer();
        //   // value.avaCurrencyList?.forEach((element) {
        //   //   buffer.write(element);
        //   //   buffer.write("、");
        //   // });
        //   //  publishFiat = buffer.toString().trim();
        // }

        setState(() {
          // publishFiat = publishFiat.substring(0, publishFiat.length - 1);
          publishFiat = value.avaCurrencyList?.join('、') ?? '';
        });

        setState(() {
          merchantUserInfo = value;
        });

        if (reviewStatus != MSXBusinessApplicationStatus.notCertified) {
          setState(() {
            currentBusinessLevelModel = businessLevelList.firstWhere((e) {
              return e.level == value.vipLevel;
            });
          });
          setState(() {
            if (currentBusinessLevelModel != null) {
              selectedBusinessLevelModel = currentBusinessLevelModel;
            }
          });
        }

        setState(() {
          if (spotUsdtAssets.decimal >=
              (selectedBusinessLevelModel?.bondQuantity?.decimal ??
                  Decimal.zero)) {
            needTransfer = false;
          } else {
            needTransfer = true;
          }
        });

        if (value.mobile.isNotNullOrEmpty) {
          isTg = false;
          contactInformation = value.mobile ?? '';
        } else if (value.telegram.isNotNullOrEmpty) {
          isTg = true;
          contactInformation = value.telegram ?? '';
        } else if (value.email.isNotNullOrEmpty) {
          isTg = false;
          contactInformation = value.email ?? '';
        }
        setState(() {
          if (contactInformation.isNotNullOrBlank) {
            isHavePhone = true;
          }
        });
      }
      _ifSubmitEnable();
    }).onError((error, stackTrace) {
      logger.e(error.toString());
      _getGuideModel();
    });
  }

  /// 获取国家列表
  void getCountry(MSXMerchantUserInfoResp? userInfo) {
    MSXCountryCodeRepository()
        .getCountryInfos(userBehaviorEnum: MSXUserBehavior.all)
        .then((value) {
      //设置国家和国旗
      var bean = value?.countryList
          ?.firstWhere((element) => element.id == userInfo?.countryId?.toInt());
      if (bean != null) {
        setState(() {
          country = bean.name ?? "--";
          countryLogo = bean.nationalFlagIcon ?? "";
        });
      }
    }).onError((error, stackTrace) {
      logger.e(error.toString());
    });
  }

  /// 判断是否可以提交申请
  void _ifSubmitEnable() {
    if (reviewStatus == MSXBusinessApplicationStatus.auditSuccess ||
        reviewStatus == MSXBusinessApplicationStatus.auditFailed) {
      setState(() {
        _submitEnable = true;
      });
      return;
    }
    if (reviewStatus == MSXBusinessApplicationStatus.underReview) {
      setState(() {
        _submitEnable = false;
      });
      return;
    }
    if (authentication == false) {
      setState(() {
        _submitEnable = false;
      });
      return;
    }
    if (!isHavePhone) {
      setState(() {
        _submitEnable = false;
      });
      return;
    }
    if (needTransfer == true) {
      setState(() {
        _submitEnable = false;
      });
      return;
    }
    if (checked == false) {
      setState(() {
        _submitEnable = false;
      });
      return;
    }
    setState(() {
      _submitEnable = true;
    });
  }

  /// 提交申请
  void _submitApplication() {
    if (authentication == false) {
      XCMToast.warning(context.l10n().otc_auth_tag_tips);
      return;
    }
    if (needTransfer == true) {
      XCMToast.warning(context.l10n().otc_transfer_remind);
      return;
    }
    if (reviewStatus == MSXBusinessApplicationStatus.notCertified &&
        checked == false) {
      XCMToast.warning(
          '${context.l10n().otc_read_agree_tips}${context.l10n().otc_service_agreement}');
      return;
    }
    ;
    var count =
        "${selectedBusinessLevelModel?.bondQuantity.toString().toDecimalString()} $fiatName";
    var telegram = '';
    var email = '';
    if (isTg) {
      telegram = contactInformation;
    } else {
      email = contactInformation;
    }
    showBasicDialog(
      context: context,
      title: context.l10n().jc_reminder,
      content: context.l10n().otc_merchant_auth_apply_tips.format([count]),
      negativeText: context.l10n().cancel,
      positiveText: context.l10n().jc_sure,
      positiveOnPressed: () {
        Navigator.of(context).pop();
        MSXLoading.show();
        MSXP2pRepository()
            .doApplyMerchantUserInfo(
                level: selectedBusinessLevelModel?.level,
                telegram: telegram,
                email: email)
            .then((value) {
          MSXLoading.dismiss();
          _getMerchantInfo();
        }).onError((error, stackTrace) {
          logger.e(error.toString());
          MSXLoading.dismiss();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MSXJCAppBar(
        title: context.l10n().otc_merchant_auth_title,
        actions: [
          InkWell(
            onTap: () => showBusinessEquitiesDialog(context,
                businessLevelList: businessLevelList),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: SizedBox(
                width: 100,
                child: Container(
                  alignment: Alignment.centerRight,
                  child: AutoSizeText(
                      maxLines: 1,
                      minFontSize: 8,
                      context.l10n().c2c_equity_title,
                      style: context
                          .font16()
                          .regular()
                          .copyWith(color: context.cvColors().textFirst)),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                _buildTipsWidget(),
                _buildCarouselWidget(),
                const SizedBox(height: 20),
                ..._buildContentWidgetList(),
              ],
            ),
          ),
        ),
        _buildBottomButton()
      ]),
    );
  }

  /// 提示
  Widget _buildTipsWidget() {
    if (reviewStatus == MSXBusinessApplicationStatus.underReview ||
        reviewStatus == MSXBusinessApplicationStatus.auditFailed) {
      return Container(
          decoration: BoxDecoration(
              color: reviewStatus == MSXBusinessApplicationStatus.underReview
                  ? const Color(0x1FFE8731)
                  : const Color(0x1FFB5151)),
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: SvgPicture.asset(
                  context.asset(
                      reviewStatus == MSXBusinessApplicationStatus.underReview
                          ? MsximageAsset.assetSvgMsxP2pUnderReviewTips
                          : MsximageAsset.assetSvgMsxP2pAuditFailedTips,
                      noDark: true),
                  width: 14,
                  height: 14,
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              Expanded(
                  child: Text(
                reviewStatus == MSXBusinessApplicationStatus.underReview
                    ? context.l10n().c2c_under_review_tips
                    : '${context.l10n().fail_reason} $unPassMsg',
                style: context.font12().regular().copyWith(
                    color: context.cvColors().textFirst, height: 1.5),
              ))
            ],
          ));
    }
    return const SizedBox();
  }

  /// 轮播图
  Widget _buildCarouselWidget() {
    return Container(
        margin: const EdgeInsets.symmetric(
          horizontal: 20,
        ),
        decoration: BoxDecoration(
            border: Border.all(
              color: context.cvColors().divideFirstLine, // 边框颜色
              width: 0.5, // 边框宽度
            ),
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(8)),
        child: Column(
          children: [
            const SizedBox(height: 10),
            CarouselSlider(
              carouselController: _controller,
              options: CarouselOptions(
                height: MSXAppInfoManager().languageIsChinese()?47:55,
                viewportFraction: 1,
                autoPlay: true,
                autoPlayInterval: const Duration(seconds: 5),
                onPageChanged: (index, reason) {
                  setState(() {
                    currentPage = index;
                  });
                },
              ),
              items: _carouselWidgets(context, listModel),
            ),
            SizedBox(
              width: MediaQuery.of(context).size.width - 60,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${currentPage + 1}',
                      softWrap: true,
                      style: context
                          .font10()
                          .copyWith(color: context.cvColors().textFirst)),
                  Text('/${listModel.length}',
                      softWrap: true,
                      style: context
                          .font10()
                          .copyWith(color: context.cvColors().textThird)),
                ],
              ),
            ),
            const SizedBox(height: 6),
          ],
        ));
  }

  /// 中间内容Widget
  List<Widget> _buildContentWidgetList() {
    List<Widget> widgetList = [];
    if (reviewStatus == MSXBusinessApplicationStatus.notCertified) {
      widgetList = [
        _buildTitleWidget(),
        _buildAuthenticationWidget(),
        _buildMerchantLevelWidget(),
        _buildPayMentWidget()
      ];
    }
    if (reviewStatus == MSXBusinessApplicationStatus.underReview ||
        reviewStatus == MSXBusinessApplicationStatus.auditFailed) {
      widgetList = [_buildUnderViewWidget()];
    }
    if (reviewStatus == MSXBusinessApplicationStatus.auditSuccess) {
      widgetList = [_buildAuditSuccessfulWdiget()];
    }
    return widgetList;
  }

  Widget _buildTitleWidget() {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n().c2c_become_certified_merchant,
              style:
                  context.font16().copyWith(fontWeight: MSXFontWeightXT.medium)),
          const SizedBox(height: 4),
          Text(context.l10n().otc_application_sub_title,
              style: context
                  .font12()
                  .copyWith(color: context.cvColors().textSecond)),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  List<Widget> _carouselWidgets(
      BuildContext context, List<MSXOnboardingGuideModel> items) {
    return items.mapIndexed((index, element) {
      return Row(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Image.asset(
              context.asset(element.assetsUrl ?? "", noDark: true),
              width: 36,
              height: 36,
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(element.title ?? "",
                    style: context.font14().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium)),
                const SizedBox(height: 5),
                Text(element.content ?? '',
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textSecond)),
              ],
            ),
          ),
          const SizedBox(
            width: MSXUIConstants.px_20,
          )
        ],
      );
    }).toList();
  }

  /// 实名认证信息widget
  Widget _buildAuthenticationWidget() {
    /// 未实名认证
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().divideFirstLine, // 边框颜色
            width: 0.5, // 边框宽度
          ),
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              if (!authentication) {
                pushToVerification(context);
              }
            },
            child: Row(
              children: [
                SvgPicture.asset(
                  context.asset(
                      (authentication && isHavePhone)
                          ? MsximageAsset.assetSvgMsxP2pAuthenticated
                          : MsximageAsset.assetSvgMsxP2pUncertificated,
                      noDark: false),
                  width: 20,
                  height: 20,
                ),
                const SizedBox(width: 8),
                Text(context.l10n().copytrade_real_name,
                    style: context.font14().medium()),
                const Spacer(),
                Text(
                    authentication
                        ? context.l10n().center_certified
                        : context.l10n().c2c_immediate_authentication,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textSecond)),
                Visibility(
                    visible: !authentication,
                    child: SvgPicture.asset(
                        context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                            noDark: true),
                        width: 12,
                        height: 12,
                        colorFilter: ColorFilter.mode(
                            context.cvColors().textThird, BlendMode.srcIn)))
              ],
            ),
          ),
          Visibility(
              visible: authentication,
              child: Container(
                margin: const EdgeInsets.only(top: 20),
                child: Column(
                  children: [
                    _buildCommonRowItem(
                        titleStr: context.l10n().wallet_fiat_name,
                        contentStr: name),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(context.l10n().otc_origin_country,
                            style: context.font12().copyWith(
                                color: context.cvColors().textSecond)),
                        Row(
                          children: [
                            SizedBox(
                                width: 14,
                                height: 14,
                                child: MSXJCNetWorkImage(
                                  countryLogo,
                                )),
                            const SizedBox(
                              width: 4,
                            ),
                            Text(country,
                                style: context.font12().copyWith(
                                    color: context.cvColors().textFirst,
                                    fontWeight: MSXFontWeightXT.medium))
                          ],
                        )
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.l10n().otc_publishable_fiat,
                            style: context.font12().copyWith(
                                color: context.cvColors().textSecond)),
                        const SizedBox(width: 30),
                        Expanded(
                          child: Text(publishFiat,
                              textAlign: TextAlign.right,
                              style: context.font12().copyWith(
                                  color: context.cvColors().textFirst,
                                  fontWeight: MSXFontWeightXT.medium)),
                        )
                      ],
                    ),
                  ],
                ),
              )),
          Visibility(visible: authentication, child: _buildPhoneWidget())
        ],
      ),
    );
  }

  /// 联系方式
  Widget _buildPhoneWidget() {
    List widgetList = [];
    final lineWidget = Container(
        padding: const EdgeInsets.only(top: 16, bottom: 16),
        child: MSXCommonDividerLine(color: context.cvColors().divideSecondLine));
    widgetList.add(lineWidget);
    if (isHavePhone) {
      widgetList.add(InkWell(
        onTap: () {
          showAddMerchantContactSheet(context, _currentUserDefaultEmail,
              (value, isTelegram) {
            if (mounted) {
              setState(() {
                isHavePhone = true;
                contactInformation = value;
                isTg = isTelegram;
              });
            }
          });

          // showAddPhoneDialog(
          //   context: context,
          // onCompleted: (value, isTelegrqm) {
          //   if (mounted) {
          //     setState(() {
          //       isHavePhone = true;
          //       contactInformation = value;
          //       isTg = isTelegrqm;
          //     });
          //   }
          // },
          // );
        },
        child: _buildCommonRowItem(
            titleStr: context.l10n().c2c_contact_way +
                (isTg ? ' (${context.l10n().c2c_telegram})' : ''),
            contentStr: contactInformation),
      ));
    } else {
      widgetList.add(InkWell(
        onTap: () {
          showAddMerchantContactSheet(context, _currentUserDefaultEmail,
              (value, isTelegram) {
            if (mounted) {
              setState(() {
                isHavePhone = true;
                contactInformation = value;
                isTg = isTelegram;
              });
            }
          });

          // showAddPhoneDialog(
          //   context: context,
          //   onCompleted: (value, isTelegrqm) {
          //     if (mounted) {
          //       setState(() {
          //         isHavePhone = true;
          //         contactInformation = value;
          //         isTg = isTelegrqm;
          //       });
          //     }
          //   },
          // );
        },
        child: Text(context.l10n().c2c_add_contact_way,
            style: context
                .font12()
                .medium()
                .copyWith(color: context.cvColors().main)),
      ));
    }
    return Column(
      children: [...widgetList],
    );
  }

  /// 商家等级widget
  Widget _buildMerchantLevelWidget() {
    return Container(
        margin: const EdgeInsets.only(top: 16, left: 20, right: 20),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        decoration: BoxDecoration(
            border: Border.all(
              color: context.cvColors().divideFirstLine, // 边框颜色
              width: 0.5, // 边框宽度
            ),
            color: context.cvColors().bgFirst,
            borderRadius: BorderRadius.circular(8)),
        child: Column(
          children: [
            InkWell(
              onTap: () {
                showSelectBusinessEquitiesDialog(
                  context,
                  currentBusinessLevelModel: selectedBusinessLevelModel,
                  businessLevelList: businessLevelList,
                  isUpgrade: false,
                  onCompleted: (value) {
                    setState(() {
                      selectedBusinessLevelModel = value;
                      // fiatCount =
                      //     selectedBusinessLevelModel?.bondQuantity ?? '';
                      if (spotUsdtAssets.decimal >=
                          (selectedBusinessLevelModel?.bondQuantity?.decimal ??
                              Decimal.zero)) {
                        needTransfer = false;
                      } else {
                        needTransfer = true;
                      }
                      _ifSubmitEnable();
                    });
                  },
                );
              },
              child: Row(
                children: [
                  SvgPicture.asset(
                    context.asset(
                        selectedBusinessLevelModel == null
                            ? MsximageAsset.assetSvgMsxP2pUncertificated
                            : MsximageAsset.assetSvgMsxP2pAuthenticated,
                        noDark: false),
                    width: 20,
                    height: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(context.l10n().c2c_certified_merchant_level,
                      style: context.font14().medium()),
                  const Spacer(),
                  Text(
                      selectedBusinessLevelModel == null
                          ? context.l10n().c2c_selection_level
                          : context.l10n().c2c_reselect,
                      style: context
                          .font12()
                          .copyWith(color: context.cvColors().textSecond)),
                  SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                          noDark: true),
                      width: 12,
                      height: 12,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn))
                ],
              ),
            ),
            Visibility(
              visible: selectedBusinessLevelModel != null,
              child: Container(
                margin: const EdgeInsets.only(top: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SvgPicture.asset(
                          context.asset(
                              selectedBusinessLevelModel?.levelType?.icon() ??
                                  '',
                              noDark: true),
                          width: 16,
                          height: 16,
                        ),
                        const SizedBox(
                          width: 4,
                        ),
                        Text(
                          selectedBusinessLevelModel?.levelType
                                  ?.title(context) ??
                              '',
                          style: context.font12().copyWith(
                              fontWeight: FontWeight.w500,
                              color: context.cvColors().textFirst),
                        ),
                      ],
                    ),
                    const SizedBox(
                      height: 12,
                    ),
                    _buildCommonRowItem(
                        titleStr: context.l10n().c2c_daily_sales_quota,
                        contentStr:
                            '${selectedBusinessLevelModel?.dailySellAmount.toString().toDecimalString()} USDT'),
                    const SizedBox(
                      height: 10,
                    ),
                    _buildCommonRowItem(
                        titleStr: context.l10n().c2c_daily_purchase_quota,
                        contentStr:
                            '${selectedBusinessLevelModel?.dailyBuyAmount.toString().toDecimalString()} USDT'),
                    const SizedBox(
                      height: 10,
                    ),
                    _buildCommonRowItem(
                        titleStr: context.l10n().futures_margin,
                        contentStr:
                            '${selectedBusinessLevelModel?.bondQuantity.toString().toDecimalString()} USDT')
                  ],
                ),
              ),
            )
          ],
        ));
  }

  /// 审核中
  Widget _buildUnderViewWidget() {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().divideFirstLine, // 边框颜色
            width: 0.5, // 边框宽度
          ),
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n().c2c_application_information,
            style: context.font14().medium(),
          ),
          const SizedBox(
            height: 20,
          ),
          _buildCommonRowItem(
              titleStr: context.l10n().wallet_fiat_name, contentStr: name),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(context.l10n().otc_origin_country,
                  style: context
                      .font12()
                      .copyWith(color: context.cvColors().textSecond)),
              Row(
                children: [
                  SizedBox(
                      width: 14,
                      height: 14,
                      child: MSXJCNetWorkImage(
                        countryLogo,
                      )),
                  const SizedBox(
                    width: 4,
                  ),
                  Text(country,
                      style: context.font12().copyWith(
                          color: context.cvColors().textFirst,
                          fontWeight: MSXFontWeightXT.medium))
                ],
              )
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n().otc_publishable_fiat,
                  style: context
                      .font12()
                      .copyWith(color: context.cvColors().textSecond)),
              const SizedBox(width: 30),
              Expanded(
                child: Text(publishFiat,
                    textAlign: TextAlign.right,
                    style: context.font12().copyWith(
                        color: context.cvColors().textFirst,
                        fontWeight: MSXFontWeightXT.medium)),
              )
            ],
          ),
          const SizedBox(height: 8),
          //cici://
          _buildCommonRowItem(
              titleStr: context.l10n().c2c_contact_way +
                  (isTg ? ' (${context.l10n().c2c_telegram})' : ''),
              contentStr: contactInformation),
          const SizedBox(height: 20),
          const MSXCommonDividerLine(),
          const SizedBox(height: 20),
          Row(
            children: [
              SvgPicture.asset(
                context.asset(merchantUserInfo?.levelType?.icon() ?? '',
                    noDark: true),
                width: 16,
                height: 16,
              ),
              const SizedBox(
                width: 4,
              ),
              Text(
                '${merchantUserInfo?.levelType?.title(context)}',
                style: context.font14().copyWith(
                    fontWeight: FontWeight.w500,
                    color: context.cvColors().textFirst),
              )
            ],
          ),
          const SizedBox(
            height: 12,
          ),
          _buildCommonRowItem(
              titleStr: context.l10n().c2c_daily_sales_quota,
              contentStr:
                  '${currentBusinessLevelModel?.dailySellAmount.toString().toDecimalString()} USDT'),
          const SizedBox(
            height: 8,
          ),
          _buildCommonRowItem(
              titleStr: context.l10n().c2c_daily_purchase_quota,
              contentStr:
                  '${currentBusinessLevelModel?.dailyBuyAmount.toString().toDecimalString()} USDT'),
          const SizedBox(
            height: 8,
          ),
          _buildCommonRowItem(
              titleStr: context.l10n().futures_margin,
              contentStr:
                  '${currentBusinessLevelModel?.bondQuantity.toString().toDecimalString()} USDT')
        ],
      ),
    );
  }

  /// 审核成功页面
  Widget _buildAuditSuccessfulWdiget() {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 20,
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().divideFirstLine, // 边框颜色
            width: 0.5, // 边框宽度
          ),
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              showBasicDialog(
                context: context,
                title: context.l10n().c2c_revocation_merchant_status,
                content: context.l10n().c2c_revocation_merchant_content.format([
                  '${merchantUserInfo?.bondNumber.toString().toDecimalString()}'
                ]),
                negativeText: context.l10n().cancel,
                positiveText: context.l10n().jc_sure,
                positiveOnPressed: () {
                  Navigator.of(context).pop();
                  MSXLoading.show();
                  MSXP2pRepository().doCancelMerchantUserInfo().then((value) {
                    _getMerchantInfo();
                    XCMToast.success(
                        context.l10n().c2c_revocation_merchant_success);
                    MSXLoading.dismiss();
                  }).onError((error, stackTrace) {
                    logger.e(error.toString());
                    MSXLoading.dismiss();
                  });
                },
              );
            },
            child: Row(
              children: [
                Text(
                  '${context.l10n().c2c_present_rate}: ${currentBusinessLevelModel?.levelType?.title(context)}',
                  style: context.font14().medium(),
                ),
                const Spacer(),
                Text(context.l10n().otc_cancel_certification,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textSecond)),
                SvgPicture.asset(
                    context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                        noDark: true),
                    width: 12,
                    height: 12,
                    colorFilter: ColorFilter.mode(
                        context.cvColors().textThird, BlendMode.srcIn))
              ],
            ),
          ),
          const SizedBox(
            height: 20,
          ),
          _buildCommonRowItem(
              titleStr: context.l10n().c2c_daily_sales_quota,
              contentStr:
                  '${currentBusinessLevelModel?.dailySellAmount.toString().toDecimalString()} USDT'),
          const SizedBox(
            height: 8,
          ),
          _buildCommonRowItem(
              titleStr: context.l10n().c2c_daily_purchase_quota,
              contentStr:
                  '${currentBusinessLevelModel?.dailyBuyAmount.toString().toDecimalString()} USDT'),
          const SizedBox(
            height: 8,
          ),
          _buildCommonRowItem(
              titleStr: context.l10n().futures_margin,
              contentStr:
                  '${currentBusinessLevelModel?.bondQuantity.toString().toDecimalString()} USDT'),
          Visibility(
            visible: currentBusinessLevelModel?.level != 5,
            child: const SizedBox(
              height: 20,
            ),
          ),
          Visibility(
            visible: currentBusinessLevelModel?.level != 5,
            child: MSXCommonButton(
              height: 40,
              borderRadius: 20,
              textSize: 14,
              context.l10n().c2c_upgrade_merchant_level,
              enableBackgroundColor: context.cvColors().bgSecond,
              enableTextColor: context.cvColors().textFirst,
              onTap: () {
                //cici: 更改商家联系方式
                showSelectBusinessEquitiesDialog(
                  context,
                  currentBusinessLevelModel: currentBusinessLevelModel,
                  businessLevelList: businessLevelList,
                  isUpgrade: true,
                  bondNumber: merchantUserInfo?.bondNumber,
                  onCompleted: (value) {
                    Navigator.of(context).pop();
                    var telegram = '';
                    var mobile = '';
                    if (isTg) {
                      telegram = contactInformation;
                    } else {
                      mobile = contactInformation;
                    }
                    MSXLoading.show();
                    MSXP2pRepository()
                        .upgradeMerchant(
                            level: value.level,
                            email: mobile,
                            telegram: telegram)
                        .then((isSuccess) {
                      MSXLoading.dismiss();
                      if (isSuccess ?? false) {
                        XCMToast.success(context
                            .l10n()
                            .c2c_upgrade_merchant_success
                            .format(['${value.levelType?.title(context)}']));
                        _getMerchantInfo();
                      } else {
                        XCMToast.error(context.l10n().c2c_upgrade_merchant_failure);
                      }
                    }).onError((error, stackTrace) {
                      MSXLoading.dismiss();
                      if (error is MSXJCBizError) {
                        XCMToast.error(error.message);
                      }
                    });
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 缴纳保证金widget
  Widget _buildPayMentWidget() {
    return Container(
      margin: const EdgeInsets.only(top: 16, left: 20, right: 20),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
          border: Border.all(
            color: context.cvColors().divideFirstLine, // 边框颜色
            width: 0.5, // 边框宽度
          ),
          color: context.cvColors().bgFirst,
          borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              if (needTransfer) {
                pushToTransfer(
                    from: MSXTransferAccountTag.USDTFutures.value,
                    to: MSXTransferAccountTag.Spot.value,
                    currency: fiatName);
              }
            },
            child: Row(
              children: [
                SvgPicture.asset(
                  context.asset(
                      !needTransfer
                          ? MsximageAsset.assetSvgMsxP2pAuthenticated
                          : MsximageAsset.assetSvgMsxP2pUncertificated,
                      noDark: false),
                  width: 20,
                  height: 20,
                ),
                const SizedBox(width: 8),
                Text(context.l10n().c2c_deposit,
                    style: context.font14().medium()),
                const Spacer(),
                Text(
                    needTransfer
                        ? context.l10n().c2c_account_funds
                        : context.l10n().c2c_full_margin,
                    style: context
                        .font12()
                        .copyWith(color: context.cvColors().textSecond)),
                Visibility(
                  visible: needTransfer,
                  child: SvgPicture.asset(
                      context.asset(MsximageAsset.assetSvgMsxIconsCommonArrowRight,
                          noDark: true),
                      width: 12,
                      height: 12,
                      colorFilter: ColorFilter.mode(
                          context.cvColors().textThird, BlendMode.srcIn)),
                )
              ],
            ),
          ),
          const SizedBox(
            height: 12,
          ),
          Text(
            '${context.l10n().c2c_pay_ment_tips.replaceAll('%1s', selectedBusinessLevelModel?.bondQuantity.toString().toDecimalString() ?? '')}USDT',
            style: context
                .font12()
                .copyWith(color: context.cvColors().textThird, height: 1.3),
          ),
        ],
      ),
    );
  }

  Widget _buildCommonRowItem({String titleStr = '', String contentStr = ''}) {
    return Row(
      children: [
        Text(
          titleStr,
          style: context.font12().copyWith(
              fontWeight: FontWeight.w400,
              color: context.cvColors().textSecond),
        ),
        const Spacer(),
        Text(
          contentStr,
          style: context.font12().copyWith(
              fontWeight: FontWeight.w500,
              color: context.cvColors().textFirst),
        ),
      ],
    );
  }

  String get _getButtonTitle {
    var title = '';
    switch (reviewStatus) {
      case MSXBusinessApplicationStatus.notCertified:
        title = context.l10n().otc_confirm_application;
        break;
      case MSXBusinessApplicationStatus.underReview:
        title = context.l10n().c2c_applying;
        break;
      case MSXBusinessApplicationStatus.auditFailed:
        title = context.l10n().otc_recertify;
        break;
      case MSXBusinessApplicationStatus.auditSuccess:
        title = context.l10n().otc_advert_issue;
        break;
      default:
    }
    return title;
  }

  Widget _buildBottomButton() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          Visibility(
            visible: reviewStatus == MSXBusinessApplicationStatus.notCertified,
            child: Row(
              children: [
                MSXCheckboxView(
                  value: checked,
                  paddingTop: 0,
                  onChanged: (value) {
                    setState(() {
                      checked = !checked;
                      _ifSubmitEnable();
                    });
                  },
                ),
                Expanded(
                  child: AutoSizeText.rich(
                    maxLines: 1,
                    minFontSize: 8,
                    TextSpan(children:
                    [
                      TextSpan(
                          text:context.l10n().otc_merchant_auth_tips_agree,
                      ),
                      TextSpan(
                        text:context.l10n().otc_service_agreement,
                        recognizer: TapGestureRecognizer()
                          ..onTap = () {
                            final url = MSXHelpCenter.getZendeskPathUrlWith(
                                MSXHelpCenter.p2pServiceAgreement);
                            pushToWebView(url: url);
                          },
                          style: context
                              .font14()
                              .copyWith(color: context.cvColors().main))
                    ]),
                    strutStyle: const StrutStyle(
                      forceStrutHeight: true,
                    ),
                    style: context
                        .font14()
                        .copyWith(color: context.cvColors().textSecond),
                  ),
                ),
              ]),
          ),
          const SizedBox(height: 16),
          MSXCommonButton(
            _getButtonTitle,
            enable: _submitEnable,
            onTap: () {
              switch (reviewStatus) {
                case MSXBusinessApplicationStatus.notCertified:
                case MSXBusinessApplicationStatus.auditFailed:
                  _submitApplication();
                  break;

                case MSXBusinessApplicationStatus.auditSuccess:
                  context.push(MSXP2pRouters.p2pAdvManagePage);
                  break;
                default:
              }
            },
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
