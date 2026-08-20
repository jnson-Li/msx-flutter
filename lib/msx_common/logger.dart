import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import 'package:msx/main.dart';

var logger = (kDebugMode || kEnableDevTool)
    ? Logger()
    : Logger(
      );
