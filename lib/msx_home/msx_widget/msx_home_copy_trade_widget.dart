// import 'dart:math';

// import 'package:auto_size_text/auto_size_text.dart';
// import 'package:dartx/dartx.dart';
// import 'package:fl_chart/fl_chart.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_svg/svg.dart';
// import 'package:msx/msx_common/msx_basic_extension.dart';
// import 'package:msx/msx_common/msx_context_extension.dart';
// import 'package:msx/msx_common/msx_dateformat.dart';
// import 'package:msx/msx_common/msx_string_extension.dart';
// import 'package:msx/msx_futures/msx_core/msx_futures_decimal_extension.dart';
// import 'package:msx/msx_home/msx_model/msx_home_model.dart';
// import 'package:msx/msx_theme/msx_typography.dart';
// import 'package:msx/msx_widgets/msx_image.dart';
// import 'package:msx/generated/jc_assets.dart';

// class MSXHomeCopyTradeWidgetChart {
//   String? amount;
//   int? time;

//   MSXHomeCopyTradeWidgetChart({this.amount, this.time});

//   MSXHomeCopyTradeWidgetChart.fromChart(MSXFuturesCopyTradeChart chart) {
//     amount = chart.amount;
//     time = chart.time;
//   }
// }

// class MSXHomeCopyTradeWidgetLeader {
//   /// 头像
//   String? avatar;

//   /// 昵称
//   String? nickName;

//   /// 用户id
//   int? accountId;

//   /// 收益率
//   double? profitRate;

//   /// 历史收益率
//   List<MSXHomeCopyTradeWidgetChart>? historyProfitRates;

//   MSXHomeCopyTradeWidgetLeader(
//       {this.avatar,
//       this.nickName,
//       this.accountId,
//       this.profitRate,
//       this.historyProfitRates});

//   MSXHomeCopyTradeWidgetLeader.fromLeader(MSXFuturesCopyTradeLeader leader) {
//     avatar = leader.avatar;
//     nickName = leader.nickName;
//     accountId = leader.accountId;
//     profitRate = leader.incomeRate?.toDoubleOrNull();
//     historyProfitRates = leader.chart
//         ?.map((e) => MSXHomeCopyTradeWidgetChart.fromChart(e))
//         .toList();
//   }
// }

// class MSXHomeCopyTradeWidget extends StatefulWidget {
//   const MSXHomeCopyTradeWidget(
//       {super.key, this.leaders, this.onCopyTrade, this.onFollow});

//   /// 带单员
//   final List<MSXHomeCopyTradeWidgetLeader>? leaders;

//   /// 跳转合约跟单首页
//   final VoidCallback? onCopyTrade;

//   /// 跟单带单员
//   final ValueChanged<MSXHomeCopyTradeWidgetLeader>? onFollow;

//   @override
//   State<MSXHomeCopyTradeWidget> createState() => MSXHomeCopyTradeWidgetState();
// }

// class MSXHomeCopyTradeWidgetState extends State<MSXHomeCopyTradeWidget> {
//   @override
//   Widget build(BuildContext context) {
//     const double cardWidth = 150;
//     final shimmerCardWidth = (MediaQuery.of(context).size.width - 32 - 10) / 2;
//     final leaderList = widget.leaders;
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 10),
//       child: Column(
//         children: [
//           InkWell(
//             onTap: widget.onCopyTrade,
//             child: Container(
//               padding: const EdgeInsets.symmetric(horizontal: 16),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     context.l10n().home_futures_copy_trade,
//                     style:
//                         context.h2().copyWith(fontWeight: MSXFontWeightXT.medium),
//                   ),
//                   SvgPicture.asset(
//                     context.asset(MsximageAsset.assetSvgMsxIconsRightArrowIcon, noDark: true),
//                     width: 6,
//                     height: 10,
//                     colorFilter: ColorFilter.mode(
//                         context.cvColors().textDisable,
//                         BlendMode.srcIn),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//           const SizedBox(height: 8),
//           leaderList != null
//               ? SizedBox(
//                   width: MediaQuery.of(context).size.width,
//                   height: 150,
//                   child: ListView.builder(
//                       padding: const EdgeInsets.symmetric(horizontal: 11),
//                       scrollDirection: Axis.horizontal,
//                       itemBuilder: ((context, index) {
//                         return SizedBox(
//                             width: cardWidth + 10,
//                             child: MSXCopyTradeCardWidget(
//                                 leader: leaderList[index],
//                                 onFollow: widget.onFollow));
//                       }),
//                       itemCount: leaderList.length),
//                 )
//               : Padding(
//                   padding: const EdgeInsets.symmetric(horizontal: 16),
//                   child: Row(
//                     children: [
//                       SizedBox(
//                           width: shimmerCardWidth,
//                           height: 150,
//                           child: const MSX_CopyTradeCardShimmerWidget()),
//                       const SizedBox(width: 10),
//                       SizedBox(
//                           width: shimmerCardWidth,
//                           height: 150,
//                           child: const MSX_CopyTradeCardShimmerWidget())
//                     ],
//                   ),
//                 ),
//         ],
//       ),
//     );
//   }

