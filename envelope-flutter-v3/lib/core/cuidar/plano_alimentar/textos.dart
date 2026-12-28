/// O que a raposa conclui das respostas: cuidados, orientações e o primeiro
/// passo. Sem diagnóstico, sem dose e sem mandar tomar ou parar remédio.
library;

import '../alimentos.dart' show junta;
import '../exames.dart' show marcadores;
import 'montar.dart';
import 'respostas.dart';
import 'trocas.dart';

typedef Recado = (String titulo, String texto);

List<Recado> _dosRemedios(RespostasPlano p) {
  final sono = [for (final x in p.remedios) if (x.cuidado == 'sono') x.nome], outros = [for (final x in p.remedios) if (x.cuidado.isEmpty) x.nome];
  return [
    if (p.usa('sono')) ...[
      if (sono.length > 1) ('Confirmar com o médico: ${junta(sono)}', 'Leve a lista inteira e diga quando usa cada um. Não tome dois na mesma noite sem o médico ter combinado.'),
      if (p.usaNome('Zolpidem')) ...[
        ('Jantar mais cedo, longe do zolpidem', 'Tomar junto da comida, ou logo depois, atrasa o efeito. O horário certo é o médico que combina.'),
        ('Contar se comer dormindo', 'O zolpidem pode fazer a pessoa levantar, cozinhar ou comer sem lembrar. Se acontecer, ligue para o médico no mesmo dia.'),
      ],
      ('Nada de álcool com remédio para dormir ou ansiedade', 'Juntos, podem prejudicar a respiração. E não pare o remédio por conta própria.'),
      if (p.usaNome('Alprazolam') || p.usaNome('Clonazepam')) ('Perguntar sobre toranja', 'A fruta e o suco podem mexer com esse remédio. Ela fica fora do plano.'),
    ],
    if (p.usa('tire')) ('Remédio da tireoide longe da comida', 'Costuma ser em jejum, de 30 minutos a 1 hora antes do café da manhã. Siga o que o médico combinou.'),
    if (p.usa('glp')) ('Comer pouco demais com esse remédio', 'Ele tira a fome. O profissional confere se a comida está bastando.'),
    if (p.usa('estat')) ('Perguntar sobre toranja e colesterol', 'O suco pode aumentar o efeito de alguns remédios para colesterol.'),
    if (p.usa('press')) ('Não usar sal “light” sem perguntar', 'Ele tem potássio, que pode acumular com alguns remédios de pressão.'),
    if (outros.isNotEmpty) ('Mostrar ao médico: ${junta(outros)}', 'Eu não conheço. O médico ou farmacêutico confere se mexe com a comida.'),
  ];
}

/// Com freio não sai nenhuma dica de comida: feijão e fruta, por exemplo, podem
/// não servir para os rins.
List<Recado> cuidadosPlano(RespostasPlano p, {List<String> alvosExame = const []}) {
  final livre = p.freios.isEmpty, alergias = [for (final x in p.varias('alerg')) if (x != 'nada') p.opcao('alerg', x)];
  return [
    if (p.usa('litio')) ('Sal e água sem mudança brusca', 'O lítio reage a corte de sal e a pouca água. Fale com o médico antes de mudar a alimentação.'),
    if (p.usa('imao')) ('Queijo curado fica fora', 'Com esse tipo de antidepressivo ele pode ser perigoso. Peça ao médico a lista completa.'),
    if (p.usa('coag')) ('Folhas verdes sempre na mesma quantidade', 'Nem cortar, nem aumentar de repente. O médico acompanha.'),
    if (p.usa('conv')) ('Perguntar sobre folato e vitamina D', 'Alguns desses remédios podem baixar as duas. Toranja também pode atrapalhar.'),
    if (p.usa('metf') || p.usa('omep')) ('Perguntar sobre a vitamina B12', 'O uso longo pode baixar a B12. O médico decide se vale um exame.'),
    if (p.usa('diur')) ('Perguntar sobre sal e potássio', 'O cuidado depende de qual remédio é.'),
    ..._dosRemedios(p),
    if (livre && p.tem('cond', 'pressao')) ('Menos sal pronto', p.usa('litio') ? 'Só com o médico, por causa do lítio.' : 'Tempero natural no lugar de caldo em cubo e embutido.'),
    if (livre && p.tem('cond', 'colest')) ('Mais aveia, feijão e fruta', 'A fibra ajuda. A gordura da carne diminui aos poucos.'),
    if (livre && p.tem('cond', 'pre')) ('Feijão e verdura junto do arroz', 'Fibra em toda refeição e menos bebida doce.'),
    if (livre)
      for (final k in alvosExame)
        if (marcadores[k] case final m?) ('Pelo seu exame: ${m.nome}', p.usa('coag') || m.comer.isEmpty ? 'Leve o resultado à consulta para combinar a comida.' : m.comer),
    if (alergias.isNotEmpty) ('Fora do plano', '${junta(alergias)}. ${p.comeGluten ? 'O que tem glúten só aparece nas trocas, com aviso, porque você pediu.' : 'Também não aparece nas trocas.'}'),
    if (const ['perdi', 'ganhei'].contains(p.um('mudou'))) ('Contar ao médico que seu peso mudou', 'Mudança sem querer precisa ser vista antes.'),
    if (!p.usa('sono') && p.tomaRemedio && const ['semana', 'dia'].contains(p.um('alcool'))) ('Perguntar sobre álcool e seus remédios', 'Alguns não combinam.'),
  ];
}

