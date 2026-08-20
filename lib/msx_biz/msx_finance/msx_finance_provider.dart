import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:msx/msx_home/msx_model/msx_currency_config.dart';
import 'package:msx/msx_biz/msx_finance/msx_dialog/msx_finance_filter_dialog.dart';

final coinConfigListProvider = StateProvider<List<MSXCurrencyConfig?>>((ref) => []);
final currencyConvertMapProvider = StateProvider<Map?>((ref) => {});

// 理财总览搜索text
final financeSearchTextProvider = StateProvider<String>((ref) => "");
// 理财总览已筛选项
final financeFilterListProvider = StateProvider<List<MSXFinanceFilterItem>>((ref) => []);

// 理财宝搜索text
final savingsSearchTextProvider = StateProvider<String>((ref) => "");
// 理财宝已筛选项
final savingsFilterListProvider = StateProvider<List<MSXFinanceFilterItem>>((ref) => []);

// Launchpool 进行中数目
final LaunchpoolListNumProvider = StateProvider<int?>((ref) => null);

// 是否不是新用户
final isNotNewUserProvider = StateProvider<bool?>((ref) => null);

