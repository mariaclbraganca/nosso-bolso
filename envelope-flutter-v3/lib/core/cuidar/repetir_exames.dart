/// Quando repetir cada exame. Regras fixas, sem IA, e quem decide é o médico.
/// Prazos: Sociedade Brasileira de Diabetes (glicada) e Royal College of
/// Pathologists, documento G147 (os demais). Vitamina dentro da referência, em
/// quem está bem, não tem prazo de rotina: o app diz isso em vez de inventar.
library;

import 'anamnese.dart';
import 'exames.dart';

enum Repete { data, medico, semData }

class Repetir {
  const Repetir(this.chave, this.tipo, this.porque, [this.quando]);
  final String chave, porque;
  final Repete tipo;
  final DateTime? quando;
  String get nome => marcadores[chave]!.nome;
}

/// Um mês antes já dá tempo de marcar a consulta e a coleta.
const _antecedencia = 30;

/// Soma meses sem pular: 31 de agosto + 6 meses é 28 de fevereiro.
DateTime somaMeses(DateTime d, int n) {
  final fim = DateTime(d.year, d.month + n + 1, 0).day;
  return DateTime(d.year, d.month + n, d.day > fim ? fim : d.day);
}

class PlanoDeExames {
  PlanoDeExames(this.exames, this.eu, this.agora);
  final MeusExames exames;
  final Anamnese eu;
  final DateTime agora;

  late final List<Repetir> todos = [
    for (final k in marcadores.keys)
      if (exames.ultimo?.itens[k] != null) _de(k, exames.ultimo!.itens[k]!, exames.quando(k)!),
  ];

  /// Doença em acompanhamento, rim alterado ou menor de idade: o prazo é do médico.
  bool get soMedico => exames.pausa.isNotEmpty || (eu.idade != null && eu.idade! < 18);

  Repetir _de(String k, Resultado r, DateTime d) {
    if (soMedico) return Repetir(k, Repete.medico, 'No seu caso, o prazo é o que o médico combinar com você.');
    Repetir em(int meses, String porque) => Repetir(k, Repete.data, porque, somaMeses(d, meses));
    switch (k) {
      case 'glic':
        if (r.valor >= 6.5 || eu.remedio.contains('metf')) return Repetir(k, Repete.medico, 'Mostre este resultado ao médico. É ele quem diz quando repetir.');
        if (r.valor >= 5.7) return em(12, 'De 5,7 a 6,4, a orientação é repetir em 1 ano.');
        return em(36, 'Abaixo de 5,7, em 3 anos. Com três ou mais riscos, como diabetes na família e pressão alta, é todo ano.');
      case 'ldl':
        final risco = r.estado == Estado.alto || eu.condicao.contains('colest') || eu.condicao.contains('pressao');
        return risco ? em(12, 'Acima da referência, ou com pressão ou colesterol altos, costuma ser em 1 ano.') : em(36, 'Dentro da referência e com risco baixo, em 3 anos.');
    }
    if (r.estado != Estado.ok) {
      return Repetir(k, Repete.medico, switch (k) {
        'vitd' when r.estado == Estado.baixo => 'Mostre ao médico. Se ele indicar tratamento, pergunte se vale repetir de 3 a 6 meses depois.',
        'b12' when r.estado == Estado.baixo => 'Mostre ao médico. Se houver tratamento, ele diz se precisa repetir.',
        _ => 'Mostre ao médico. É ele quem diz quando repetir.',
      });
    }
    if (k == 'b12' && (eu.remedio.contains('metf') || eu.remedio.contains('omep'))) {
      return Repetir(k, Repete.medico, 'O remédio que você usa pode baixar a B12 com o tempo. Pergunte de quanto em quanto tempo olhar.');
    }
    return Repetir(k, Repete.semData, '');
  }

  List<Repetir> _do(Repete t) => [for (final x in todos) if (x.tipo == t) x];
  bool chegou(Repetir x) => x.quando != null && !agora.isBefore(x.quando!.subtract(const Duration(days: _antecedencia)));

  late final List<Repetir> _datados = _do(Repete.data)..sort((a, b) => a.quando!.compareTo(b.quando!));
  List<Repetir> get naHora => [for (final x in _datados) if (chegou(x)) x];
  List<Repetir> get depois => [for (final x in _datados) if (!chegou(x)) x];
  List<Repetir> get comMedico => _do(Repete.medico);
  List<Repetir> get semData => [for (final x in _do(Repete.semData)) if (!_fazUmAno(x)) x];

  /// Sem prazo de rotina, mas já faz 1 ano: vira pergunta para a consulta, sem alarme.
  List<Repetir> get perguntar => [for (final x in _do(Repete.semData)) if (_fazUmAno(x)) x];
  bool _fazUmAno(Repetir x) => !agora.isBefore(somaMeses(exames.quando(x.chave)!, 12));
}
