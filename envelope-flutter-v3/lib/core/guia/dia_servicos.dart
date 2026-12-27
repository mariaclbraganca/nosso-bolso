/// O dia de quem vive de serviços: muda de um dia para o outro e no meio dele.
library;

import 'passos_guia.dart';
import 'rotina.dart';
import 'servicos.dart';

/// O que o guia faz quando um pedido cai em cima de um compromisso.
enum _Cai { some, depois }

class _Pedido {
  _Pedido(this.p, {this.fixo = false, this.cai = _Cai.depois, this.encolhe = false});
  final PassoGuia p;
  final bool fixo, encolhe;
  final _Cai cai;
}

const _noite = {'amanha', 'luz', 'p3', 'deitar'};

List<PassoGuia> passosDeServicos(Rotina r, DateTime dia, {DiaGuia d = const DiaGuia(), DadosGuia x = const DadosGuia()}) =>
    _encaixar(_pedidos(r, dia, d, x), r.hora('deita'), d);

List<_Pedido> _pedidos(Rotina r, DateTime dia, DiaGuia d, DadosGuia x) {
  final a = r.hora('acorda'), deita = r.hora('deita'), l = <_Pedido>[], fora = d.saiDeCasa, venda = d.servico == 'venda', foto = r.trabalhos.contains('foto');
  final aula = vaiParaAula(r, dia, d), ini = d.comeca, fim = d.termina, cozinha = r.cozinha(dia, d) && !foraNaHoraDeCozinhar(d);
  void em(int m, String k, int dur, String tipo, String quem, String t, String s, {bool fixo = false, _Cai cai = _Cai.depois, bool encolhe = false}) =>
      l.add(_Pedido(PassoGuia(k, fixo ? m : m + d.atraso(k), dur, tipo, quem, t, s), fixo: fixo, cai: cai, encolhe: encolhe));
  void comer(int m, String k, int dur, String t, {_Cai cai = _Cai.depois}) {
    if (x.comidas[k] case final c?) em(m, k, dur, 'comer', 'raposa', t, c.endsWith('.') ? c : '$c.', cai: cai);
  }
  void cansa(int m, String k, int dur, String tipo, String quem, String t, String s) => em(m, k, dur, tipo, quem, t, s, cai: _Cai.some, encolhe: true);

  em(a, 'bom', 5, 'manha', 'sweet', 'Beber água', 'Bom dia! Abra a janela. A luz ajuda a acordar.');
  if (d.servico.isEmpty) em(a + 5, 'como', 0, 'manha', 'happy', 'Como vai ser hoje?', 'Escolha uma vez. Eu monto o resto e mudo se chamarem você.');
  comer(a + 10, 'cafe', 15, 'Café da manhã');
  if (r.cachorros) em(a + 30, 'dog1', 30, 'casa', 'ultrax', 'Passear com os cachorros', 'Já conta como movimento. Leve água.', cai: _Cai.some);
  cansa(a + 65 > 560 ? 560 : a + 65, 'estuda', 40, 'foco', 'happy', foto ? 'Estudar foto ou vídeo' : 'Estudar', 'Uma aula curta. Anote uma ideia para usar.');
  if (cozinha) em(600, 'cozinha', 100, 'casa', 'raposa', 'Fazer o almoço da casa', 'A receita vem do plano e do que tem na despensa.', cai: _Cai.some);
  comer(fora && ini < 750 && fim > 705 ? fim + 20 : 725, 'alm', 25, 'Almoçar');
  if (1440 + a - deita < 420 || d.dormiuTarde) cansa(755, 'soneca', 20, 'almoco', 'rabbit', 'Descansar 20 minutos', 'A noite foi curta. Eu chamo você.');
  if (d.servico == 'foto') em(ini - 40, 'mochila', 15, 'foco', 'happy', 'Separar o equipamento', 'Confira antes de sair de casa.');
  if (fora) {
    em(ini, 'servico', fim - ini, 'foco', 'happy', d.servico == 'foto' ? 'Trabalho de foto' : 'Serviço', 'Bom trabalho. Só mando aviso de água.', fixo: true);
    em(fim + 2, 'recebeu', 3, 'foco', 'astrix', 'Anotar o que recebeu', 'Valor e quem pagou. Falta uma parte? Anote também.');
    if (d.servico == 'foto') em(fim + 8, 'copia', 10, 'foco', 'happy', 'Guardar as fotos em dois lugares', 'Cartão e computador. Só depois limpe o cartão.');
  }
  if (d.servico != 'foto' && r.trabalhos.isNotEmpty) cansa(780, 'buscar', 30, 'foco', 'happy', 'Procurar trabalho', 'Três passos. Fez, acabou por hoje.');
  if (foto) cansa(815, 'edita1', 50, 'foco', 'happy', 'Editar fotos', 'Um bloco só. Depois tem pausa.');
  if (foto && !venda) cansa(875, 'edita2', 50, 'foco', 'happy', 'Editar mais um pouco', 'O segundo bloco. O resto fica para amanhã.');
  comer(930, 'lanche', 10, 'Lanche da tarde', cai: _Cai.some);
  if (venda) {
    final f = aula && r.saiParaAula - 45 < 1110 ? r.saiParaAula - 45 : 1110, o = r.oQueVende.isEmpty ? 'Vender' : 'Vender ${r.oQueVende}';
    if (f - 960 >= 30) {
      em(960, 'venda', f - 960, 'foco', 'happy', o, 'Água, boné e troco. Volta às ${horaDita(f)}.', fixo: true);
      em(f + 5, 'caixa', 3, 'foco', 'astrix', 'Anotar a venda', 'Quanto entrou hoje? O Pix recebido já chega sozinho.');
    }
  } else {
    if (r.cachorros) em(fora && fim > 935 ? fim + 30 : 965, 'dog2', 25, 'casa', 'ultrax', 'Passear com os cachorros', 'O segundo passeio do dia.', cai: _Cai.some);
    final (nome, porque) = x.podeBicicleta ? jeitosDeMexer[d.jeito]! : (x.exercicio, x.textoExercicio);
    cansa(1000, 'mexer', x.podeBicicleta ? 20 : x.minutosExercicio, 'mexer', 'ultrax', nome, x.podeBicicleta ? '$porque.' : porque);
  }
  if (aula) {
    em(r.saiParaAula - 30, 'banho', 20, 'chegada', 'sweet', 'Banho', 'E a mochila da aula do lado da porta.', cai: _Cai.some);
    em(r.saiParaAula, 'aula', r.voltaDaAula - r.saiParaAula, 'foco', 'happy', 'Aula', 'Saia agora. Só volto a avisar depois da aula.', fixo: true);
    comer(r.voltaDaAula + 25, 'jantar', 25, 'Jantar');
  } else {
    em(1130, 'banho', 20, 'chegada', 'sweet', 'Banho', 'Sem pressa hoje.');
    cansa(1160, 'meta', 20, 'foco', 'happy', 'Um passo da sua meta', r.passoDaMeta);
    comer(1230, 'jantar', 30, 'Jantar');
  }
  if (x.reuniao case final m?) em(m, 'reuniao', 30, 'reuniao', 'happy', 'Reunião da família', 'O relatório já está pronto.', fixo: true);
  em(deita - 60, 'amanha', 5, 'noite', 'rabbit', 'Deixar o amanhã pronto', 'Escolha só a primeira coisa. O resto sai da cabeça.');
  em(deita - 30, 'luz', 10, 'noite', 'rabbit', 'Luz baixa', 'Celular longe da cama. Eu continuo cuidando.');
  if (x.pausa.isNotEmpty) em(deita - 15, 'p3', 10, 'pausa', 'ultrax', x.pausa, 'Vá para o quarto e faça agora. Depois, é só dormir.');
  em(deita, 'deitar', 0, 'noite', 'rabbit', 'Deitar', 'Boa noite. Até ${horaDita(a)}, nenhum aviso.');
  return l;
}

