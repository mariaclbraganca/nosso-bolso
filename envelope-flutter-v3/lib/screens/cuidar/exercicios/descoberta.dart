import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/movimentos.dart';
import '../../../core/cuidar/exercicio/perfil_treino.dart';
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'entrevista.dart' show festa;
import 'folhas_treino.dart';
import 'midia_tela.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';

/// Só os testes seguros para quem vai fazer.
List<(String, String, String, String)> testesPara(MeuTreino m, [List<String> dorAgora = const []]) =>
    [for (final t in testesDoCorpo) if (serve(t.$3, m.perfil, m.dia.comDor([...m.dia.dorHoje, ...dorAgora]))) t];

class DescobreCorpo extends ConsumerWidget {
  const DescobreCorpo(this.m, {super.key});
  final MeuTreino m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = testesPara(m);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TituloTreino('Vamos descobrir seu corpo', onVoltar: () => ref.irTreino(m.perfil.conversou ? TelaTreino.mim : TelaTreino.entendi)),
      const FalaCuidar.happy('Não é prova. É para eu saber de onde a gente parte.', humor: festa),
      if (l.isNotEmpty)
        CartaoCuidar(filhos: [
          for (final (i, t) in l.indexed) Linha(t.$2, texto: '${movimentos[t.$3]!.nome}, até 30 segundos', traco: i > 0, inicio: Miniatura(t.$3, ultima: true)),
        ])
      else
        CartaoCuidar(filhos: [Text('Com o que dói hoje, prefiro não testar nada agora. Descubro aos poucos, com você.', style: NBText.corpo)]),
      Text('Pare quando quiser. Se algo doer, pare e me conte.', style: apoio),
      if (l.isNotEmpty)
        BotaoLargo('Descobrir agora', tipo: TipoBotao.principal, onTap: () {
          ref.read(descobertaProvider.notifier).state = const Descoberta();
          ref.irTreino(TelaTreino.teste);
        }),
      LinkCuidar('Deixar para outro dia', onTap: () => ref.irTreino(TelaTreino.comeco)),
    ]);
  }
}

/// 30 segundos de cada movimento, com a contagem na tela.
class TesteCorpo extends ConsumerStatefulWidget {
  const TesteCorpo(this.m, {super.key});
  final MeuTreino m;

  @override
  ConsumerState<TesteCorpo> createState() => _TesteCorpoState();
}

class _TesteCorpoState extends ConsumerState<TesteCorpo> {
  late final MidiaTreino _midia = ref.read(midiaTreinoProvider);
  Timer? _t;
  int _s = 30;
  bool _segura = false;

  Descoberta get _d => ref.read(descobertaProvider);
  set _d(Descoberta d) => ref.read(descobertaProvider.notifier).state = d;

  @override
  void initState() {
    super.initState();
    _midia.telaAcesa(true);
    _contar();
  }

  void _dizer(String t) {
    if (widget.m.voz) _midia.dizer([t]);
  }

  void _contar() {
    _t?.cancel();
    _s = 30;
    _dizer('Pode começar, no seu ritmo');
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_segura) return;
      setState(() => _s--);
      if (_s == 10) _dizer('Mais dez segundos');
      if (_s <= 0) _parar();
    });
  }

  void _parar() {
    _t?.cancel();
    _dizer('Pronto');
    _d = _d.com(parou: true);
  }

  /// [v]: 1 fácil, 0 certo, -1 difícil, null pulou.
  void _achou(int? v) {
    final l = testesPara(widget.m, _d.dores), t = l[_d.n], d = _d;
    final novo = d.com(n: d.n + 1, parou: false, niveis: {...d.niveis, if (v != null) t.$1: v});
    if (novo.n >= l.length) return _fim(novo);
    _d = novo;
    _contar();
  }

  Future<void> _doeu() async {
    _segura = true;
    final k = await folhaOndeDoeu(context);
    _segura = false;
    if (k == null || !mounted) return;
    final antes = testesPara(widget.m, _d.dores)[_d.n].$1, d = _d.com(dores: [..._d.dores, k], parou: false);
    final ordem = [for (final t in testesDoCorpo) t.$1], l = testesPara(widget.m, d.dores);
    final i = l.indexWhere((t) => ordem.indexOf(t.$1) > ordem.indexOf(antes));
    if (i < 0) return _fim(d);
    _d = d.com(n: i);
    _contar();
  }

  void _fim(Descoberta d) {
    _t?.cancel();
    _d = d;
    final p = widget.m.perfil, cedo = widget.m.numeroSemana < 3, contou = d.niveis.containsKey('pernas');
    ref.mudarTreino({
      'nv': d.niveis,
      if (cedo) ...{'nv0': d.niveis, 'ad': <String, dynamic>{}},
      if (contou) ...{'cont': d.vezes, if (p.sentarComeco == 0) 'cont0': d.vezes},
      if (d.dores.isNotEmpty) 'protege': {...p.protege, ...d.dores}.toList(),
      'descobriu': d.niveis.isNotEmpty,
    });
    ref.irTreino(TelaTreino.mapa);
  }

  @override
  void dispose() {
    _t?.cancel();
    _midia
      ..parar()
      ..telaAcesa(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(descobertaProvider), l = testesPara(widget.m, d.dores);
    if (d.n >= l.length) return const SizedBox.shrink();
    final t = l[d.n], n = d.vezes;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ProgressoTreino('${d.n + 1} de ${l.length}', d.n / l.length),
      TituloTreino(movimentos[t.$3]!.nome, meio: true),
      MostraMovimento(t.$3, posicao: d.parou ? 0 : _s ~/ 2 % 2, pausado: d.parou),
      const SizedBox(height: 10),
      Text(t.$4, textAlign: TextAlign.center, style: NBText.corpo),
      const SizedBox(height: 8),
      if (!d.parou) ...[
        Text('$_s', textAlign: TextAlign.center, style: NBText.tituloTela.copyWith(fontSize: 56)),
        ParBotoes(BotaoLargo('Parei aqui', tipo: TipoBotao.principal, onTap: _parar), BotaoLargo('Pular este', onTap: () => _achou(null))),
      ] else ...[
        if (t.$1 == 'pernas') ...[
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            BotaoRedondo('menos', dica: 'Menos uma', tamanho: 56, onTap: n == 0 ? null : () => _d = d.com(vezes: n - 1)),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: Text('$n', style: NBText.tituloTela.copyWith(fontSize: 48))),
            BotaoRedondo('mais', dica: 'Mais uma', tamanho: 56, onTap: () => _d = d.com(vezes: n + 1)),
          ]),
          Text('vezes em 30 segundos', textAlign: TextAlign.center, style: apoio),
          const SizedBox(height: 10),
        ],
        Text('Como foi?', textAlign: TextAlign.center, style: NBText.secao),
        const SizedBox(height: 6),
        Escolhas(const {'1': 'Fácil', '0': 'Certo', '-1': 'Difícil'}, onTap: (v) => _achou(int.parse(v))),
      ],
      BotaoDor('Senti dor', onTap: _doeu),
    ]);
  }
}
