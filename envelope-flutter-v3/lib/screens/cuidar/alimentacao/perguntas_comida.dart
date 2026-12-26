import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/anamnese.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'guardar_comida.dart';
import 'meu_comida.dart' show mudarEvita;
import 'navegacao.dart';
import 'perguntas_textos.dart';

/// A anamnese: uma pergunta por tela, e dá para parar em qualquer ponto.
class PerguntasComida extends ConsumerStatefulWidget {
  const PerguntasComida(this.m, {super.key});
  final MinhaComida m;

  @override
  ConsumerState<PerguntasComida> createState() => _PerguntasComidaState();
}

class _PerguntasComidaState extends ConsumerState<PerguntasComida> {
  late final Anamnese _eu = widget.m.eu;
  late final _idade = TextEditingController(text: '${_eu.idade ?? ''}');
  late final _altura = TextEditingController(text: '${_eu.altura ?? ''}');
  late final _peso = TextEditingController(text: _eu.peso == null ? '' : '${_eu.peso}'.replaceAll('.', ','));
  String? _erro;

  @override
  void dispose() {
    for (final c in [_idade, _altura, _peso]) {
      c.dispose();
    }
    super.dispose();
  }

  void _guardar(Map<String, dynamic> campos) => ref.read(cuidarProvider.notifier).guardarSecao('anamnese', campos);

  void _seguir() {
    final p = ref.read(perguntaProvider);
    if (p.so || p.n >= 9) {
      _guardar({'ok': true, if (!p.so) 'meio': null});
      ref.read(perguntaProvider.notifier).state = (n: 0, so: false, fim: !p.so);
      return ref.irComida(TelaComida.retrato);
    }
    ref.read(perguntaProvider.notifier).state = (n: p.n + 1, so: false, fim: false);
  }

