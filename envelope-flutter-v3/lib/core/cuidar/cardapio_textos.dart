/// O motivo da sugestão, quando fazer cada receita e o prato da pessoa.
library;

import 'alimentos.dart';
import 'cardapio.dart';

String _min(Iterable<Grupo> g) => junta([for (final x in g) x.nome.toLowerCase()]);

/// "Pelo seu exame de junho de 2026: tem ferro..."; vazio se não se aplica.
String porqueExame(Momento m, Receita r) {
  const traz = {'ferr': 'ferro', 'vitd': 'um pouco de vitamina D', 'b12': 'vitamina B12', 'fola': 'ácido fólico'};
  final k = m.alvosDe(r), n = [for (final x in k) if (traz[x] != null) traz[x]!];
  if (k.isEmpty) return '';
  return 'Pelo seu exame de ${m.mesExame}: ${[
    if (n.isNotEmpty) 'tem ${junta(n)}',
    if (k.contains('glic') || k.contains('ldl')) 'a fibra ajuda no açúcar e no colesterol',
  ].join(', e ')}.';
}

String temEmCasa(Receita r) {
  final l = conferirEmCasa(r);
  return l.isEmpty ? 'Tudo isso tem na sua despensa.' : 'Confira se tem em casa: ${junta(l)}.';
}

/// Por que esta ideia, em frases curtas.
List<String> porque(Momento m, Receita r) {
  final novos = m.novos(r), exame = porqueExame(m, r);
  return [
    if (r.casa != null) 'É receita de vocês.',
    temEmCasa(r),
    if (m.emJejum) 'O Jejum avisou: para voltar a comer, começar leve cai melhor.',
    if (m.fezForca) r.proteina ? 'Exercícios avisou: hoje teve força. Por isso tem proteína.' : 'Hoje teve força, mas falta proteína na despensa.',
    if (novos.isNotEmpty && m.feitas.isNotEmpty) 'Ainda não apareceu hoje: ${_min(novos)}.',
    if (exame.isNotEmpty) exame,
    if (m.semanaCheia) 'Semana cheia: melhor usar o que já está em casa.',
    if (m.evita.isNotEmpty) 'Sem ${junta([for (final e in m.evita) restricoes[e]!.toLowerCase()])}, como você pediu.',
  ];
}

enum Quando { hoje, depois, mercado, atencao }

/// Selo de cada receita, para esta pessoa e este dia.
({Quando quando, String selo, String texto}) quandoFazer(Momento m, Receita r) {
  final c = contem(r.itens, m.evita), falta = m.falta(r), d = m.desgosta(r);
  String nome(List<String> l) => junta([for (final x in l) itensDespensa[x] ?? x]).toLowerCase();
  if (c.isNotEmpty) {
    return (quando: Quando.atencao, selo: 'Não para você', texto: 'Tem ${junta([for (final e in c) restricoes[e]!.toLowerCase()])}, que você evita. Para os outros da casa, pode.');
  }
  if (falta.isNotEmpty) return (quando: Quando.mercado, selo: 'Depois do mercado', texto: 'Falta ${nome(falta)}.');
  if (d.isNotEmpty) return (quando: Quando.atencao, selo: 'Você não gosta', texto: 'Leva ${nome(d)}.');
  final q = m.proxima, casa = r.casa, novos = m.novos(r), exame = porqueExame(m, r);
  final serveJa = casa == null || q == null || casa.momentos.any((x) => momentos[x] == q);
  final texto = [
    if (m.fezForca && r.proteina) 'Hoje teve força, e ela tem proteína.' else if (r.proteina && m.diaDeForca) 'Hoje é dia de força. Boa para depois do treino.',
    if (exame.isNotEmpty) exame,
    if (novos.isNotEmpty) 'Traz ${_min(novos)}, que ainda não apareceu hoje.',
    if (m.emJejum) r.leve ? 'Leve, boa para sair do jejum.' : 'Melhor na segunda refeição depois do jejum.',
    temEmCasa(r),
  ].join(' ');
  if (serveJa && (!m.emJejum || r.leve)) return (quando: Quando.hoje, selo: 'Dá para fazer hoje', texto: texto);
  return (
    quando: Quando.depois,
    selo: serveJa ? 'Mais tarde' : 'Boa para ${junta([for (final x in casa.momentos) momentos[x]!.toLowerCase()])}',
    texto: texto,
  );
}

/// A mesma panela, o prato desta pessoa.
List<String> meuPrato(Momento m, Receita r) {
  final i = r.itens, e = m.evita;
  bool usa(String k) => !m.naoGosta.contains(k) && contem({k: 1}, e).isEmpty;
  final l = <String>[
    if (e.contains('carne') && (i.containsKey('frango') || i.containsKey('carne'))) 'No lugar da carne: ${usa('ovos') ? 'dois ovos ou ' : ''}uma concha de feijão.',
    if (e.contains('ovo') && i.containsKey('ovos')) 'No lugar do ovo: uma concha de feijão.',
    if (e.contains('leite') && i.containsKey('iogurte')) 'No lugar do iogurte: fruta${usa('aveia') ? ' com aveia' : ''}.',
    if (e.contains('gluten') && i.containsKey('aveia')) 'Sem a aveia.',
  ];
  if (m.freio.isNotEmpty) return [...l, 'Siga a orientação do seu médico para as porções.'];
  final a = m.alvos;
  if (a.contains('ferr')) {
    if (usa('feijao')) l.add(i.containsKey('feijao') ? 'Meia concha a mais de feijão.' : 'Junte uma concha de feijão.');
    l.add('Uma fruta cítrica na mesma refeição. Café, só uma hora depois.');
  }
  if ((a.contains('glic') || a.contains('ldl')) && i.containsKey('arroz')) {
    l.add(i.containsKey('legumes') ? 'Comece pelos legumes e sirva uma colher a menos de arroz.' : 'Sirva uma colher a menos de arroz.');
  }
  if (a.contains('b12') && !['frango', 'carne', 'ovos', 'iogurte', 'peixe'].any(i.containsKey) && usa('iogurte')) l.add('Um iogurte de sobremesa ajuda na B12.');
  if (m.fezForca) {
    if (i.containsKey('frango') && usa('frango')) {
      l.add('Uma porção maior de frango, pelo treino.');
    } else if (usa('ovos')) {
      l.add(i.containsKey('ovos') ? 'Um ovo a mais, pelo treino.' : 'Junte um ovo, pelo treino.');
    }
  }
  if (m.anticoagulante && r.grupos.contains(Grupo.verde)) l.add('Verdura na quantidade de sempre, por causa do anticoagulante.');
  return l.isEmpty ? const ['A porção que deixar você bem.'] : l;
}
