/// O motivo da sugestão, quando fazer cada receita e o prato da pessoa.
library;

import 'alimentos.dart';
import 'cardapio.dart';
import 'despensa/comidas.dart';
import 'despensa/preparo.dart';
import 'nutrientes_prato.dart';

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

String nomeComida(String k) => (comidas[k]?.nome ?? itensDespensa[k] ?? k.replaceAll('-', ' ')).toLowerCase();

String temEmCasa(Receita r, [Momento? m]) {
  final l = r.guia != null && m != null ? [for (final k in m.conferir(r)) nomeComida(k)] : conferirEmCasa(r);
  return l.isEmpty ? 'Tudo isso tem na sua despensa.' : 'Confira se tem em casa: ${junta(l)}.';
}

/// Por que esta ideia, em frases curtas.
List<String> porque(Momento m, Receita r) {
  final novos = m.novos(r), exame = porqueExame(m, r);
  return [
    if (r.casa != null) 'É receita de vocês.',
    temEmCasa(r, m),
    if (m.emJejum) 'O Jejum avisou: para voltar a comer, começar leve cai melhor.',
    if (m.fezForca) r.proteina ? 'Exercícios avisou: hoje teve força. Por isso tem proteína.' : 'Hoje teve força, mas falta proteína na despensa.',
    if (novos.isNotEmpty && m.feitas.isNotEmpty) 'Ainda não apareceu hoje: ${_min(novos)}.',
    if (exame.isNotEmpty) exame,
    if (fraseNutrientes(m.pouco, r) case final f when f.isNotEmpty) f,
    if (m.semanaCheia) 'Semana cheia: melhor usar o que já está em casa.',
    if (m.evita.isNotEmpty) 'Sem ${junta([for (final e in m.evita) restricoes[e]!.toLowerCase()])}, como você pediu.',
  ];
}

/// Por que esta comida, na Despensa: frases inteiras e simples.
List<String> motivos(Momento m, Receita r) {
  final falta = m.falta(r), duvida = m.conferir(r), sem = m.daSem(r), p = proteinaDe(r), exame = porqueExame(m, r);
  final perto = [for (final k in r.guia?.ing.keys ?? const <String>[]) if (m.perto.contains(k)) nomeComida(k)];
  return [
    if (falta.isNotEmpty) 'Só falta comprar ${nomeComida(falta.first)}.' else if (duvida.isNotEmpty) 'Confira se ainda tem ${junta([for (final k in duvida) nomeComida(k)])}.' else if (sem.isEmpty) 'Tem tudo na sua casa.',
    if (sem.isNotEmpty) 'Se não tiver ${junta([for (final k in sem) nomeComida(k)])}, dá para fazer sem.',
    if (perto.isNotEmpty) 'Usa ${junta(perto)}, que ${perto.length == 1 ? 'estraga' : 'estragam'} primeiro.',
    if (m.fezForca && p != null) 'Você treinou força hoje. Esta comida tem ${nomeComida(p)}, que ajuda os músculos.',
    if (m.emJejum) r.leve ? 'Você está em jejum. Comida leve é melhor para voltar a comer.' : 'Você está em jejum. Deixe esta para a segunda refeição.',
    if (exame.isNotEmpty) exame,
    if (fraseNutrientes(m.pouco, r) case final f when f.isNotEmpty) f,
    if (m.evita.isNotEmpty) 'Não leva ${junta([for (final e in m.evita) restricoes[e]!.toLowerCase()])}, como você pediu.',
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
    temEmCasa(r, m),
  ].join(' ');
  if (serveJa && (!m.emJejum || r.leve)) return (quando: Quando.hoje, selo: 'Dá para fazer hoje', texto: texto);
  return (
    quando: Quando.depois,
    selo: serveJa ? 'Mais tarde' : 'Boa para ${junta([for (final x in casa.momentos) momentos[x]!.toLowerCase()])}',
    texto: texto,
  );
}

/// A mesma panela, o prato desta pessoa.
List<String> meuPrato(Momento m, Receita r, {bool semGramas = false}) {
  String q(String g, String casa) => semGramas ? casa : '$g ($casa)';
  final i = r.itens, e = m.evita;
  bool usa(String k) => !m.naoGosta.contains(k) && contem({k: 1}, e).isEmpty;
  final l = <String>[
    if (e.contains('carne') && (i.containsKey('frango') || i.containsKey('carne'))) 'No lugar da carne: ${usa('ovos') ? 'dois ovos ou ' : ''}${q('100 g', 'uma concha')} de feijão.',
    if (e.contains('ovo') && i.containsKey('ovos')) 'No lugar do ovo: ${q('100 g', 'uma concha')} de feijão.',
    if (e.contains('leite') && i.containsKey('iogurte')) 'No lugar do iogurte: fruta${usa('aveia') ? ' com aveia' : ''}.',
    if (e.contains('gluten') && i.containsKey('aveia')) 'Sem a aveia.',
  ];
  if (m.freio.isNotEmpty) return [...l, 'Siga a orientação do seu médico para as porções.'];
  final a = m.alvos;
  if (a.contains('ferr')) {
    if (usa('feijao')) l.add(i.containsKey('feijao') ? '${q('50 g', semGramas ? 'Meia concha' : 'meia concha')} a mais de feijão.' : 'Junte ${q('100 g', 'uma concha')} de feijão.');
    l.add('Uma fruta cítrica na mesma refeição. Café, só uma hora depois.');
  }
  if ((a.contains('glic') || a.contains('ldl')) && i.containsKey('arroz')) {
    final menos = q('25 g', 'uma colher');
    l.add(i.containsKey('legumes') ? 'Comece pelos legumes e sirva $menos a menos de arroz.' : 'Sirva $menos a menos de arroz.');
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
