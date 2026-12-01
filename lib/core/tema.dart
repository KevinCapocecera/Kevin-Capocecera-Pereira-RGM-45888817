import 'package:flutter/material.dart';

/// Cores do protótipo, com contraste mínimo de 4,5:1 nos textos (RNF04).
class Cores {
  static const verde = Color(0xFF1E5C45);
  static const verdeClaro = Color(0xFFE2F0E8);
  static const laranja = Color(0xFFB8471A);
  static const laranjaClaro = Color(0xFFFCE6D8);
  static const laranjaTexto = Color(0xFF8A3A0E);
  static const vermelho = Color(0xFFB3261E);
  static const vermelhoClaro = Color(0xFFFBE4E4);
  static const fundo = Color(0xFFF8F5F0);
  static const texto = Color(0xFF1F2A24);
  static const textoSecundario = Color(0xFF4A5550);
}

ThemeData criarTema() {
  const tamanhoMinimo = Size(48, 48);
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Cores.verde,
      primary: Cores.verde,
      secondary: Cores.laranja,
      error: Cores.vermelho,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: Cores.fundo,
    appBarTheme: const AppBarTheme(
      backgroundColor: Cores.verde,
      foregroundColor: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: tamanhoMinimo,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: tamanhoMinimo),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: tamanhoMinimo),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      // Rótulo sempre visível acima do campo, não some ao digitar.
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
  );
}
