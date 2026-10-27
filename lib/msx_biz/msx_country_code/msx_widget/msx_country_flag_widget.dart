import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_widgets/msx_image.dart';

/// 国家国旗匹配工具类
/// 用于根据国家缩写匹配工程内置的 230 个本地静态高清国旗 PNG 资源，
/// 支持别名映射与格式标准化。
class MSXCountryFlagHelper {
  /// 230 个工程内置支持的国旗编码集合（对应 assets/images/country/ 目录下的文件名）
  static const Set<String> _supportedCountryCodes = {
    'AAT',
    'AC',
    'AD',
    'AE',
    'AF',
    'AG',
    'AI',
    'AL',
    'AM',
    'AO',
    'AR',
    'AS',
    'AT',
    'AU',
    'AW',
    'AZ',
    'BA',
    'BB',
    'BD',
    'BE',
    'BF',
    'BG',
    'BH',
    'BI',
    'BJ',
    'BM',
    'BN',
    'BO',
    'BQ',
    'BR',
    'BS',
    'BT',
    'BW',
    'BY',
    'BZ',
    'CA',
    'CD',
    'CF',
    'CG',
    'CH',
    'CI',
    'CK',
    'CL',
    'CM',
    'CN',
    'CO',
    'CR',
    'CV',
    'CY',
    'CYM',
    'CZ',
    'DE',
    'DJ',
    'DK',
    'DM',
    'DO',
    'DZ',
    'EC',
    'EE',
    'EG',
    'ER',
    'ES',
    'ET',
    'FI',
    'FJ',
    'FK',
    'FM',
    'FO',
    'FR',
    'GA',
    'GB_ENG',
    'GD',
    'GE',
    'GF',
    'GH',
    'GI',
    'GL',
    'GM',
    'GN',
    'GP',
    'GQ',
    'GR',
    'GT',
    'GU',
    'GW',
    'GY',
    'HK',
    'HN',
    'HR',
    'HT',
    'HU',
    'ID',
    'IE',
    'IL',
    'IN',
    'IO',
    'IQ',
    'IR',
    'IS',
    'IT',
    'JE',
    'JM',
    'JO',
    'JP',
    'KE',
    'KG',
    'KH',
    'KI',
    'KM',
    'KN',
    'KP',
    'KR',
    'KW',
    'KZ',
    'LA',
    'LB',
    'LC',
    'LI',
    'LK',
    'LR',
    'LS',
    'LT',
    'LU',
    'LV',
    'LY',
    'MA',
    'MC',
    'MD',
    'ME',
    'MG',
    'MH',
    'MK',
    'ML',
    'MM',
    'MN',
    'MO',
    'MQ',
    'MR',
    'MS',
    'MT',
    'MU',
    'MV',
    'MW',
    'MX',
    'MY',
    'MZ',
    'NA',
    'NC',
    'NE',
    'NG',
    'NI',
    'NL',
    'NO',
    'NP',
    'NR',
    'NU',
    'NZ',
    'OM',
    'PA',
    'PE',
    'PF',
    'PG',
    'PH',
    'PK',
    'PL',
    'PM',
    'PR',
    'PS',
    'PT',
    'PW',
    'PY',
    'QA',
    'RE',
    'RO',
    'RS',
    'RU',
    'RW',
    'SA',
    'SB',
    'SC',
    'SD',
    'SE',
    'SG',
    'SH',
    'SI',
    'SK',
    'SL',
    'SM',
    'SN',
    'SO',
    'SR',
    'ST',
    'SV',
    'SZ',
    'TC',
    'TD',
    'TG',
    'TH',
    'TJ',
    'TK',
    'TL',
    'TM',
    'TN',
    'TO',
    'TR',
    'TT',
    'TV',
    'TW',
    'TZ',
    'UA',
    'UAE',
    'UG',
    'US',
    'UY',
    'UZ',
    'VA',
    'VC',
    'VCT',
    'VE',
    'VI',
    'VN',
    'VU',
    'WF',
    'WS',
    'YE',
    'YU',
    'ZA',
    'ZM',
    'ZR',
    'ZW',
  };

  /// 常见国家简称别名映射表（例如英国 GB -> GB_ENG，开曼群岛 KY -> CYM，澳门 MAC -> MO）
  static const Map<String, String> _countryCodeAliases = {
    'GB': 'GB_ENG',
    'UK': 'GB_ENG',
    'KY': 'CYM',
    'MAC': 'MO',
  };

  /// 根据输入的国家简写（如 "CN"、"US"、"gb"）解析本地国旗 asset 路径。
  /// 若匹配成功返回如 "assets/images/country/CN.png"，否则返回 null。
  static String? getLocalFlagAsset(String? shortName) {
    if (shortName == null || shortName.trim().isEmpty) {
      return null;
    }
    final normalized = shortName.trim().toUpperCase();
    final targetCode = _countryCodeAliases[normalized] ?? normalized;
    if (_supportedCountryCodes.contains(targetCode)) {
      return 'assets/images/country/$targetCode.png';
    }
    return null;
  }
}

