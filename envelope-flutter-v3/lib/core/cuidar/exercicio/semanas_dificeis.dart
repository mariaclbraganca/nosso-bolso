/// Quando a Sweet puxa uma conversa em particular: duas semanas em que quase
/// todo dia a pessoa chegou sem ânimo. Não é diagnóstico.
library;

import '../horarios.dart';

const diasOlhados = 14, minimoDeRespostas = 6, descansoDaConversa = 30;

/// [chegadas]: chave do dia → como chegou. [ultima]: última vez que conversamos.
bool semanasDificeis(Map<String, String> chegadas, DateTime agora, {DateTime? ultima}) {
  final hoje = soDia(agora);
  if (ultima != null && hoje.difference(soDia(ultima)).inDays < descansoDaConversa) return false;
  final l = [for (var i = 0; i < diasOlhados; i++) if (chegadas[chaveDia(somaDias(hoje, -i))] case final String c) c];
  return l.length >= minimoDeRespostas && l.where((c) => c == 'animo').length >= l.length * .7;
}
