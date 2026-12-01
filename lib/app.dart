import 'package:flutter/material.dart';

import 'core/tema.dart';
import 'screens/lista_pedidos_screen.dart';

class SolidariedadeApp extends StatelessWidget {
  const SolidariedadeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solidariedade Conectada',
      debugShowCheckedModeBanner: false,
      theme: criarTema(),
      home: const ListaPedidosScreen(),
    );
  }
}
