import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/despensa/compra.dart';
import '../../../../core/providers/casa_provider.dart';
import '../../../../core/providers/cuidar_provider.dart' show Mapa;
import '../../../../core/providers/ref_firme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/pecas.dart';
import '../navegacao.dart';

/// Guarda na despensa, conta o que fez e deixa desfazer.
Future<bool> marcarAlimentos(WidgetRef ref, Map<String, Mapa> pedido, String texto) {
  ref = ref.firme;
  final casa = ref.read(casaProvider.notifier), antes = casa.comoEstava(pedido.keys);
  ref.read(trocaIdeiaProvider.notifier).state = 0;
  final guardou = tentar(() => casa.marcar(pedido));
  avisar(texto, desfazer: () {
    ref.read(recadoDespensaProvider.notifier).state = null;
    tentar(() => casa.marcar(antes));
  });
  return guardou;
}

/// Tem ou acabou, com um toque.
Future<bool> marcarUm(WidgetRef ref, Casa casa, String k, bool tem) =>
    marcarAlimentos(ref, {k: {'tem': tem}}, tem ? '${casa.nome(k)}: tem em casa.' : '${casa.nome(k)}: na lista do mercado.');

/// Volta à Despensa contando quantos alimentos entraram.
void guardarCompra(WidgetRef ref, Map<String, Mapa> pedido) {
  ref = ref.firme;
  final n = pedido.length, texto = '$n ${n == 1 ? 'alimento guardado' : 'alimentos guardados'}.';
  marcarAlimentos(ref, pedido, texto);
  ref.irComida(TelaComida.despensa);
  ref.read(recadoDespensaProvider.notifier).state = 'Guardei $n ${n == 1 ? 'alimento' : 'alimentos'}. Quer ver o que dá para comer?';
}

/// Corrige quanto a casa usa por dia; 0 volta para a conta dos cupons.
void marcarDuracao(WidgetRef ref, Compra c, double porDia, String texto) {
  ref = ref.firme;
  final casa = ref.read(casaProvider.notifier);
  tentar(() => casa.marcar({c.chave: {'por_dia': porDia}}));
  avisar(texto, desfazer: () => tentar(() => casa.marcar({c.chave: {'por_dia': c.corrigido ?? 0}})));
}
