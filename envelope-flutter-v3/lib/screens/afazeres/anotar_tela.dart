import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/afazeres_provider.dart';
import '../cuidar/alimentacao/entradas_comida.dart' show ouvirFrase;
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'acoes.dart';
import 'pecas_afazeres.dart';

/// Anota um ou vários de uma vez, para si ou com alguém da casa.
class AnotarAfazeres extends ConsumerStatefulWidget {
  const AnotarAfazeres({super.key, this.editar, this.inicial = ''});
  final Afazer? editar;
  final String inicial;

  @override
  ConsumerState<AnotarAfazeres> createState() => _AnotarAfazeresState();
}

class _AnotarAfazeresState extends ConsumerState<AnotarAfazeres> {
  late final _texto = TextEditingController(text: widget.editar?.texto ?? widget.inicial)..addListener(() => setState(() {}));
  late final DateTime _hoje = ref.read(hojeProvider);
  late DateTime? _dia = widget.editar == null ? _hoje : widget.editar!.dia;
  late var _outro = widget.editar != null && _dia != _hoje && _dia != somaDias(_hoje, 1);
  late final Set<String> _com = {...?widget.editar?.quem}..remove(ref.read(afazeresProvider).valueOrNull?.eu);
  late var _importante = widget.editar?.importante ?? false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  List<String> get _linhas => umPorLinha(_texto.text);

  Future<void> _falar() async {
    final t = await ouvirFrase(ref, 'Diga o que precisa ser feito');
    if (t == null || !mounted) return;
    final antes = _texto.text.trim();
    _texto.text = antes.isEmpty || widget.editar != null ? t : '$antes\n$t';
  }

  void _guardar() {
    final x = widget.editar, a = ref.read(afazeresProvider).valueOrNull, l = _linhas;
    if (a == null || l.isEmpty) return;
    Navigator.pop(context);
    if (x == null) return ref.anotarAfazeres(l, dia: _dia, com: [for (final i in a.outros.keys) if (_com.contains(i)) i], importante: _importante);
    final quem = [a.eu, ..._com];
    ref.corrigirAfazer(x, x.com(texto: l.first, dia: () => _dia, quem: quem, importante: _importante, ok: [for (final i in x.ok) if (quem.contains(i)) i], nao: [for (final i in x.nao) if (!quem.contains(i)) i]));
  }

  String _limite(Afazeres a) {
    if (!_importante || _dia == null) return '';
    final n = _linhas.isEmpty ? 1 : _linhas.length, cabem = maximoImportantes - a.importantes(_dia, fora: widget.editar?.chave ?? ''), sobra = n - (cabem < 0 ? 0 : cabem);
    return sobra <= 0 ? '' : 'Cabem $maximoImportantes importantes por dia, para não pesar. ${sobra == 1 ? 'Um entra' : '$sobra entram'} em “Depois, se der”.';
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(afazeresProvider).valueOrNull ?? Afazeres(const {}), novo = widget.editar == null, n = _linhas.length, amanha = somaDias(_hoje, 1), limite = _limite(a), outros = a.outros;
    Widget titulo(String t) => Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Semantics(header: true, child: Text(t, style: grande)));
    Widget quando(String t, DateTime d) => Opcao(t, marcada: !_outro && _dia == d, onTap: () => setState(() => (_dia = d, _outro = false)));
    return TelaSimples(novo ? 'Anotar afazeres' : 'Mudar o afazer', filhos: [
      CampoGrande(_texto, pergunta: 'O que precisa ser feito?', exemplo: novo ? 'Escreva um por linha, ou cole uma lista pronta.' : '', linhas: novo ? 5 : 1, limite: novo ? null : 80, foco: novo && widget.inicial.isEmpty),
      BotaoLargo('Falar em vez de escrever', onTap: _falar),
      titulo('Para quando?'),
      LadoALado([
        quando('Hoje', _hoje),
        quando('Amanhã', amanha),
        Opcao('Outro dia', marcada: _outro, onTap: () => setState(() {
              if (_outro) return;
              _outro = true;
              _dia = null;
            })),
      ]),
      if (_outro) ...[
        EscolherDia(hoje: _hoje, marcado: _dia, onDia: (d) => setState(() => _dia = d)),
        Opcao('Sem data', marcada: _dia == null, onTap: () => setState(() => _dia = null)),
      ],
      if (outros.isNotEmpty) ...[
        titulo('Quem participa?'),
        LadoALado([
          Opcao('Só eu', marcada: _com.isEmpty, onTap: () => setState(_com.clear)),
          for (final e in outros.entries) Opcao(e.value, marcada: _com.contains(e.key), onTap: () => setState(() => _com.remove(e.key) || _com.add(e.key))),
          if (outros.length > 1) Opcao('Todos', marcada: _com.length == outros.length, onTap: () => setState(() => _com.addAll(outros.keys))),
        ]),
      ],
      titulo('É importante?'),
      LadoALado([
        Opcao('Sim, vem primeiro', marcada: _importante, onTap: () => setState(() => _importante = true)),
        Opcao('Pode esperar', marcada: !_importante, onTap: () => setState(() => _importante = false)),
      ]),
      if (limite.isNotEmpty) Nota(limite),
      if (n > maximoPorVez) const Nota('Entram $maximoPorVez por vez. Guarde estes e cole o resto depois.'),
      BotaoLargo(!novo ? 'Guardar a mudança' : n > 1 ? 'Guardar ${n > maximoPorVez ? maximoPorVez : n} afazeres' : 'Guardar', tipo: TipoBotao.principal, onTap: n == 0 ? null : _guardar),
    ]);
  }
}
