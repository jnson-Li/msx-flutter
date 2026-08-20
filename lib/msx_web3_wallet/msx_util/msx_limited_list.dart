import 'dart:convert';

class MSXLimitedList<T> {
  final int _maxLength;
  final List<T> _items = [];

  MSXLimitedList({int maxLength = 5}) : _maxLength = maxLength;
  //头插
  void add(T item) {
    final index = _items.indexWhere((e) => e == item);
    if (index != -1) {
      _items.removeAt(index);
    }
    _items.insert(0, item);
    if (_items.length > _maxLength) {
      _items.removeLast();
    }
  }

  void remove(int index) {
    _items.removeAt(index);
  }

  int indexOf(T item) {
    return _items.indexWhere((element) => element == item);
  }

  void forEachIndexed(void Function(int index, T item) action) {
    for (var i = 0; i < _items.length; i++) {
      action(i, _items[i]);
    }
  }

  int indexWhere(bool Function(T) test) {
    return _items.indexWhere(test);
  }

  bool contains(T item) {
    return _items.contains(item);
  }

  List<T> get items => List.unmodifiable(_items);

  int get length => _items.length;

  Map<String, dynamic> toJson() {
    return {
      'items': _items,
    };
  }

  factory MSXLimitedList.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic) fromJsonT, {
    int maxLength = 5,
  }) {
    final list = MSXLimitedList<T>(maxLength: maxLength); // 传递maxLength
    if (json['items'] != null) {
      final items = (json['items'] as List).map(fromJsonT).toList();
      list._items.addAll(items);
    }
    return list;
  }

  String toJsonString() {
    return jsonEncode(toJson());
  }

  static MSXLimitedList<T> fromJsonString<T>(
    String jsonString,
    T Function(dynamic) fromJsonT, {
    int maxLength = 5,
  }) {
    return MSXLimitedList.fromJson(jsonDecode(jsonString), fromJsonT, maxLength: maxLength);
  }
}
