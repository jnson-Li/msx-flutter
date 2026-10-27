import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_biz/msx_futures/msx_common/msx_futures_public_widget.dart';
import 'package:msx/msx_widgets/msx_order_price_edit.dart';

void main() {
  // 现货（币币/RWA）与合约（普通/RWA）分别沿用原布局，验证三处共用入口的手势边界。
  for (final futures in [false, true]) {
    final market = futures ? 'futures' : 'spot';
    testWidgets(
        '$market price, icon and gap edit once without parent navigation',
        (tester) async {
      var edits = 0;
      var navigations = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: GestureDetector(
            onTap: () => navigations++,
            child: Builder(builder: (context) {
              return _priceAction(context,
                  futures: futures, onTap: () => edits++);
            }),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('301'));
      expect(edits, 1);
      await tester.tap(find.byType(SvgPicture));
      expect(edits, 2);
      final priceRect = tester.getRect(find.text('301'));
      final iconRect = tester.getRect(find.byType(SvgPicture));
      await tester.tapAt(
          Offset((priceRect.right + iconRect.left) / 2, priceRect.center.dy));
      expect(edits, 3);
      expect(navigations, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$market noneditable price keeps the original parent action',
        (tester) async {
      var navigations = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: GestureDetector(
            onTap: () => navigations++,
            child: Builder(builder: (context) {
              return _priceAction(context, futures: futures, onTap: null);
            }),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(SvgPicture), findsNothing);
      await tester.tap(find.text('301'));
      expect(navigations, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$market price and icon retain their previous layout',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Builder(builder: (context) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                key: const ValueKey('before'),
                mainAxisSize: MainAxisSize.min,
                children: [_price(futures), _icon(futures)],
              ),
              Container(
                key: const ValueKey('after'),
                child: _priceAction(context, futures: futures, onTap: () {}),
              ),
            ],
          );
        })),
      ));
      await tester.pumpAndSettle();

      final before = find.byKey(const ValueKey('before'));
      final after = find.byKey(const ValueKey('after'));
      expect(tester.getSize(after), tester.getSize(before));
      // 对照原文字和图标的实际渲染尺寸及相对坐标，防止扩大热区时撑高或移动价格。
      for (final content in [find.text('301'), find.byType(SvgPicture)]) {
        final oldContent = find.descendant(of: before, matching: content);
        final newContent = find.descendant(of: after, matching: content);
        expect(tester.getSize(newContent), tester.getSize(oldContent));
        expect(tester.getTopLeft(newContent) - tester.getTopLeft(after),
            tester.getTopLeft(oldContent) - tester.getTopLeft(before));
      }
      expect(tester.takeException(), isNull);
    });
  }
}

Widget _priceAction(BuildContext context,
    {required bool futures, required VoidCallback? onTap}) {
  if (futures) {
    return modifyOrderPrice(
      context: context,
      price: _price(true),
      visible: onTap != null,
      onTap: onTap ?? () => fail('noneditable order must not open edit dialog'),
    );
  }
  return MSXOrderPriceEdit(
    price: _price(false),
    editIcon: _icon(false),
    onTap: onTap,
  );
}

Widget _price(bool futures) {
  const price = Text('301', style: TextStyle(fontSize: 14));
  // 合约现有价格组件带禁用的 InkWell 和上、左间距，外层手势仍须正确响应。
  return futures
      ? const InkWell(
          child: Padding(
            padding: EdgeInsets.only(top: 8, left: 15),
            child: price,
          ),
        )
      : price;
}

Widget _icon(bool futures) {
  if (futures) {
    return Container(
      margin: const EdgeInsets.only(top: 8, left: 2),
      width: 16,
      height: 16,
      child: SvgPicture.asset(MsximageAsset.assetSvgMsxFuturesModify,
          width: 16, height: 16),
    );
  }
  return Padding(
    padding: const EdgeInsets.only(left: 4),
    child: SvgPicture.asset(ImagesIconAsset.assetSvgEditSimpleLine,
        width: 12, height: 12),
  );
}