/// 国家国旗展示组件
/// 优先加载本地内置的静态国旗 PNG（秒开、零延迟、离线可用），
/// 本地无对应资源时再请求远端图片，并提供优雅的默认占位图，
/// 避免后端域名失效时出现空白或错误展示代币图标的问题。
class MSXCountryFlagWidget extends StatelessWidget {
  /// 国家缩写代码（如 "CN", "US"）
  final String? shortName;

  /// 远端国旗图片 URL（作为本地缺失时的补充或降级）
  final String? flagUrl;

  /// 图标宽度
  final double width;

  /// 图标高度
  final double height;

  /// 图片填充方式
  final BoxFit fit;

  /// 是否裁剪为圆形
  final bool isCircle;

  /// 自定义圆角（如果不为圆形）
  final BorderRadius? borderRadius;

  /// 自定义占位/失败组件
  final Widget? placeholderWidget;

  const MSXCountryFlagWidget({
    super.key,
    this.shortName,
    this.flagUrl,
    this.width = 24,
    this.height = 24,
    this.fit = BoxFit.fill,
    this.isCircle = false,
    this.borderRadius,
    this.placeholderWidget,
  });

  /// 从 MSXCountry 实体构建国旗组件
  factory MSXCountryFlagWidget.fromCountry(
    MSXCountry? country, {
    Key? key,
    double width = 24,
    double height = 24,
    BoxFit fit = BoxFit.fill,
    bool isCircle = false,
    BorderRadius? borderRadius,
    Widget? placeholderWidget,
  }) {
    return MSXCountryFlagWidget(
      key: key,
      shortName: country?.shortName,
      flagUrl: country?.nationalFlagIcon,
      width: width,
      height: height,
      fit: fit,
      isCircle: isCircle,
      borderRadius: borderRadius,
      placeholderWidget: placeholderWidget,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 布局层级：外层按圆形或圆角进行裁剪，内部根据本地静态资源与网络 URL 状态进行三级分流渲染
    Widget content;
    final localAsset = MSXCountryFlagHelper.getLocalFlagAsset(shortName);

    if (localAsset != null) {
      // 第一优先级：本地资源匹配成功，直接加载内置资产，秒开且离线可用；
      // 若异常则降级到远端网络图片或兜底占位图。
      content = Image.asset(
        localAsset,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) =>
            _buildFallbackImage(context),
      );
    } else {
      // 第二优先级：本地无对应小众国家图标时，尝试加载后端下发的远程图片
      content = _buildFallbackImage(context);
    }

    if (isCircle) {
      return ClipOval(
        child: SizedBox(width: width, height: height, child: content),
      );
    } else if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: SizedBox(width: width, height: height, child: content),
      );
    } else {
      // 默认提供 2 像素轻微圆角，避免国旗边缘产生锐利毛刺
      return ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: SizedBox(width: width, height: height, child: content),
      );
    }
  }

  /// 远端网络图片或兜底占位图构建分支
  Widget _buildFallbackImage(BuildContext context) {
    final cleanUrl = flagUrl?.trim() ?? '';
    if (cleanUrl.isNotEmpty) {
      return MSXJCNetWorkImage(
        cleanUrl,
        fit: fit,
        placeholderWidget: _buildPlaceholder(context),
      );
    }
    return _buildPlaceholder(context);
  }

  /// 兜底占位图：采用中性底色与地球图标/国家缩写，替换原有错误的代币金币图标
  Widget _buildPlaceholder(BuildContext context) {
    if (placeholderWidget != null) {
      return placeholderWidget!;
    }

    Color bgColor;
    Color iconColor;
    try {
      bgColor = context.cvColors().bgThird;
      iconColor = context.cvColors().textIconCommonQuaternary;
    } catch (_) {
      bgColor = const Color(0xFFF2F3F5);
      iconColor = const Color(0xFF86909C);
    }

    final code = (shortName ?? '').trim().toUpperCase();

    // 兜底占位容器：展示浅灰色背景与国家缩写文本（如 CN）或通用地球图标
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: bgColor,
        shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius:
            isCircle ? null : (borderRadius ?? BorderRadius.circular(2)),
      ),
      alignment: Alignment.center,
      child: code.isNotEmpty && code.length <= 3
          ? Text(
              code,
              style: TextStyle(
                fontSize: (width * 0.4).clamp(8.0, 11.0),
                fontWeight: FontWeight.w600,
                color: iconColor,
              ),
            )
          : SvgPicture.asset(
              'assets/images/icon/global_simple.svg',
              width: width * 0.6,
              height: height * 0.6,
              colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
            ),
    );
  }
}
