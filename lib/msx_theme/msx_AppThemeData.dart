import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:msx/msx_theme/msx_typography.dart';

import 'package:msx/msx_theme/msx_Colors.dart';

class MSXAppThemeData {
  final MSXColors colors;

  MSXAppThemeData(this.colors);

  factory MSXAppThemeData.light() => MSXAppThemeData(MSXColors.light());

  factory MSXAppThemeData.dark() => MSXAppThemeData(MSXColors.dark());
}

class MSXJCThemeData {
  static final MSXColors _lightColors = MSXColors.light();
  static final MSXColors _darkColors = MSXColors.dark();

  static SystemUiOverlayStyle get overlayStyleDark =>
      SystemUiOverlayStyle.light.copyWith(
        systemNavigationBarColor: Colors.black,
        systemNavigationBarIconBrightness: Brightness.light,
        statusBarColor: Colors.transparent,
      );

  static SystemUiOverlayStyle get overlayStyleLight =>
      SystemUiOverlayStyle.dark.copyWith(
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        statusBarColor: Colors.transparent,
      );

  static final dark = ThemeData(
      useMaterial3: false,
      brightness: Brightness.dark,
      fontFamily: "Switzer",
      focusColor: _darkColors.main,
      primaryColor: _darkColors.main,
      scaffoldBackgroundColor: _darkColors.bgFirst,
      cardColor: _darkColors.bgFirst,
      dividerColor: _darkColors.inputBackground,
      highlightColor: Colors.transparent,
      hintColor: _darkColors.textSecond,
      indicatorColor: _darkColors.main,
      expansionTileTheme: ExpansionTileThemeData(
        shape: RoundedRectangleBorder(
          side: BorderSide(width: 1, color: _darkColors.bgStrokePrimaryLine),
          borderRadius: BorderRadius.circular(4),
        ),
        iconColor: _darkColors.textFirst,
        collapsedIconColor: _darkColors.textFirst,
        collapsedShape: RoundedRectangleBorder(
          side: BorderSide(width: 1, color: _darkColors.bgStrokePrimaryLine),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      // datePickerTheme: DatePickerThemeData(headerBackgroundColor: _darkColors.main),
      splashColor: Colors.transparent,
      tabBarTheme: TabBarThemeData(
        dividerHeight: 0,
        tabAlignment: TabAlignment.start,
        indicatorSize: TabBarIndicatorSize.label,
        indicatorColor: _darkColors.main,
        labelPadding: const EdgeInsets.symmetric(horizontal: 15),
        labelColor: _darkColors.textFirst,
        labelStyle: const TextStyle(
          fontSize: 15,
          fontFamily: "Switzer",
          fontWeight: MSXFontWeightXT.medium,
        ),
        unselectedLabelColor: _darkColors.textSecond,
        unselectedLabelStyle: const TextStyle(
          fontSize: 15,
          fontFamily: "Switzer",
          fontWeight: MSXFontWeightXT.medium,
        ),
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) {
            return states.contains(WidgetState.focused)
                ? null
                : Colors.transparent;
          },
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: _darkColors.bgFirst,
          elevation: 1,
          selectedItemColor: _darkColors.textFirst,
          unselectedItemColor: _darkColors.blackWhiteA40,
          unselectedLabelStyle:
              TextStyle(fontSize: 10, color: _darkColors.textSecond),
          selectedLabelStyle: TextStyle(fontSize: 10, color: _darkColors.main)),
      appBarTheme: AppBarTheme(
          color: _darkColors.bgFirst,
          iconTheme: IconThemeData(color: _darkColors.textFirst),
          titleTextStyle: TextStyle(
            color: _darkColors.textFirst,
            fontSize: 18,
            fontWeight: MSXFontWeightXT.medium,
          ),
          elevation: 0),
      textSelectionTheme:
          TextSelectionThemeData(cursorColor: _darkColors.main));
  static final light = ThemeData(
      useMaterial3: false,
      brightness: Brightness.light,
      fontFamily: "Switzer",
      focusColor: _lightColors.main,
      primaryColor: _lightColors.main,
      scaffoldBackgroundColor: _lightColors.bgFirst,
      cardColor: _lightColors.bgFirst,
      dividerColor: _lightColors.inputBackground,
      highlightColor: Colors.transparent,
      hintColor: _lightColors.textSecond,
      indicatorColor: _lightColors.main,
      expansionTileTheme: ExpansionTileThemeData(
        shape: RoundedRectangleBorder(
          side: BorderSide(width: 1, color: _lightColors.bgStrokePrimaryLine),
          borderRadius: BorderRadius.circular(4),
        ),
        iconColor: _lightColors.textFirst,
        collapsedIconColor: _lightColors.textFirst,
        collapsedShape: RoundedRectangleBorder(
          side: BorderSide(width: 1, color: _lightColors.bgStrokePrimaryLine),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      splashColor: Colors.transparent,
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: _lightColors.bgFirst,
          elevation: 1,
          selectedItemColor: _lightColors.textFirst,
          unselectedItemColor: _lightColors.textSecond,
          unselectedLabelStyle:
              TextStyle(fontSize: 10, color: _lightColors.textSecond),
          selectedLabelStyle:
              TextStyle(fontSize: 10, color: _lightColors.main)),
      tabBarTheme: TabBarThemeData(
        dividerHeight: 0,
        tabAlignment: TabAlignment.start,
        indicatorSize: TabBarIndicatorSize.label,
        indicatorColor: _lightColors.main,
        labelPadding: const EdgeInsets.symmetric(horizontal: 15),
        labelColor: _lightColors.textFirst,
        labelStyle: const TextStyle(
          fontSize: 15,
          fontFamily: "Switzer",
          fontWeight: MSXFontWeightXT.medium,
        ),
        unselectedLabelColor: _lightColors.textSecond,
        unselectedLabelStyle: const TextStyle(
          fontSize: 15,
          fontFamily: "Switzer",
          fontWeight: MSXFontWeightXT.medium,
        ),
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith<Color?>(
          (Set<WidgetState> states) {
            return states.contains(WidgetState.focused)
                ? null
                : Colors.transparent;
          },
        ),
      ),
      appBarTheme: AppBarTheme(
          color: _lightColors.bgFirst,
          iconTheme: IconThemeData(color: _lightColors.textFirst),
          titleTextStyle: TextStyle(
            color: _lightColors.textFirst,
            fontSize: 17,
            fontWeight: MSXFontWeightXT.medium,
          ),
          elevation: 0),
      textSelectionTheme:
          TextSelectionThemeData(cursorColor: _darkColors.main));
}
