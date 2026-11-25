import 'package:flutter/foundation.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_frozen_summary.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_widgets/msx_empty_data_widget.dart';
import 'package:intl/intl.dart';
import 'package:pull_to_refresh/pull_to_refresh.dart';

class MSXWalletSpotUnlockHistory extends StatefulWidget {
  final String currency;

  const MSXWalletSpotUnlockHistory({super.key, required this.currency});

  @override
  State<StatefulWidget> createState() {
    return MSXWalletSpotUnlockHistoryState();
  }
}

class MSXWalletSpotUnlockHistoryState extends State<MSXWalletSpotUnlockHistory> {
  final RefreshController _refreshController =
      RefreshController(initialRefresh: false);

  List<MSXWalletUnlockRecords> records = [];
  int currentPage = 1;

  bool hasNext = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          SizedBox(
            height: records.length < 10 ? 300 : 500,
            child: SmartRefresher(
                enablePullUp: hasNext,
                enablePullDown: false,
                onRefresh: () {},
                onLoading: () {
                  currentPage = currentPage + 1;
                  getRecords(currentPage);
                },
                controller: _refreshController,
                child: getBody()),
          )
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    getRecords(currentPage);
  }

  getRecords(int page) async {
    MSXWalletRepository().getUnlockRecords(widget.currency, page.toString()).then(
        (value) {
      setState(() {
        hasNext = (value?.length ?? 0) >= 10;
        if (page == 1) {
          records = value ?? [];
        } else {
          records.addAll(value ?? []);
        }
        _refreshController.loadComplete();
        _refreshController.refreshCompleted();
      });
    }, onError: (error) {
      if (kDebugMode) {
      }
    },
    );
  }

  Widget getItem(int index) {
    MSXWalletUnlockRecords record = records[index];
    DateTime date =
    DateTime.fromMillisecondsSinceEpoch(record.createdTime?.toInt() ?? 0);

    String formattedDate = DateFormat('yyyy-MM-dd HH:mm:ss').format(date);
    return Container(
      color: index % 2 == 0
          ? context.cvColors().bgInputBoxBg
          : context.cvColors().bgFirst,
      // height: 45,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  textAlign: TextAlign.center,
                  formattedDate,
                  style: context.h4().copyWith(
                      color: context.cvColors().textFirst),
                ),
              ),
              Container(
                height: 45,
                color: context.cvColors().bgStrokeTertiaryLine,
                width: 1,
              ),
              Expanded(
                child: Text(
                  textAlign: TextAlign.center,
                  record.amount.toString().toDecimalString() ?? '',
                  style: context.h4().copyWith(
                      color: context.cvColors().textFirst),
                ),
              ),
            ],
          ),
          Opacity(
            opacity: index == records.length - 1 ? 0.0 : 1.0,
            child: Container(
              height: 1,
              color: context.cvColors().bgStrokeTertiaryLine,
            ),
          ),
        ],
      ),
    );
  }

  Widget getBody() {
    List<Widget> items = [];
    if (records.isNotEmpty) {
      for (var i = 0; i < records.length; i++) {
        items.add(getItem(i));
      }
    }

    return records.isEmpty
        ? MSXEmptyDataWidget(
            prompt: context.l10n().no_data,
            top: 50,
            drawablePadding: 10,
          )
        : SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Container(
              decoration: BoxDecoration(
                color: context.cvColors().bgFirst,
                borderRadius: BorderRadius.circular(5.0),
                border: Border.all(
                    color: context.cvColors().bgStrokeTertiaryLine, width: 1),
              ),
              child: Column(
                children: [
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              textAlign: TextAlign.center,
                              context.l10n().k_line_chart_date,
                              style: context.h4().copyWith(
                                  color:
                                      context.cvColors().textFirst),
                            ),
                          ),
                          Container(
                            height: 45,
                            color: context.cvColors().bgStrokeTertiaryLine,
                            width: 1,
                          ),
                          Expanded(
                            child: Text(
                              textAlign: TextAlign.center,
                              "${context.l10n().count}(${widget.currency.toUpperCase()})",
                              style: context.h4().copyWith(
                                  color:
                                      context.cvColors().textFirst),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        height: 1,
                        color: context.cvColors().bgStrokeTertiaryLine,
                      )
                    ],
                  ),
                  ...items
                ],
              ),
            ),
          );
  }
}
