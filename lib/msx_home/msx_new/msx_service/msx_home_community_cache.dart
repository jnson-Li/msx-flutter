import 'dart:convert';
import 'package:mmkv/mmkv.dart';
import 'package:msx/msx_home/msx_new/msx_model/msx_community_model.dart';
import 'package:msx/msx_home/msx_model/msx_home_model.dart';

class MSXHomeCommunityCache {
  MSXHomeCommunityCache({MMKV? box}) : _box = box ?? MMKV.defaultMMKV();
  final MMKV _box;

  static const String _kDiscover = 'home_community_discover';
  static const String _kAnnouncements = 'home_community_announcements';

  Future<void> saveDiscover(List<MSXCommunityModel> list) async {
    final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
    _box.encodeString(_kDiscover, encoded);
  }

  Future<void> saveAnnouncements(List<MSXHomeArticleModel> list) async {
    final encoded = jsonEncode(list.map((e) => e.toJson()).toList());
    _box.encodeString(_kAnnouncements, encoded);
  }

  List<MSXCommunityModel>? getDiscover() {
    final raw = _box.decodeString(_kDiscover);
    if (raw == null || raw.isEmpty) return null;
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(MSXCommunityModel.fromJson).toList();
  }

  List<MSXHomeArticleModel>? getAnnouncements() {
    final raw = _box.decodeString(_kAnnouncements);
    if (raw == null || raw.isEmpty) return null;
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(MSXHomeArticleModel.fromJson).toList();
  }

  void clear() {
    _box.removeValue(_kDiscover);
    _box.removeValue(_kAnnouncements);
  }
}
