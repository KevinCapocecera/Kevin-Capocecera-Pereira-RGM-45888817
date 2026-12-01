import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'firebase_options.dart';
import 'repositories/firestore/firebase_auth_repository.dart';
import 'repositories/firestore/firestore_doacao_repository.dart';
import 'repositories/firestore/firestore_instituicao_repository.dart';
import 'repositories/firestore/firestore_pedido_repository.dart';
import 'services/doacao_service.dart';
import 'services/instituicao_service.dart';
import 'services/pedido_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Camada de persistência: a única que conhece o Firebase.
  final db = FirebaseFirestore.instance;
  final auth = FirebaseAuthRepository(FirebaseAuth.instance);
  final pedidos = FirestorePedidoRepository(db);
  final instituicoes = FirestoreInstituicaoRepository(db);
  final doacoes = FirestoreDoacaoRepository(db);

  // Camada de serviços, disponibilizada para as telas pelo Provider.
  runApp(
    MultiProvider(
      providers: [
        Provider<PedidoService>(
            create: (_) => PedidoService(pedidos, instituicoes, auth)),
        Provider<DoacaoService>(create: (_) => DoacaoService(doacoes, pedidos)),
        Provider<InstituicaoService>(
            create: (_) => InstituicaoService(instituicoes, auth)),
      ],
      child: const SolidariedadeApp(),
    ),
  );
}
