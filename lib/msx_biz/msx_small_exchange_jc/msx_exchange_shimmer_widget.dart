import 'package:flutter/material.dart';
import 'package:msx/msx_common/msx_basic_extension.dart';
import 'package:msx/msx_common/msx_context_extension.dart';

class MSXExchangeShimmerWidget extends StatelessWidget {
  const MSXExchangeShimmerWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return _shimmerWidget(context);
  }

  Widget _shimmerWidget(BuildContext context) {
    List<Widget> list = [];
    for (var i = 0; i < 20; i++) {
      list.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Container(
                      color: context.cvColors().blackWhiteA8,
                      height: 30,
                    ),
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Expanded(
                    flex: 2,
                    child: Container(
                      color: context.cvColors().blackWhiteA8,
                      height: 30,
                    ),
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Expanded(
                    flex: 1,
                    child: Container(
                      color: context.cvColors().blackWhiteA8,
                      height: 30,
                    ),
                  )
                ],
              ),
              const SizedBox(
                height: 8,
              ),
              Container(
                color: context.cvColors().bgStrokePrimaryLine,
                height: 1,
                width: double.infinity,
              )
            ],
          ),
        ),
      );
    }
    return SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: list.intoColumn(),
    );
  }
}
