import 'package:flutter/cupertino.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_lang_utils.dart';

class MSXFuturesDataUtil {
  String? getSymbolName(
      {required MSXFuturesSymbolModel? symbol,
      bool? isShowName,
      required BuildContext context}) {
    if (symbol == null) {
      return "";
    } else {
      switch (symbol.contractType) {
        case "PREDICT":
          return MSXAppInfoManager().appInfo?.lang ==
                      MSXLanguageUtils.getZendeskLanguageCode("zh_CN") ||
                  MSXAppInfoManager().appInfo?.lang ==
                      MSXLanguageUtils.getZendeskLanguageCode("zh_tw")
              ? symbol.cnName.replaceAll("_", "")
              : symbol.enName.replaceAll("_", "");
        case "PERPETUAL":
          return "${symbol.symbol.toUpperCase().replaceAll("_", "")} ${context.l10n().flutter_futures_contract_swap}";
        default:
          if (isShowName == null || isShowName == false) {
            List<String> names = symbol.symbol.split("_") ?? [];
            if (names.isEmpty) {
              return "";
            } else {
              return names[0].toUpperCase() +
                  names[1].toUpperCase() +
                  names[2].substring(2, 6).replaceAll("_", "");
            }
          } else {
            List<String> names = (MSXAppInfoManager().appInfo?.lang ==
                        MSXLanguageUtils.getZendeskLanguageCode("zh_CN") ||
                    MSXAppInfoManager().appInfo?.lang ==
                        MSXLanguageUtils.getZendeskLanguageCode("zh_tw"))
                ? symbol.cnName.split(" ")
                : symbol.enName.split(" ");
            if (names.isEmpty) {
              return "";
            } else {
              return "${names[0].toUpperCase().replaceAll("_", "")} ${names[1]} ${names[2].substring(2, 6)}";
            }
          }
      }
    }
  }
}
