
import 'package:flutter/material.dart';

class RebilionColors extends ThemeExtension<RebilionColors> {
  const RebilionColors({
    required this.waiting,
    required this.critical,
  });

  final Color waiting;
  final Color critical;

  @override
  RebilionColors copyWith({
    Color? waiting,
    Color? critical,
  }) {
    return RebilionColors(
      waiting: waiting ?? this.waiting,
      critical: critical ?? this.critical,
    );
  }

  @override
  RebilionColors lerp(
    covariant ThemeExtension<RebilionColors>? other,
    double t,
  ) {
    if (other is! RebilionColors) return this;

    return RebilionColors(
      waiting: Color.lerp(waiting, other.waiting, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFF243B6B);

  static ThemeData get light => _buildTheme(
        brightness: Brightness.light,
        background: const Color(0xFFF7F8FA),
        surface: Colors.white,
        text: const Color(0xFF172033),
        waiting: const Color(0xFFF0A52B),
        critical: const Color(0xFFD94343),
      );

  static ThemeData get dark => _buildTheme(
        brightness: Brightness.dark,
        background: const Color(0xFF101521),
        surface: const Color(0xFF1A2232),
        text: const Color(0xFFF2F4F8),
        waiting: const Color(0xFFFFC15A),
        critical: const Color(0xFFFF7373),
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color text,
    required Color waiting,
    required Color critical,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: [
        RebilionColors(
          waiting: waiting,
          critical: critical,
        ),
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: primary,
            width: 1.5,
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