//   @override
//   void didChangeDependencies() {
//     super.didChangeDependencies();
//   }
// }

// class MSXCopyTradeCardWidget extends StatelessWidget {
//   const MSXCopyTradeCardWidget({required this.leader, this.onFollow});

//   /// 带单员信息
//   final MSXHomeCopyTradeWidgetLeader leader;

//   /// 跟单带单员
//   final ValueChanged<MSXHomeCopyTradeWidgetLeader>? onFollow;

//   @override
//   Widget build(BuildContext context) {
//     var list = leader.historyProfitRates
//         ?.filter((e) => e.time != 0)
//         .sortedByDescending((e) => e.time ?? 0)
//         .toList();

//     double divisor = 1;
//     double cutRate = 0;
//     if (list != null) {
//       double maxValue = list
//               .reduce((value, element) => (value.amount?.toDouble() ?? 0) >
//                       (element.amount?.toDouble() ?? 0)
//                   ? value
//                   : element)
//               .amount
//               ?.toDouble() ??
//           0;
//       double minValue = list
//               .reduce((value, element) => (value.amount?.toDouble() ?? 0) <
//                       (element.amount?.toDouble() ?? 0)
//                   ? value
//                   : element)
//               .amount
//               ?.toDouble() ??
//           0;

//       final intLength =
//           (maxValue - minValue).decimal.toBigInt().abs().toString().length;
//       if (intLength > 6) {
//         divisor = pow(10, intLength - 6).toDouble();
//       }

//       if (maxValue == minValue) {
//         cutRate = maxValue < 0 ? 1 : 0;
//       } else {
//         if (maxValue >= 0 && minValue >= 0) {
//           cutRate = 0;
//         } else if (maxValue <= 0 && minValue <= 0) {
//           cutRate = 1;
//         } else {
//           cutRate = maxValue / (maxValue - minValue);
//         }
//       }
//     }

//     final chartData = LineChartData(
//       lineTouchData: LineTouchData(enabled: false),
//       gridData: FlGridData(
//         show: true,
//         drawVerticalLine: false,
//         getDrawingHorizontalLine: (value) {
//           return FlLine(
//               color: context.cvColors().blackWhiteA8,
//               strokeWidth: 1,
//               dashArray: [2, 2]);
//         },
//         checkToShowHorizontalLine: (double value) {
//           return value == 0;
//         },
//       ),
//       titlesData: FlTitlesData(show: false),
//       borderData: FlBorderData(show: false),
//       lineBarsData: [
//         LineChartBarData(
//           spots: list?.mapIndexed((index, e) {
//                 return FlSpot(
//                     index.toDouble(), (e.amount?.toDouble() ?? 0) / divisor);
//               }).toList() ??
//               const [FlSpot(0, 0)],
//           isCurved: true,
//           color: cutRate == 0
//               ? context.cvColors().positive
//               : cutRate == 1
//                   ? context.cvColors().negative
//                   : null,
//           gradient: (cutRate == 0 || cutRate == 1)
//               ? null
//               : LinearGradient(
//                   begin: Alignment.topCenter,
//                   end: Alignment.bottomCenter,
//                   // stops 两个值相同时 gradient 有几率报错，使用 1/30 为渐变区规避此 bug
//                   stops: [
//                     cutRate - 0.015 < 0 ? cutRate : cutRate - 0.015,
//                     cutRate + 0.015 > 1 ? cutRate : cutRate + 0.015
//                   ],
//                   colors: [
//                     context.cvColors().positive,
//                     context.cvColors().negative,
//                   ],
//                 ),
//           barWidth: 1,
//           dotData: FlDotData(show: false),
//           belowBarData: BarAreaData(
//             show: true,
//             cutOffY: 0,
//             applyCutOffY: true,
//             gradient: LinearGradient(
//               begin: Alignment.topCenter,
//               end: Alignment.bottomCenter,
//               colors: [
//                 context.cvColors().positive.withOpacity(0.4),
//                 context.cvColors().positive.withOpacity(0),
//               ],
//             ),
//           ),
//           aboveBarData: BarAreaData(
//             show: true,
//             cutOffY: 0,
//             applyCutOffY: true,
//             gradient: LinearGradient(
//               begin: Alignment.bottomCenter,
//               end: Alignment.topCenter,
//               colors: [
//                 context.cvColors().negative.withOpacity(0.4),
//                 context.cvColors().negative.withOpacity(0),
//               ],
//             ),
//           ),
//         ),
//       ],
//     );