/// Uma mudança de cada vez, na ordem do Ministério da Saúde.
Recado? primeiraMudanca(RespostasPlano p) {
  if (!p.respondeu('bom') || p.freios.isNotEmpty || p.faltaSaude.isNotEmpty) return null;
  final b = p.varias('bom'), u = p.varias('ultra'), pacote = u.where((x) => x != 'doce' && x != 'nada').firstOrNull;
  if (!b.contains('feijao') && p.podem(GrupoTroca.feijao).isNotEmpty) return ('Feijão no almoço, mais um dia na semana', 'Ontem ele não apareceu. É o primeiro passo indicado pelo Ministério da Saúde.');
  if (u.contains('doce')) return ('Trocar uma bebida adoçada por água ou fruta', 'Só uma vez por dia, para começar.');
  if (pacote != null) return ('Trocar um pacote por comida da casa', 'Só ${p.opcao('ultra', pacote).toLowerCase()}, por enquanto.');
  if (!b.contains('verdura') && p.podem(GrupoTroca.verde).isNotEmpty) return ('Uma verdura ou legume que você goste', 'No almoço, do jeito que não incomoda.');
  if (!b.contains('fruta') && p.podem(GrupoTroca.fruta).isNotEmpty) return ('Uma fruta por dia', 'Na hora em que for mais fácil.');
  return ('Manter o que já está bom', 'O plano segue daí.');
}

List<Recado> orientacoesPlano(RespostasPlano p, PlanoDoDia dia) {
  final medico = p.usa('litio') || p.usa('diur') || p.freios.isNotEmpty, sono = p.um('sono');
  return [
    ('Água', medico ? 'A quantidade quem define é o médico, por causa da sua saúde ou do seu remédio.' : 'Uns ${(p.peso * 30 / 250).round().clamp(6, 12)} copos por dia, aos poucos. Mais nos dias quentes ou de exercício.'),
    ('Temperos', 'Alho, cebola, limão e ervas à vontade${p.tem('sente', 'pedaco') ? ', batidos para não ficar pedaço' : ''}. ${p.usa('litio') ? 'O sal continua como está: por causa do lítio, só o médico muda.' : 'Deixe de lado o caldo em cubo e o tempero pronto.'}'),
    if (p.um('cafe') != '0') ('Café', 'Longe do almoço e do jantar, uma hora de distância.${(sono != null && sono != 'bem') || p.usa('sono') ? ' O último, no começo da tarde, para ajudar o sono.' : ''}'),
    if (p.usaNome('Zolpidem')) ('Jantar', 'Mais cedo, longe do remédio de dormir. O médico combina o horário.'),
    if (p.usa('coag')) ('Folhas verdes', 'A mesma quantidade todos os dias. Não aumente nem corte sem o médico.'),
    if (p.tem('sente', 'mist')) ('No prato', 'Cada comida separada, sem misturar. Pode usar prato com divisória.'),
    if (p.um('onde') == 'marmita') ('Marmita', 'Leve gelada, em bolsa térmica, e esquente bem na hora. Salada e azeite vão separados.'),
    if (p.um('intest') == 'preso' && !medico) ('Intestino', 'Feijão, fruta com casca e água todos os dias. Aumente devagar.'),
    if (const ['as', 'muito'].contains(p.um('esquece'))) ('Para não esquecer', 'Ligue o aviso calmo na hora de comer: fica na Despensa, em “Como eu te ajudo”.'),
    if (p.um('tempo') == '5' || (p.um('cansaco') ?? 'outro') != 'outro')
      ('Dia sem força', 'Vale a opção “ou” de cada refeição. Arroz e feijão congelados${p.pode('ovo') ? ' com ovo' : ''} já resolvem.'),
    if (dia.semCarne) ('Sem carne', 'Pergunte ao profissional sobre vitamina B12 e ferro.'),
    if (p.podem(GrupoTroca.leite).isEmpty) ('Sem leite', 'Pergunte ao profissional de onde vem o seu cálcio.'),
  ];
}

