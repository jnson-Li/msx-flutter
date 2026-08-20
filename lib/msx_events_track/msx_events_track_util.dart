import 'package:flutter/foundation.dart';
import 'package:sensors_analytics_flutter_plugin/sensors_analytics_flutter_plugin.dart';

class MSXEventsTrackUtil {
  static track(String eventName, {Map<String, dynamic>? properties}) {
    SensorsAnalyticsFlutterPlugin.track(eventName, properties);
  }
}
