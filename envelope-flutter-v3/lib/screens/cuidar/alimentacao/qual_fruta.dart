import 'package:flutter/material.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/despensa/comidas.dart' show comidas;
import '../../../core/providers/comida_provider.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';

/// As frutas de casa vêm primeiro; "fruta" sem nome só para quem não sabe.
Future<String?> escolherFruta(BuildContext context, MinhaComida m) {
  final casa = {for (final p in const ['banana', 'fruta']) for (final k in m.casa.doPrato(p)) if (frutaComNome(comidas[k]!.prato)) comidas[k]!.prato};
  Map<String, String> nomes(Iterable<String> l) => {for (final k in l.toList()..sort((a, b) => limpar(alimentos[a]!.nome).compareTo(limpar(alimentos[b]!.nome)))) k: alimentos[k]!.nome};
  return abrirFolha<String>(context, 'Qual fruta?', (c, _) => [
        if (casa.isNotEmpty) ...[
          Text('Tem em casa', style: forte),
          Fichas(nomes(casa), marcadas: const [], onTap: (k) => Navigator.pop(c, k)),
          const SizedBox(height: 12),
          Text('Outras', style: forte),
        ],
        Fichas(nomes([for (final k in alimentos.keys) if (frutaComNome(k) && !casa.contains(k)) k]), marcadas: const [], onTap: (k) => Navigator.pop(c, k)),
        LinkCuidar('Não sei o nome dela', onTap: () => Navigator.pop(c, 'fruta')),
        BotaoLargo('Voltar', onTap: () => Navigator.pop(c)),
      ]);
}
