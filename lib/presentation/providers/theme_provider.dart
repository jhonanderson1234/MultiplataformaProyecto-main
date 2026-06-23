import 'package:flutter/material.dart';

class ThemeProvider extends ChangeNotifier {
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  // Obtenemos dinámicamente el color de fondo de la app
  Color get backgroundColor => _isDarkMode ? const Color(0xFF121212) : const Color(0xFFF2F3F7);

  // Obtenemos dinámicamente el color de las tarjetas de los módulos
  Color get cardColor => _isDarkMode ? const Color(0xFF1E1E1E) : Colors.white;

  // Color de los textos primarios
  Color get textPrimaryColor => _isDarkMode ? Colors.white : const Color(0xFF1A1A2E);

  // Color de los textos secundarios/muted
  Color get textMutedColor => _isDarkMode ? Colors.white60 : Colors.grey.shade500;
}