//     return Padding(
//       padding: const EdgeInsets.symmetric(horizontal: 5),
//       child: Container(
//         padding: const EdgeInsets.symmetric(horizontal: 14),
//         decoration: BoxDecoration(
//             border:
//                 Border.all(color: context.cvColors().blackWhiteA8, width: 0.5),
//             borderRadius: BorderRadius.circular(10)),
//         child: InkWell(
//           onTap: () {
//             onFollow?.call(leader);
//           },
//           child: Column(
//             mainAxisAlignment: MainAxisAlignment.center,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Container(
//                     width: 20,
//                     height: 20,
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                     clipBehavior: Clip.antiAlias,
//                     child: MSXJCNetWorkImage(leader.avatar ?? ''),
//                   ),
//                   const SizedBox(width: 6),
//                   Expanded(
//                     child: AutoSizeText(
//                       leader.nickName ?? '-',
//                       style: context.h4().copyWith(
//                           color: context.cvColors().textSecond),
//                       maxLines: 1,
//                     ),
//                   )
//                 ],
//               ),
//               const SizedBox(height: 16),
//               SizedBox(
//                 width: double.infinity,
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   crossAxisAlignment: CrossAxisAlignment.center,
//                   children: [
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         mainAxisSize: MainAxisSize.min,
//                         children: [
//                           AutoSizeText(
//                             context
//                                 .l10n()
//                                 .copytrade_profit_rate_days
//                                 .format(['7']),
//                             style: context.h6(),
//                             maxLines: 1,
//                           ),
//                           const SizedBox(height: 8),
//                           AutoSizeText(
//                             '${(leader.profitRate ?? 0) < 0 ? '' : '+'}${((leader.profitRate ?? 0) * 100).toDecimalString(minDigits: 2, scale: 2)}%',
//                             style: context.h1().copyWith(
//                                   color: (leader.profitRate ?? 0) < 0
//                                       ? context.cvColors().negative
//                                       : context.cvColors().positive,
//                                   fontWeight: MSXFontWeightXT.medium,
//                                 ),
//                             maxLines: 1,
//                           ),
//                         ],
//                       ),
//                     ),
//                     SizedBox(
//                       width: 40,
//                       child: AspectRatio(
//                         aspectRatio: 2,
//                         child: LineChart(chartData),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               const SizedBox(height: 16),
//               Row(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Text(
//                     context.l10n().copytrade_copy_trade,
//                     style: context.h8().copyWith(
//                         color: context.cvColors().textFirst),
//                   ),
//                   const SizedBox(width: 2),
//                   SvgPicture.asset(
//                     context.asset(MsximageAsset.assetSvgMsxHomeArrowRight, noDark: true),
//                     width: 14,
//                     height: 14,
//                     colorFilter: ColorFilter.mode(
//                         context.cvColors().textFirst,
//                         BlendMode.srcIn),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }

// class MSX_CopyTradeCardShimmerWidget extends StatelessWidget {
//   const MSX_CopyTradeCardShimmerWidget();

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: const EdgeInsets.symmetric(horizontal: 14),
//       decoration: BoxDecoration(
//           border:
//               Border.all(color: context.cvColors().blackWhiteA8, width: 0.5),
//           borderRadius: BorderRadius.circular(10)),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         crossAxisAlignment: CrossAxisAlignment.start,
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text(
//             'Nickname',
//             style: context
//                 .h4()
//                 .copyWith(color: context.cvColors().textSecond),
//           ).intoShimmer(context),
//           const SizedBox(height: 16),
//           Stack(
//             alignment: Alignment.centerLeft,
//             children: [
//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Text(
//                     context.l10n().copytrade_profit_rate_days.format(['7']),
//                     style: context.h6(),
//                   ).intoShimmer(context),
//                   const SizedBox(height: 8),
//                   Text(
//                     '+0.00%',
//                     style: context.h1().copyWith(
//                           color: context.cvColors().positive,
//                           fontWeight: MSXFontWeightXT.medium,
//                         ),
//                   ).intoShimmer(context),
//                 ],
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           Text(
//             context.l10n().copytrade_copy_trade,
//             style: context
//                 .h8()
//                 .copyWith(color: context.cvColors().textFirst),
//           ).intoShimmer(context),
//         ],
//       ),
//     );
//   }
// }
