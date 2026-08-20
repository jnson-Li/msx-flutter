// import 'package:flutter/material.dart';
// import 'package:msx/msx_common/msx_context_extension.dart';
// import 'package:msx/msx_shared/msx_utils/msx_image_extension.dart';
// import 'package:msx/msx_theme/msx_typography.dart';
// import 'package:go_router/go_router.dart';
//
// typedef WalletSelectWithdrawTypeCallBack = Function(int index);
//
// class MSXWalletSelectWithdrawType extends StatelessWidget {
//   const MSXWalletSelectWithdrawType({super.key, required this.callBack});
//
//   final WalletSelectWithdrawTypeCallBack callBack;
//
//   @override
//   Widget build(BuildContext context) {
//     return Padding(
//       padding: const EdgeInsets.only(left: 16, right: 16),
//       child: ListView(
//         children: [
//           getInner(context),
//           const SizedBox(
//             height: 16,
//           ),
//           getOutter(context)
//         ],
//       ),
//     );
//   }
//
//   Widget getOutter(BuildContext context) {
//     return InkWell(
//       onTap: () {
//         callBack(1);
//         context.pop();
//       },
//       child: Container(
//         padding: const EdgeInsets.only(left: 16),
//         height: 70,
//         decoration: BoxDecoration(
//             color: context.cvColors().inputBackground,
//             borderRadius: const BorderRadius.all(Radius.circular(4))),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Text(
//               context.l10n().wallet_withdraw_select_interior_title,
//               style: context.h2(),
//             ),
//             Text(
//               context.l10n().wallet_withdraw_select_interior_content,
//               style: context.h4(),
//             )
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget getInner(BuildContext context) {
//     return InkWell(
//       onTap: () {
//         callBack(0);
//         context.pop();
//       },
//       child: Container(
//         padding: const EdgeInsets.only(left: 16),
//         height: 70,
//         decoration: BoxDecoration(
//             color: context.cvColors().inputBackground,
//             borderRadius: const BorderRadius.all(Radius.circular(4))),
//         child: Row(
//           children: [
//             Padding(
//               padding: EdgeInsets.symmetric(horizontal: 12),
//               child: context.walletInternalTransferImage(),
//             ),
//             Expanded(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(
//                     context.l10n().wallet_transfer_type_out,
//                     style: context.h2(),
//                   ),
//                   Text(
//                     context.l10n().wallet_withdraw_blockchain_content,
//                     style: context.h4(),
//                   )
//                 ],
//               ),
//             ),
//             SizedBox(width: 12)
//           ],
//         ),
//       ),
//     );
//   }
// }
