import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

class MSXQuotaShimmerWidget extends StatelessWidget {
  const MSXQuotaShimmerWidget({Key? key}) : super(key: key);

  Widget _shimmerWidget(BuildContext context) {
    List<Widget> list = [];
    for (var i = 0; i < 20; i++) {
      list.add(Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          color: context.cvColors().bgFirst,
          child: Row(
            children: [
              Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        color: context.cvColors().blackWhiteA8,
                        width: 80,
                        height: 10,
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                      Container(
                        color: context.cvColors().blackWhiteA8,
                        width: 80,
                        height: 10,
                      ),
                    ],
                  )),
              Expanded(
                  child: Column(
                    children: [
                      Container(
                        color: context.cvColors().blackWhiteA8,
                        width: 80,
                        height: 10,
                      ),
                      const SizedBox(
                        height: 5,
                      ),
                      Container(
                        color: context.cvColors().blackWhiteA8,
                        width: 80,
                        height: 10,
                      ),
                    ],
                  )),
              Container(
                color: context.cvColors().blackWhiteA8,
                width: 80,
                height: 32,
              )
            ],
          )),
      );
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn());
  }

  @override
  Widget build(BuildContext context) {
    return _shimmerWidget(context);
  }
}
