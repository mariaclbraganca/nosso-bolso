/// Exames de sangue: comparação com a referência do próprio laudo e o que a
/// comida pode ajudar. Regras fixas, sem IA. Não é diagnóstico.
library;

import 'alimentos.dart' show junta;

enum Estado {
  baixo('Abaixo da referência', 'desce'),
  alto('Acima da referência', 'sobe'),
  ok('Dentro da referência', 'ok');

  const Estado(this.texto, this.icone);
  final String texto, icone;
}

class Marcador {
  const Marcador(this.nome, this.unidade, this.de, this.ate, this.oQueE, {this.comer = '', this.alimentos = const [], this.nota = '', this.variacao = 0, this.lado});
  final String nome, unidade, oQueE, comer, nota;

  /// Referência usual, só para quando o laudo não traz a dele.
  final double? de, ate;
  final List<String> alimentos;

  /// Diferença entre dois exames que pode ser só do corpo, em %.
  final int variacao;

  /// O lado em que a comida ajuda; do outro lado, só o médico.
  final Estado? lado;
}

const marcadores = <String, Marcador>{
  'ferr': Marcador('Ferritina', 'ng/mL', 30, 300, 'Mostra a reserva de ferro do corpo.',
      comer: 'Feijão, carne e folhas escuras. Uma fruta cítrica na mesma refeição ajuda a aproveitar; café fica melhor longe dela.',
      alimentos: ['feijao', 'carne', 'frango'], nota: 'Gripe ou inflamação pode subir a ferritina e esconder falta de ferro.', variacao: 48, lado: Estado.baixo),
  'hemo': Marcador('Hemoglobina', 'g/dL', 12, 16, 'Leva o oxigênio pelo corpo.', nota: 'Abaixo da referência pode ser anemia, e o médico precisa achar a causa.'),
  'vitd': Marcador('Vitamina D', 'ng/mL', 20, 60, 'Cuida de ossos e músculos.',
      comer: 'Peixe e ovo têm um pouco.', alimentos: ['ovos', 'peixe'], nota: 'Comida sozinha costuma mudar pouco este número. Sol e suplemento, só com orientação.', variacao: 10, lado: Estado.baixo),
  'b12': Marcador('Vitamina B12', 'pg/mL', 200, 900, 'Cuida dos nervos e do sangue.',
      comer: 'Carne, peixe, ovo, leite e iogurte.', alimentos: ['carne', 'frango', 'ovos', 'iogurte', 'peixe'], nota: 'Quem não come nada de origem animal precisa conversar sobre suplemento.', variacao: 32, lado: Estado.baixo),
  'fola': Marcador('Ácido fólico', 'ng/mL', 4, 20, 'Ajuda a formar células novas.',
      comer: 'Feijão, folhas verdes e frutas.', alimentos: ['feijao', 'salada', 'fruta'], variacao: 32, lado: Estado.baixo),
  'glic': Marcador('Hemoglobina glicada', '%', null, 5.6, 'Média do açúcar no sangue nos últimos meses.',
      comer: 'Feijão, legumes e aveia deixam a subida do açúcar mais suave.', alimentos: ['feijao', 'legumes', 'aveia'], nota: 'Não é a mesma coisa que a hemoglobina.', lado: Estado.alto),
  'ldl': Marcador('Colesterol LDL', 'mg/dL', null, 129, 'O colesterol que pode se acumular nas artérias.',
      comer: 'Aveia, feijão, frutas e legumes ajudam pela fibra.', alimentos: ['aveia', 'feijao', 'fruta', 'legumes'], nota: 'A meta muda de pessoa para pessoa. Quem define é o médico.', lado: Estado.alto),
  'magn': Marcador('Magnésio', 'mg/dL', 1.6, 2.6, 'Trabalha em músculos e nervos.', nota: 'Só uma parte mínima do magnésio do corpo fica no sangue. Normal aqui não garante reserva cheia.'),
  'pota': Marcador('Potássio', 'mEq/L', 3.5, 5.1, 'Importante para o coração.', nota: 'O corpo controla este número de perto. Fora da faixa é assunto para o médico, não para a comida.'),
  'calc': Marcador('Cálcio', 'mg/dL', 8.6, 10.2, 'Mostra o cálcio que circula, não o dos ossos.', nota: 'Este número não diz se você come cálcio suficiente.'),
  'crea': Marcador('Creatinina', 'mg/dL', .6, 1.1, 'Mostra como os rins estão filtrando.', nota: 'Se estiver fora da faixa, eu paro de sugerir pelos exames até você falar com o médico.'),
};

class Resultado {
  const Resultado(this.valor, {this.de, this.ate, this.unidade = ''});
  final double valor;
  final double? de, ate;
  final String unidade;

  Estado get estado => de != null && valor < de! ? Estado.baixo : ate != null && valor > ate! ? Estado.alto : Estado.ok;
  String get referencia => de == null && ate == null ? 'não informada' : de == null ? 'até ${numero(ate!)}' : ate == null ? 'a partir de ${numero(de!)}' : '${numero(de!)} a ${numero(ate!)}';
  Map<String, dynamic> get json => {'valor': valor, if (de != null) 'de': de, if (ate != null) 'ate': ate, 'unidade': unidade};
}

class Exame {
  const Exame(this.data, this.itens);
  final DateTime data;
  final Map<String, Resultado> itens;