/// Nada se encosta: o que não cabe sai do dia, e o sono fica.
List<PassoGuia> _encaixar(List<_Pedido> l, int deita, DiaGuia d) {
  final fixos = [for (final x in l) if (x.fixo) x.p]..sort((a, b) => a.inicio.compareTo(b.inicio)), soltos = [for (final x in l) if (!x.fixo) x], r = <PassoGuia>[...fixos];
  soltos.sort((a, b) => a.p.inicio.compareTo(b.p.inicio));
  var noite = 0; // a noite segue a ordem dela, mesmo quando o serviço termina tarde
  // Comer, noite e manhã escolhem o lugar antes do que pode ficar para outro dia.
  for (final x in [...soltos.where((x) => x.cai == _Cai.depois), ...soltos.where((x) => x.cai == _Cai.some)]) {
    if (d.leve && const {'edita2', 'meta'}.contains(x.p.chave)) continue;
    final dur = d.leve && x.encolhe && x.p.minutos > 15 ? 15 : x.p.minutos, daNoite = _noite.contains(x.p.chave), fim = daNoite ? 9999 : x.p.refeicao ? deita - 15 : deita - 60, ate = x.cai == _Cai.some ? x.p.inicio + 60 : fim;
    var t = daNoite && noite > x.p.inicio ? noite : x.p.inicio;
    for (var mudou = true; mudou;) {
      mudou = false;
      for (final y in r) {
        if (t < y.fim && t + dur > y.inicio || dur == 0 && t > y.inicio && t < y.fim) {
          t = y.fim;
          mudou = true;
        }
      }
    }
    if (t > ate || t + dur > fim) continue;
    if (daNoite) noite = t + dur;
    r.add(PassoGuia(x.p.chave, t, dur, x.p.tipo, x.p.quem, x.p.titulo, x.p.texto));
  }
  return r..sort((a, b) => a.inicio == b.inicio ? a.fim.compareTo(b.fim) : a.inicio.compareTo(b.inicio));
}
