/// Por que um movimento pede atenção, e o que a pessoa pode decidir sobre isso.
library;

import '../alimentos.dart' show junta;
import 'movimentos.dart';
import 'perfil_treino.dart';

/// livre: pode ir. dor: usa uma parte que dói, a pessoa decide. cadeira: falta
/// o apoio. fechado: não é escolha para agora.
enum Cuidado { livre, dor, cadeira, fechado }

class Protecao {
  const Protecao(this.cuidado, {this.partes = const [], this.motivo = ''});
  final Cuidado cuidado;

  /// As partes marcadas com dor que este movimento usa.
  final List<String> partes;
  final String motivo;

  bool get livre => cuidado == Cuidado.livre;
}

String nomesDasPartes(List<String> l) => junta([for (final k in l) regiao(k)]);

/// O treino montado pelo app continua só com o que é livre ([serve]).
Protecao protecaoDe(String mov, PerfilTreino p, DiaTreino d) {
  final m = movimentos[mov];
  if (m == null || p.alerta) return const Protecao(Cuidado.fechado, motivo: 'Depois de falar com um médico');
  if (m.cabecaBaixa && d.jejumLongo) return const Protecao(Cuidado.fechado, motivo: 'Fica para depois da sua refeição');
  if (m.cabecaBaixa && d.comeuHaPouco) return const Protecao(Cuidado.fechado, motivo: 'É de cabeça para baixo. Espere uma hora depois de comer');
  if (m.cabecaBaixa && p.leve) return const Protecao(Cuidado.fechado, motivo: 'É de cabeça para baixo. Por enquanto, melhor não');
  final partes = partesComDor(m.forca, p, d);
  if (partes.isNotEmpty) return Protecao(Cuidado.dor, partes: partes, motivo: 'Usa: ${nomesDasPartes(partes)}');
  if (m.cadeira && !p.temCadeira) return const Protecao(Cuidado.cadeira, motivo: 'Precisa de uma cadeira firme');
  return const Protecao(Cuidado.livre);
}

List<String> partesComDor(List<String> usa, PerfilTreino p, DiaTreino d) => [for (final x in usa) if (p.dores.contains(x) || d.dorHoje.contains(x)) x];

/// Comer há pouco não fecha mais nada: só avisa.
const avisoComeu = 'Você comeu há pouco. Se foi uma refeição grande, espere uma hora. Se foi um lanche, pode ir com calma.';
