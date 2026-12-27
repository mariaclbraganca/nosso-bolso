/// O que deu certo e as ideias de combinado, tiradas do próprio relatório.
/// Nenhuma frase aponta uma pessoa.
library;

import '../cuidar/horarios.dart';
import '../plano/relatorio_semana.dart';
import 'reuniao.dart';

typedef IdeiaCombinado = ({String texto, DateTime dia});
typedef Coisa = ({String icone, String texto});

/// O próximo [diaDaSemana], sempre depois de hoje.
DateTime proximo(int diaDaSemana, DateTime hoje) => somaDias(soDia(hoje), (diaDaSemana - hoje.weekday - 1) % 7 + 1);

/// Só entra o que aconteceu de verdade.
List<Coisa> oQueDeuCerto(RelatorioSemana? d, Reuniao r) => [
      if (r.movimento.total > 0) (icone: 'passo', texto: 'A casa se mexeu ${r.movimento.total} ${r.movimento.total == 1 ? 'vez' : 'vezes'} nesta semana'),
      if (d != null && d.gastoDaSemana > 0 && d.gastoDaSemana < d.gastoDaSemanaAnterior) (icone: 'ok', texto: 'Vocês gastaram menos que na semana anterior'),
      if (d != null && !d.cedoParaPrever && d.combinado > 0 && d.passa <= 0) (icone: 'ok', texto: 'Os gastos que variam cabem no combinado')
      else if (d?.categorias.where((c) => c.passo == PassoDaCategoria.noRitmo && c.categoria.gasto > 0).firstOrNull case final c?)
        (icone: 'ok', texto: '${c.categoria.nome} está dentro do combinado'),
      if (r.comida[0] > 0) (icone: 'folha', texto: 'De ${r.comida.fold(0, (a, b) => a + b)} comidas compradas, ${r.comida[0]} são naturais'),
      if (r.combinados.where((c) => c.como == 'fez').length case final n when n > 0) (icone: 'coracao', texto: '$n ${n == 1 ? 'combinado cumprido' : 'combinados cumpridos'}'),
    ];

/// [evitar]: gastos que a família marcou como "dava para evitar".
List<IdeiaCombinado> ideiasDeCombinado(RelatorioSemana? d, Reuniao r, DateTime hoje, {Iterable<String> evitar = const [], ({String texto, int dia})? lazer, required String Function(double) reais}) {
  final passa = d != null && !d.cedoParaPrever && d.combinado > 0 && d.passa > 0;
  final l = <IdeiaCombinado>[
    if (passa && d.podePorDia >= 1) (texto: 'Gastar até ${reais(d.podePorDia.floorToDouble())} por dia', dia: proximo(DateTime.saturday, hoje)),
    if (d != null && d.faltaDeFreela >= 1) (texto: 'Buscar ${reais((d.faltaDeFreela / d.semanasQueFaltam).ceilToDouble())} de freela', dia: proximo(DateTime.saturday, hoje)),
    for (final n in evitar) (texto: 'Procurar uma opção mais barata para $n', dia: proximo(DateTime.friday, hoje)),
    if (lazer != null) (texto: lazer.texto, dia: proximo(lazer.dia, hoje)),
    for (final c in r.anteriores(hoje)) if (c.como == 'nao') (texto: c.texto, dia: proximo(DateTime.wednesday, hoje)),
    (texto: 'Separar o lanche da reunião de segunda', dia: soDia(hoje)),
    if (r.lida && !r.temFolha) (texto: 'Comprar folha verde', dia: proximo(DateTime.wednesday, hoje)),
    (texto: 'Caminhar juntos uma vez', dia: proximo(DateTime.saturday, hoje)),
    (texto: 'Jantar juntos, sem celular', dia: proximo(DateTime.wednesday, hoje)),
  ];
  final ja = {for (final c in r.novos(hoje)) c.texto}, vistos = <String>{};
  return [for (final i in l) if (!ja.contains(i.texto) && vistos.add(i.texto)) i];
}
