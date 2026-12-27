import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exercicio/movimentos.dart' show regiao;
import '../../../core/cuidar/exercicio/perguntas.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/midia_treino.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'acoes_treino.dart';
import 'ar_guiado.dart';
import 'corpo.dart';
import 'folhas_treino.dart' show ligar;
import 'ligacoes_treino.dart';
import 'navegacao.dart';
import 'pecas_treino.dart';

/// Primeira vez no módulo.
class EntradaTreino extends ConsumerWidget {
  const EntradaTreino({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TituloTreino('Exercícios', onVoltar: () => Navigator.of(context).maybePop()),
        const FalaCuidar.sweet('Oi! Antes de falar de exercício, quero saber de você. Depois a gente descobre junto o que seu corpo já faz.'),
        CartaoCuidar(filhos: [
          Text('Conversa, cerca de 3 minutos', style: NBText.secao),
          Text('Seu motivo, seu dia, seu corpo, sua mente e seu jeito.', style: NBText.corpo),
          const SizedBox(height: 14),
          Text('Descoberta, cerca de 5 minutos', style: NBText.secao),
          Text('Cinco movimentos simples. Pode ficar para outro dia.', style: NBText.corpo),
        ]),
        const CartaoCuidar(titulo: 'Posso usar o que o app já sabe?', filhos: [LigacoesModulos()]),
        BotaoLargo('Vamos conversar', tipo: TipoBotao.principal, onTap: () {
          ref.read(perguntaTreinoProvider.notifier).state = (n: 0, so: false);
          ref.irTreino(TelaTreino.pergunta);
        }),
        const SizedBox(height: 10),
        Text('Suas respostas são só suas. A família não vê.', textAlign: TextAlign.center, style: apoio),
      ]);
}

/// Uma pergunta por tela; a resposta fica guardada ao continuar.
class PerguntaDaEntrevista extends ConsumerStatefulWidget {
  const PerguntaDaEntrevista(this.m, {super.key, required this.n, required this.so});
  final MeuTreino m;
  final int n;
  final bool so;

  @override
  ConsumerState<PerguntaDaEntrevista> createState() => _PerguntaDaEntrevistaState();
}

class _PerguntaDaEntrevistaState extends ConsumerState<PerguntaDaEntrevista> {
  late final p = perguntasTreino[widget.n];
  late List<String> v = p.tipo == TipoPergunta.mente ? const [] : widget.m.perfil.r(p.id);
  late List<int?> mente = widget.m.perfil.mente.isEmpty ? [null, null, null] : [...widget.m.perfil.mente];
  late bool respirou = v.isNotEmpty;
  bool mexeu = false;

  double get _peso => mente.fold(0, (t, x) => t + (x ?? 0)) / 3;

  String get _fala {
    switch (p.tipo) {
      case TipoPergunta.corpo:
        return v.isEmpty ? '' : 'Vou proteger: ${junta([for (final x in v) regiao(x)])}.';
      case TipoPergunta.mente:
        if (mente.contains(null)) return '';
        return _peso >= 2
            ? 'Obrigada por me contar. Vamos com calma, e você não precisa dar conta disso só.'
            : _peso >= 1
                ? 'Entendi. Vou deixar espaço para relaxar na sua semana.'
                : 'Que bom. Vamos cuidar para continuar assim.';
      case _:
        return v.isEmpty ? '' : p.opcoes[v.last]!.$2;
    }
  }

  bool get _respondeu => p.tipo == TipoPergunta.corpo || (p.tipo == TipoPergunta.mente ? mente.any((x) => x != null) : v.isNotEmpty);

  Future<void> _segue() async {
    // Desmarcar tudo também é mudança: sem guardar, a resposta antiga continuava valendo.
    if (_respondeu || mexeu) {
      ref.mudarEntrevista({
        p.id: p.tipo == TipoPergunta.mente ? mente : p.id == 'saude' && v.isEmpty ? null : v,
        // Mudou a saúde: a liberação antiga do médico não vale para o caso novo.
        if (p.id == 'saude' && mexeu) ...{'medico_treino': false, 'medico_jejum': false},
      });
    }
    ref.read(sugestaoProvider.notifier).state = null;
    if (widget.so) return ref.irTreino(_dona);
    if (widget.n < perguntasTreino.length - 1) {
      ref.read(perguntaTreinoProvider.notifier).state = (n: widget.n + 1, so: false);
    } else {
      ref.irTreino(TelaTreino.entendi);
    }
  }

