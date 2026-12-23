import 'package:flutter/widgets.dart';

import '../theme/styles.dart';
import '../ui/components.dart';

/// Função que ainda não foi trazida da versão atual do app.
class PendingScreen extends StatelessWidget {
  const PendingScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Panel(
    children: [
      Semantics(header: true, child: Text(title, style: AppText.h1)),
      const SizedBox(height: 10),
      Text('Esta tela ainda não chegou na versão em Flutter.', style: AppText.body),
      const SizedBox(height: 6),
      Text('Por enquanto, use o app atual para esta função.', style: AppText.muted),
    ],
  );
}
