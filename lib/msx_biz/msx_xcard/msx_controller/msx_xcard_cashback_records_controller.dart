import 'package:get/get.dart';
import 'package:msx/msx_biz/msx_xcard/msx_controller/msx_xcard_controller.dart';
import 'package:msx/msx_biz/msx_xcard/msx_repository/msx_xcard_repository.dart';

class MSXXCardCashbackRecordsController extends GetxController {
  MSXXCardCashbackRecordsController({
    MSXXCardRepository? repository,
  }) : _repository = repository ??
            (Get.isRegistered<MSXXcardController>()
                ? Get.find<MSXXcardController>().repository
                : MSXXCardRepository());

  final MSXXCardRepository _repository;

  final RxList<Map<String, dynamic>> records = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = false.obs;
  final RxInt currentPage = 1.obs;
  final RxInt totalPages = 1.obs;
  final RxInt totalCount = 0.obs;

  final int _pageSize = 10;
  String? _currentCardNo;

  void initLoad(String? cardNo) {
    if (cardNo == null || cardNo.isEmpty) return;
    _currentCardNo = cardNo;
    currentPage.value = 1;
    records.clear();
    _loadData();
  }

  void loadPage(int page) {
    if (isLoading.value || _currentCardNo == null) return;
    if (page < 1 || page > totalPages.value) return;
    if (page == currentPage.value) return;
    currentPage.value = page;
    _loadData();
  }

  Future<void> _loadData() async {
    isLoading.value = true;

    try {
      final res = await _repository.getCardCashback({
        'pageIndex': currentPage.value,
        'pageSize': _pageSize,
        'card_no': _currentCardNo,
      });

      if (res != null) {
        final data = res;
        final List<dynamic> listRaw = data['list'] ?? [];
        final List<Map<String, dynamic>> newList =
            listRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList();

        final int count = data['count'] ?? 0;
        totalCount.value = count;
        int computedPages = (count / _pageSize).ceil();
        totalPages.value = computedPages > 0 ? computedPages : 1;

        records.assignAll(newList);
      }
    } catch (e) {
      // Ignore error for now, or log it
    } finally {
      isLoading.value = false;
    }
  }
}