/// O que mudou em relação ao que a pessoa contou, dito antes do plano.
List<String> avisosPlano(RespostasPlano p, PlanoDoDia dia, {required bool diminuiu}) {
  final arroz = dia.linha('almoco-arroz'), dele = p.numero('marroz'), refs = p.varias('refs');
  return [
    if (p.um('obj') == 'peso') diminuiu ? 'Você pediu para emagrecer com calma. Diminuí só um pouco.' : 'Você pediu para emagrecer. Não diminuí a comida: no seu caso, isso se decide com o profissional.',
    if (dele != null && arroz != null && arroz.comida == 'arroz' && (arroz.porcoes * 2 - dele).abs() >= 1)
      'Hoje você põe ${'${dele == dele.round() ? dele.round() : dele}'.replaceAll('.', ',')} ${dele > 1 ? 'colheres' : 'colher'} de arroz no almoço${p.semNumeros ? '' : ', perto de ${(dele * 25).round()} g'}. O plano propõe ${medidaTroca('arroz', arroz.porcoes, semGramas: p.semNumeros)}, para somar a energia do dia.',
    if (dia.faltaProteina || dia.faltaEnergia) '${dia.faltaProteina ? 'A proteína' : 'A energia'} ficou abaixo da conta com o que você come. Mostre isso ao profissional: ele completa.',
    if (refs.isNotEmpty && !refs.contains('cafe') && dia.refeicoes.containsKey('cafe')) 'Ontem você não tomou café da manhã. Se for sempre assim, conte ao profissional: ele divide nas outras refeições.',
  ];
}

String diaDoPrazer(RespostasPlano p) => switch (p.um('prazer')) { 'sex' => 'Sexta à noite', 'sab' => 'Sábado', 'dom' => 'Almoço de domingo', _ => 'No dia que você escolher' };

/// O jeito de comer da pessoa, para ela conferir.
List<String> jeitoDela(RespostasPlano p) {
  String lista(String k) => junta([for (final x in p.varias(k)) if (x != 'nada') p.opcao(k, x).toLowerCase()]);
  final dificil = const {'cafe': 'pelo café da manhã', 'almoco': 'pelo almoço', 'lanche': 'pelo lanche da tarde', 'jantar': 'pelo jantar'}[p.um('dificil')], tempo = p.um('tempo');
  return [
    if (dificil != null) 'Começo $dificil, que é a parte mais difícil.',
    if (tempo != null) tempo == '30' ? 'Comidas de até meia hora em dia de trabalho.' : 'Comidas de até $tempo minutos em dia de trabalho.',
    if (p.um('onde') == 'marmita') 'Almoço que aguenta a viagem na marmita.',
    if (p.um('repete') == 'repete') 'Pode repetir comida. Não vou insistir em variar.',
    if (p.um('cansaco') != null) 'Uma opção sem cozinhar para os dias sem força.',
    if (lista('sente').isNotEmpty) 'Longe do seu prato: ${lista('sente')}.',
    if (lista('evita').isNotEmpty) 'Não entra: ${lista('evita')}.',
    if (lista('ama').isNotEmpty) 'Você gosta de: ${lista('ama')}.',
  ];
}