  /// Quem ainda não terminou a conversa volta para a conferência.
  TelaTreino get _dona => widget.m.perfil.conversou ? TelaTreino.mim : TelaTreino.entendi;

  void _volta() => widget.so
      ? ref.irTreino(_dona)
      : widget.n > 0
          ? ref.read(perguntaTreinoProvider.notifier).state = (n: widget.n - 1, so: false)
          : ref.irTreino(widget.m.perfil.conversou ? TelaTreino.mim : TelaTreino.entrada);

  void _marcar(String k) => setState(() {
        v = responder(p, v, k);
        mexeu = true;
      });

  @override
  Widget build(BuildContext context) {
    final fala = _fala;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      widget.so
          ? TituloTreino('Mudar', onVoltar: _volta)
          : ProgressoTreino(capitulos[p.capitulo], (widget.n + 1) / perguntasTreino.length, onVoltar: _volta),
      TituloTreino(p.titulo),
      if (p.apoio.isNotEmpty) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(p.apoio, style: apoio.copyWith(fontSize: 16))),
      ...switch (p.tipo) {
        TipoPergunta.corpo => [CorpoDores(dores: v, onTap: (k) => setState(() => v = v.contains(k) ? [for (final x in v) if (x != k) x] : [...v, k]))],
        TipoPergunta.mente => [
            PerguntasMente(mente, onMudou: (i, k) => setState(() => mente = [for (var j = 0; j < 3; j++) j == i ? k : mente[j]])),
            if (_peso >= 2.3) const CartaoAjuda('Se estiver pesado, conversar com um profissional ajuda de verdade. O CVV atende no 188, de graça, 24 horas.'),
          ],
        TipoPergunta.respira when !respirou => [
            RespiraComigo(
              aoFalar: (t) {
                if (widget.m.voz) ref.read(midiaTreinoProvider).dizer([t]);
              },
              aoTerminar: () => setState(() => respirou = true),
            ),
          ],
        _ => [for (final e in p.opcoes.entries) OpcaoTreino(e.value.$1, marcada: v.contains(e.key), onTap: () => _marcar(e.key))],
      },
      if (fala.isNotEmpty) p.sweet ? FalaCuidar.sweet(fala) : FalaCuidar.happy(fala),
      BotaoLargo(
        widget.so ? 'Guardar' : p.tipo == TipoPergunta.corpo && v.isEmpty ? 'Nada dói' : _respondeu || mexeu ? 'Continuar' : 'Pular',
        tipo: _respondeu ? TipoBotao.principal : TipoBotao.contorno,
        onTap: _segue,
      ),
    ]);
  }
}

/// As três perguntas sobre as últimas semanas.
class PerguntasMente extends StatelessWidget {
  const PerguntasMente(this.valores, {super.key, required this.onMudou});
  final List<int?> valores;
  final void Function(int qual, int resposta) onMudou;

  @override
  Widget build(BuildContext context) => Column(children: [
        for (final (i, (nome, l)) in perguntasMente.indexed)
          CartaoCuidar(titulo: nome, filhos: [
            Escolhas({for (final (k, x) in l.indexed) '$k': x}, colunas: 2, marcada: '${valores[i]}', onTap: (k) => onMudou(i, int.parse(k))),
          ]),
      ]);
}

/// Um caminho de ajuda, com o telefone a um toque.
class CartaoAjuda extends StatelessWidget {
  const CartaoAjuda(this.texto, {super.key, this.numero = '188'});
  final String texto, numero;

  @override
  Widget build(BuildContext context) => CartaoCuidar(filhos: [
        Text(texto, style: NBText.corpo),
        BotaoLargo('Ligar $numero', onTap: () => ligar(numero)),
      ]);
}

/// Humor da Sweet nas conquistas.
const festa = UnicornMood.celebrate;
