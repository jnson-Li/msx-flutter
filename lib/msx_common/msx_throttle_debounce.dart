import 'dart:async';

import 'package:flutter/material.dart';

/// 默认时长
const _defaultDuration = Duration(milliseconds: 500);

enum MSXFilterType {
  debounce,
  throttle,
}

class MSXEventFilter {
  static final Map<String, Timer> _wrappers = {};

  /// 防抖
  static VoidCallback debounce(String sign, function,
      {Duration duration = _defaultDuration}) {
    return () {
      execute(sign, function,
          duration: duration, filterType: MSXFilterType.debounce);
    };
  }

  ///节流
  static VoidCallback throttle(String sign, function,
      {Duration duration = _defaultDuration}) {
    return () {
      execute(sign, function,
          duration: duration, filterType: MSXFilterType.throttle);
    };
  }

  static void execute(String sign, function,
      {Duration duration = _defaultDuration,
      MSXFilterType filterType = MSXFilterType.debounce}) {
    switch (filterType) {
      case MSXFilterType.debounce:
        _wrappers[sign]?.cancel();
        break;
      case MSXFilterType.throttle:
        if (_wrappers.containsKey(sign)) {
          return;
        } else {
          function.call();
        }
        break;
    }

    _wrappers[sign] = Timer(duration, () {
      if (filterType == MSXFilterType.debounce) {
        function.call();
      }
      _wrappers[sign]?.cancel();
      _wrappers.remove(sign);
    },
    );
  }

  ///在state的dispose方法里移除Timer
  static void remove(String sign) {
    if (_wrappers.containsKey(sign)) {
      _wrappers[sign]?.cancel();
      _wrappers.remove(sign);
    }
  }

  ///移除所有Timer
  static void clear() {
    _wrappers.forEach((key, value) {
      remove(key);
    });
    _wrappers.clear();
  }

  static void removeState(String hashString) {
    _wrappers.removeWhere((key, value) => key.startsWith(hashString));
  }
}

///State扩展类
///每个State所有的防抖和节流都带有同样的前缀
///方便管理和统一释放资源
extension MSXEventFilterExtension on State {
  stateFilter(String sign, Function function,
      {Duration duration = _defaultDuration,
      MSXFilterType filterType = MSXFilterType.debounce}) {
    MSXEventFilter.execute("${hashCode.toString()}$sign", function,
        duration: duration, filterType: filterType);
  }

  clearStateFilter() {
    MSXEventFilter.removeState(hashCode.toString());
  }
}
