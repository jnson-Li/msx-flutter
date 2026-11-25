import 'package:flutter/material.dart';
import 'package:msx/msx_biz/msx_country_code/msx_country_code_page.dart';
import 'package:msx/msx_biz/msx_country_code/msx_enum/msx_country_code_enum.dart';
import 'package:msx/msx_biz/msx_country_code/msx_model/msx_country_code_model.dart';
import 'package:msx/msx_common/msx_basic_data_ext.dart';
import 'package:go_router/go_router.dart';

/// 跳转国家列表页
/// [behavior] 业务类型
/// [isOnlyLocation] 是否只显示国家，不显示编号
/// [onSelect] 选择国家回调事件，需要自己处理路由
Future<MSXCountry?> pushToCountryCodePage(
  BuildContext context, {
  MSXUserBehavior behavior = MSXUserBehavior.all,
  bool isOnlyLocation = false,
  ValueChanged<MSXCountry>? onSelect,
}) {
  return context.push(
      '${MSXCountryCodeRouters.countryCodePage}?behavior=${behavior.value}&isOnlyLocation=$isOnlyLocation',
      extra: onSelect,
  );
}

class MSXCountryCodeRouters {
  static const countryCodePage = '/country-code-page';

  static final routersList = [
    GoRoute(
      path: countryCodePage,
      builder: (context, state) {
        final behavior =
            MSXUserBehavior.fromString(state.queryParams['behavior']) ??
                MSXUserBehavior.all;
        final isOnlyLocation =
            state.queryParams['isOnlyLocation']?.toBool() ?? false;
        ValueChanged<MSXCountry>? onSelect;
        final extra = state.extra;
        if (extra is ValueChanged<MSXCountry>) {
          onSelect = extra;
        }
        final bizType = state.queryParams['bizType'];

        return MSXCountryCodePage(
          behavior: behavior,
          isOnlyLocation: isOnlyLocation,
          bizType: bizType,
          onSelect: onSelect,
        );
      },
    ),
  ];
}