  void _voltar() {
    final p = ref.read(perguntaProvider);
    if (p.so) return ref.irComida(TelaComida.retrato);
    if (p.n > 0) {
      ref.read(perguntaProvider.notifier).state = (n: p.n - 1, so: false, fim: false);
    } else if (widget.m.eu.feita) {
      ref.irComida(TelaComida.hoje);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _corpo() {
    final e = conferirCorpo(_idade.text, _altura.text, _peso.text);
    if (e != null) return setState(() => _erro = e);
    num? n(TextEditingController c) => num.tryParse(c.text.trim().replaceAll(',', '.'));
    _guardar({'idade': n(_idade), 'altura': n(_altura), 'peso': n(_peso)});
    _seguir();
  }

  Widget _numero(TextEditingController c, String rotulo, String unidade) => LinhaCampo(
        rotulo: rotulo,
        apoio: 'Em $unidade',
        campo: SizedBox(
          width: 128,
          child: TextField(
              controller: c,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              maxLength: 5,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(counterText: '', hintText: '-')),
        ),
      );

  List<Widget> _pergunta(int n) {
    final m = widget.m, eu = m.eu;
    Widget seguir([String t = 'Continuar']) => BotaoLargo(t, tipo: TipoBotao.principal, onTap: _seguir);
    Widget lista(Map<String, String> o, List<String> l, String campo) => Fichas(o, marcadas: l, onTap: (k) => _guardar({campo: alternar(l, k)}));
    Widget opcao(String t, bool on, VoidCallback f) => Padding(padding: const EdgeInsets.only(top: 8), child: Opcao(t, marcada: on, onTap: f));
    return switch (n) {
      0 => [
          for (final e in objetivos.entries)
            opcao(e.value.$1, eu.objetivo == e.key, () {
              mudarComida(ref, {'obj': e.key});
              _seguir();
            }),
        ],
      1 => [
          CartaoCuidar(filhos: [
            _numero(_idade, 'Idade', 'anos'),
            _numero(_altura, 'Altura', 'cm'),
            _numero(_peso, 'Peso', 'kg, só se quiser'),
            const SizedBox(height: 8),
            Text('Para a necessidade de ferro', style: apoio),
            Fichas(const {'s': 'Menstruo', 'n': 'Não menstruo'},
                marcadas: [if (eu.menstrua != null) eu.menstrua! ? 's' : 'n'], onTap: (k) => _guardar({'menstrua': k == 's'})),
            ErroFolha(_erro),
          ]),
          BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: _corpo),
        ],
      2 => [
          CartaoCuidar(filhos: [
            if (eu.graves.isNotEmpty && eu.saude.isNotEmpty) Text('Você já me contou: ${junta(eu.graves)}. Não precisa repetir.', style: NBText.corpo),
            lista({if (eu.saude.isEmpty) ...condicoesSerias, ...condicoes}, eu.condicao, 'cond'),
          ]),
          seguir(),
        ],
      3 => [
          CartaoCuidar(filhos: [
            lista(remedios, eu.remedio, 'rem'),
            const SizedBox(height: 8),
            Text('Nunca pare nem mude um remédio pelo que o app disser.', style: apoio),
          ]),
          seguir(),
        ],
      4 => [
          CartaoCuidar(filhos: [Fichas(restricoes, marcadas: eu.evita, onTap: (k) => mudarEvita(ref, m, k))]),
          seguir(eu.evita.isEmpty ? 'Como de tudo' : 'Continuar'),
        ],
      5 => [
          CartaoCuidar(filhos: [lista(naoGostar, eu.naoGosta, 'nao')]),
          seguir(eu.naoGosta.isEmpty ? 'Gosto de tudo isso' : 'Continuar'),
        ],
      6 => [
          for (final e in rotinas.entries)
            opcao(e.value, eu.rotina == e.key, () {
              _guardar({'rot': e.key});
              _seguir();
            }),
        ],
      7 => [
          for (final (k, q) in refeicoes.indexed)
            CartaoCuidar(filhos: [
              Text(q, style: forte),
              Fichas(diaComum, marcadas: [eu.dia['$k'] ?? ''], onTap: (v) => _guardar({'dia': {...eu.dia, '$k': v}})),
            ]),
          seguir(),
        ],
      8 => [
          CartaoCuidar(filhos: [lista(sinais, eu.sente, 'sin')]),
          seguir(),
        ],
      _ => [
          for (final (t, kcal, trava) in const [
            ('Prefiro sem calorias', false, false),
            ('Quero ver a faixa', true, false),
            ('Contar comida já me fez mal\nDeixo escondido e não ofereço de novo', false, true),
          ])
            opcao(t, false, () {
              mudarComida(ref, {'kcal': kcal, 'trava': trava});
              _seguir();
            }),
        ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(perguntaProvider), n = p.n;
    final (titulo, texto) = titulosPerguntas[n];
    final fala = n == 1 && widget.m.eu.objetivo != null ? objetivos[widget.m.eu.objetivo]?.$2 : falasPerguntas[n], sweet = n == 2 || n == 8;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida('Sobre você',
          onVoltar: _voltar,
          fim: p.so
              ? null
              : TextButton(
                  onPressed: () {
                    _guardar({'ok': true, 'meio': n});
                    ref.irComida(TelaComida.hoje);
                  },
                  child: const Text('Depois'))),
      Row(children: [
        Expanded(child: LinearProgressIndicator(value: (n + 1) / 10, minHeight: 8, color: NBColors.verde, backgroundColor: NBColors.afundado, borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 10),
        Text('${n + 1} de 10', style: apoio),
      ]),
      const SizedBox(height: 6),
      if (fala != null) FalaCuidar.raposa(fala, humor: sweet ? UnicornMood.love : UnicornMood.wave),
      const SizedBox(height: 10),
      Semantics(header: true, child: Text(titulo, style: NBText.tituloTela.copyWith(fontSize: 23, height: 1.25))),
      if (texto.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(texto, style: apoio)),
      const SizedBox(height: 12),
      ..._pergunta(n),
      if (!p.so) LinkCuidar('Pular esta', onTap: _seguir),
    ]);
  }
}
