import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// 앱 테마 설정을 관리하는 클래스
class AppTheme {
  // 앱에서 사용하는 주요 색상
  static const Color primaryColor = Color(0xFF222222);
  static const Color accentColor = Color(0xFFFFFFFF);
  static const Color backgroundColor = Colors.black;
  static const Color cardColor = Color(0xFF151515);
  static const Color dividerColor = Color(0xFF333333);
  static const Color textPrimaryColor = Colors.white;
  static const Color textSecondaryColor = Color(0xFFAAAAAA);
  static const Color likeColor = Color(0xFF33AA66);
  static const Color dislikeColor = Color(0xFFEE5533);
  
  // 커스텀 색상 - 사용자 설정 가능
  static const Map<String, Color> userColors = {
    'default': Colors.white,
    'green': Color(0xFF33AA66),
    'blue': Color(0xFF3399FF),
    'purple': Color(0xFF9933CC),
    'orange': Color(0xFFFF9933),
  };
  
  // 앱의 메인 다크 테마
  static final ThemeData darkTheme = ThemeData(
    // 기본 밝기 설정
    brightness: Brightness.dark,
    
    // 주요 색상 테마 설정
    primaryColor: primaryColor,
    scaffoldBackgroundColor: backgroundColor,
    canvasColor: backgroundColor,
    cardColor: cardColor,
    dividerColor: dividerColor,
    
    // 앱바 테마
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryColor,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: textPrimaryColor,
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
      iconTheme: IconThemeData(color: textPrimaryColor),
    ),
    
    // 텍스트 테마
    textTheme: TextTheme(
      displayLarge: GoogleFonts.notoSans(
        color: textPrimaryColor,
        fontSize: 24,
        fontWeight: FontWeight.bold,
      ),
      displayMedium: GoogleFonts.notoSans(
        color: textPrimaryColor,
        fontSize: 20,
        fontWeight: FontWeight.bold,
      ),
      displaySmall: GoogleFonts.notoSans(
        color: textPrimaryColor,
        fontSize: 18,
        fontWeight: FontWeight.bold,
      ),
      bodyLarge: GoogleFonts.notoSans(
        color: textPrimaryColor,
        fontSize: 16,
      ),
      bodyMedium: GoogleFonts.notoSans(
        color: textPrimaryColor,
        fontSize: 14,
      ),
      bodySmall: GoogleFonts.notoSans(
        color: textSecondaryColor,
        fontSize: 12,
      ),
    ),
    
    // 버튼 테마
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: textPrimaryColor,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
    
    // 아웃라인 버튼 테마
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: textPrimaryColor,
        side: const BorderSide(color: dividerColor),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
    
    // 텍스트 버튼 테마
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: textPrimaryColor,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        textStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),
    
    // 입력 필드 테마
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardColor,
      hintStyle: const TextStyle(color: textSecondaryColor),
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: accentColor),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: dislikeColor),
      ),
    ),
    
    // 카드 테마
    cardTheme: CardTheme(
      color: cardColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: dividerColor),
      ),
      margin: const EdgeInsets.all(0),
    ),
    
    // 아이콘 테마
    iconTheme: const IconThemeData(
      color: textPrimaryColor,
      size: 24,
    ),
    
    // 슬라이더 테마
    sliderTheme: SliderThemeData(
      activeTrackColor: accentColor,
      inactiveTrackColor: dividerColor,
      thumbColor: accentColor,
      trackHeight: 2.0,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8.0),
    ),
    
    // 컬러스키마
    colorScheme: const ColorScheme.dark(
      primary: primaryColor,
      secondary: accentColor,
      background: backgroundColor,
      surface: cardColor,
      onPrimary: textPrimaryColor,
      onSecondary: backgroundColor,
      onBackground: textPrimaryColor,
      onSurface: textPrimaryColor,
      error: dislikeColor,
      onError: textPrimaryColor,
    ),
  );
  
  // 사용자 정의 폰트 스타일
  static TextStyle getUserFontStyle(String fontType, TextStyle baseStyle) {
    switch (fontType) {
      case 'casual':
        return GoogleFonts.nanumPenScript(
          textStyle: baseStyle,
        );
      case 'serious':
        return GoogleFonts.notoSerif(
          textStyle: baseStyle,
        );
      case 'modern':
        return GoogleFonts.montserrat(
          textStyle: baseStyle,
        );
      default:
        return baseStyle;
    }
  }
} 