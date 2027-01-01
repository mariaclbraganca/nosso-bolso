import 'dart:ui' show VoidCallback;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/ref_firme.dart';
import '../../core/services/app_navigator.dart';
import '../cuidar/pecas/pecas.dart' show tentar;
import '../sheets/comum.dart' show avisar;
import 'festa.dart';

String minuscula(String t) => t.isEmpty || t.startsWith(RegExp('[A-Z][A-Z]')) ? t : '${t[0].toLowerCase()}${t.substring(1)}';

/// "Hoje", "Amanhã", "Ontem", "Sábado, 23 de janeiro", "Sem data".
String nomeDoDia(DateTime? d, DateTime hoje) {
  if (d == null) return 'Sem data';
  if (d == hoje) return 'Hoje';
  if (d == somaDias(hoje, 1)) return 'Amanhã';
  if (d == somaDias(hoje, -1)) return 'Ontem';
  final s = semanaLonga[diaDaSemana(d)];
  return '${s[0].toUpperCase()}${s.substring(1)}, ${d.day} de ${meses[d.month - 1]}${d.year == hoje.year ? '' : ' de ${d.year}'}';
}

const meses = ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];

/// Não guardou: a frase de "feito" sai, e fica só o aviso do erro.
Future<bool> _envia(Future<void> Function() acao) async {
  final ok = await tentar(acao);
  if (!ok) scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
  return ok;
}

/// Cada ação mostra na hora, guarda por trás e oferece desfazer.
extension AcoesAfazeres on WidgetRef {
  AfazeresNotifier get _n => read(afazeresProvider.notifier);
  Afazeres get _a => read(afazeresProvider).valueOrNull ?? Afazeres(const {});

  /// [junto]: o que mais volta, quando a pessoa desfaz ou quando não guardou.
  Future<bool> _estado(Afazer antes, Afazer novo, String fala, {VoidCallback? junto}) async {
    final r = firme;
    final envio = _envia(() => r._n.mudarEstado([novo]));
    avisar(fala, desfazer: () {
      junto?.call();
      tentar(() => r._n.mudarEstado([antes]));
    });
    final ok = await envio;
    if (!ok) junto?.call();
    return ok;
  }

  /// [em]: o dia em que foi feito, quando não foi hoje.
  Future<void> darBaixa(Afazer x, {DateTime? em, String? fala, VoidCallback? junto}) async {
    final hoje = read(hojeProvider), antes = _a.sequencia;
    if (x.feito) {
      await _estado(x, x.fazerEm(hoje), 'Voltou para hoje.');
      return;
    }
    final novo = x.feitoEm(em ?? hoje), depois = _a.com([novo]).sequencia;
    final ok = await _estado(x, novo, junto: junto, fala ?? (depois > antes ? 'Feito! Sua sequência tem ${quantos(depois, 'dia', 'dias')}.' : 'Feito: ${minuscula(x.texto)}.'));
    final c = navigatorKey.currentContext;
    if (ok && depois > antes && marcos.contains(depois) && c != null && c.mounted) mostrarFesta(c, depois);
  }

  void levarPara(Afazer x, DateTime? dia, {VoidCallback? junto}) {
    final hoje = read(hojeProvider), novo = _a.comLimite([x.fazerEm(dia)]).single;
    _estado(x, novo, junto: junto, dia == hoje ? 'Entrou no dia de hoje.' : dia == null ? 'Guardado, sem data.' : 'Ficou para ${minuscula(nomeDoDia(dia, hoje))}. Sem problema.');
  }

  void deixarPraLa(Afazer x) => _estado(x, x.com(situacao: Situacao.l, em: () => read(hojeProvider)), 'Certo, saiu da lista.');
  void apagarAfazer(Afazer x) => _estado(x, x.com(situacao: Situacao.x, em: () => read(hojeProvider)), 'Apagado.');

  void responderConvite(Afazer x, bool sim) {
    final r = firme, antes = x.ok.contains(_a.eu) ? true : null;
    _envia(() => r._n.responder([x], sim));
    avisar(sim ? 'Combinado! Entrou na sua lista.' : 'Tudo bem. ${_a.nome(x.de)} vai ver a sua resposta.', desfazer: () => tentar(() => r._n.responder([x], antes)));
  }

  void aceitarTodos(List<Afazer> l) {
    final r = firme;
    _envia(() => r._n.responder(l, true));
    avisar('Combinado! ${l.length} coisas entraram na sua lista.', desfazer: () => tentar(() => r._n.responder(l, null)));
  }

  /// Anota um ou vários. Desfazer apaga só o que entrou agora.
  void anotarAfazeres(List<String> textos, {DateTime? dia, List<String> com = const [], bool importante = false}) {
    final r = firme, a = _a, hoje = read(hojeProvider);
    final l = [for (final t in textos.take(maximoPorVez)) Afazer(chave: novaChave(), texto: t, dia: dia, de: a.eu, quem: [a.eu, ...com], importante: importante)];
    final envio = _envia(() => r._n.guardar(l));
    final quem = juntar([for (final i in com) a.nome(i)]);
    avisar(
        '${l.length > 1 ? '${l.length} afazeres anotados' : 'Anotado'}${com.isNotEmpty ? '. $quem ${com.length > 1 ? 'vão' : 'vai'} receber o convite.' : dia == null ? ', sem data.' : ' para ${minuscula(nomeDoDia(dia, hoje))}.'}',
        desfazer: () async => await envio ? tentar(() => r._n.mudarEstado([for (final x in l) x.com(situacao: Situacao.x, em: () => hoje)])) : null);
  }

  void corrigirAfazer(Afazer antes, Afazer novo) {
    final r = firme;
    _envia(() => r._n.guardar([novo]));
    avisar('Mudança guardada.', desfazer: () => tentar(() => r._n.guardar([antes])));
  }
}