  static Exame? deJson(Map m) {
    final d = DateTime.tryParse('${m['data']}');
    double? n(Object? v) => (v as num?)?.toDouble();
    final itens = {
      for (final e in ((m['itens'] as Map?) ?? const {}).entries)
        if (marcadores.containsKey(e.key) && (e.value as Map)['valor'] is num)
          '${e.key}': Resultado(n(e.value['valor'])!, de: n(e.value['de']), ate: n(e.value['ate']), unidade: '${e.value['unidade'] ?? ''}'),
    };
    return d == null || itens.isEmpty ? null : Exame(d, itens);
  }

  Iterable<String> fora() => itens.keys.where((k) => itens[k]!.estado != Estado.ok);
}

/// "18", "5,8"
String numero(num v) => (v == v.roundToDouble() ? '${v.round()}' : '$v').replaceAll('.', ',');

const _meses = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];
String mesLongo(DateTime d) => '${_meses[d.month - 1]} de ${d.year}';
/// "03/01/2026"
String diaCompleto(DateTime d) => '${'${d.day}'.padLeft(2, '0')}/${'${d.month}'.padLeft(2, '0')}/${d.year}';
String mesCurto(DateTime d) => '${_meses[d.month - 1].substring(0, 3)} ${d.year % 100}';

/// A mudança de um resultado para outro do mesmo exame.
String fraseDaMudanca(String k, Resultado a, Resultado b) {
  if (a.unidade != b.unidade && a.unidade.isNotEmpty && b.unidade.isNotEmpty) return 'As unidades dos dois exames são diferentes. Não dá para comparar direto.';
  if (a.valor == b.valor) return 'Ficou igual.';
  final v = marcadores[k]!.variacao;
  if (v > 0 && a.valor > 0 && (b.valor - a.valor).abs() / a.valor * 100 < v) return 'Mudou pouco. Essa diferença pode ser só variação normal do corpo.';
  final fim = a.estado != Estado.ok && b.estado == Estado.ok ? ' e entrou na referência' : a.estado == Estado.ok && b.estado != Estado.ok ? ' e saiu da referência' : '';
  return '${b.valor > a.valor ? 'Subiu' : 'Desceu'} de ${numero(a.valor)} para ${numero(b.valor)}$fim.';
}

/// O histórico, do mais antigo ao mais novo, com o freio da anamnese.
class MeusExames {
  MeusExames(List<Exame> l, {this.freio = ''}) : lista = [...l]..sort((a, b) => a.data.compareTo(b.data));
  final List<Exame> lista;
  final String freio;

  /// O resultado mais novo de cada exame. Uma coleta só de hemoglobina não
  /// esconde as vitaminas medidas antes. A data é a da última coleta.
  late final Exame? ultimo = lista.isEmpty ? null : Exame(lista.last.data, {for (final e in lista) ...e.itens});

  /// De quando é o resultado mostrado.
  DateTime? quando(String k) => historia(k).lastOrNull?.$1;

  /// "dezembro de 2025 e janeiro de 2026": de onde vêm os alvos da comida.
  String get mesesDosAlvos => junta({for (final d in [for (final k in alvos) quando(k)!]..sort()) mesLongo(d)}.toList());

  /// Por que as sugestões pelos exames estão paradas; vazio = não estão.
  String get pausa {
    final e = ultimo;
    if (e == null) return '';
    if (freio.isNotEmpty) return freio;
    final c = e.itens['crea'];
    return c != null && c.estado != Estado.ok ? 'A creatinina veio fora da faixa. Fale com o médico antes de mudar a alimentação.' : '';
  }

  /// Marcadores em que a comida pode ajudar.
  List<String> get alvos {
    final e = ultimo;
    if (e == null || pausa.isNotEmpty) return const [];
    return [for (final k in marcadores.keys) if (marcadores[k]!.lado != null && e.itens[k]?.estado == marcadores[k]!.lado) k];
  }

  List<String> get paraMedico {
    final e = ultimo;
    return e == null ? const [] : [for (final k in e.fora()) if (pausa.isNotEmpty || e.itens[k]!.estado != marcadores[k]!.lado) k];
  }

  List<String> get emOrdem => [for (final k in ultimo?.itens.keys ?? const <String>[]) if (ultimo!.itens[k]!.estado == Estado.ok) k];

  List<(DateTime, Resultado)> historia(String k) => [for (final e in lista) if (e.itens[k] != null) (e.data, e.itens[k]!)];

  /// A frase da mudança entre os dois últimos exames; null com um só.
  String? comparar(String k) {
    final h = historia(k);
    if (h.length < 2) return null;
    return fraseDaMudanca(k, h[h.length - 2].$2, h.last.$2);
  }

  /// O que entrou e o que saiu da referência, cada exame contra o anterior dele.
  String get resumo {
    List<String> mudou(bool entrou) => [
          for (final k in ultimo?.itens.keys ?? const <String>[])
            if (historia(k) case final h when h.length > 1)
              if ((h[h.length - 2].$2.estado == Estado.ok) != entrou && (h.last.$2.estado == Estado.ok) == entrou) marcadores[k]!.nome,
        ];
    final entrou = mudou(true), saiu = mudou(false);
    return [
      if (entrou.isEmpty && saiu.isEmpty) 'Juntei seus exames. Cada linha mostra o resultado mais novo. Toque nela para ver a história.',
      if (entrou.isNotEmpty) '${entrou.length == 1 ? 'Entrou' : 'Entraram'} na referência: ${junta(entrou)}.',
      if (saiu.isNotEmpty) '${saiu.length == 1 ? 'Saiu' : 'Saíram'} da referência: ${junta(saiu)}. Vale contar ao médico.',
    ].join(' ');
  }
}
