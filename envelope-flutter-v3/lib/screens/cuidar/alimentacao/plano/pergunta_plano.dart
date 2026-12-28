import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/anamnese.dart' show alternar;
import '../../../../core/cuidar/plano_alimentar/perguntas.dart';
import '../../../../core/cuidar/plano_alimentar/respostas.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../despensa/guia.dart';
import '../navegacao.dart';
import 'navegar_plano.dart';
import 'remedios_plano.dart';
import 'texto_plano.dart';

/// Uma pergunta por tela. A resposta fica guardada na hora.
class PerguntaDoPlano extends ConsumerStatefulWidget {
  const PerguntaDoPlano(this.m, {super.key});
  final MeuPlano m;

  @override
  ConsumerState<PerguntaDoPlano> createState() => _PerguntaDoPlanoState();
}

class _PerguntaDoPlanoState extends ConsumerState<PerguntaDoPlano> {
  var _porque = false;
  final _texto = GlobalKey<TextoPlanoState>(), _remedios = GlobalKey<RemediosPlanoState>();
  RespostasPlano get _p => widget.m.p;

  Future<void> _guardar(String k, Object? v) => ref.read(guardaPlanoProvider).responder(k, v);

  void _tocar(PerguntaPlano q, String k) {
    if (q.tipo == TipoPergunta.uma) {
      _guardar(q.chave, k);
      return ref.proximaPergunta();
    }
    final l = alternar(_p.varias(q.chave), k);
    _guardar(q.chave, l.isEmpty ? null : l);
  }

  void _continuar(PerguntaPlano q) {
    switch (q.tipo) {
      case TipoPergunta.varias when !_p.respondeu(q.chave):
        return avisar('Marque uma opção, ou toque em “Não sei agora, pular”.');
      case TipoPergunta.numero:
        _guardar(q.chave, _p.numero(q.chave) ?? q.limites.$3);
      case TipoPergunta.remedios:
        if (_remedios.currentState?.concluir() == false) return;
      case TipoPergunta.texto:
        _texto.currentState?.guardar();
      default:
    }
    ref.proximaPergunta();
  }

  void _parar() {
    avisar('Guardei tudo. Quando voltar, continua da mesma pergunta.');
    ref.irComida(TelaComida.planoInicio);
  }

  @override
  Widget build(BuildContext context) {
    final aberta = ref.watch(perguntaPlanoProvider), l = _p.visiveis;
    final q = l.where((x) => x.chave == aberta.chave).firstOrNull ?? l.first, irmas = [for (final x in l) if (x.parte == q.parte) x];
    final corrigindo = aberta.volta != null, continua = q.tipo != TipoPergunta.uma || _p.respondeu(q.chave);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TopoComida(partesPlano[q.parte], onVoltar: ref.perguntaAnterior),
      LinearProgressIndicator(value: (l.indexOf(q) + 1) / l.length, minHeight: 8, color: NBColors.verde, backgroundColor: NBColors.afundado, borderRadius: BorderRadius.circular(4)),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('Parte ${q.parte + 1} de ${partesPlano.length}, pergunta ${irmas.indexOf(q) + 1} de ${irmas.length}', style: apoio),
      ),
      GuiaRaposa([q.titulo, if (q.ajuda.isNotEmpty) q.ajuda].join('\n')),
      if (_porque) CartaoCuidar(cor: NBColors.verdeClaro, filhos: [Text(q.motivo, style: NBText.corpo)]),
      ...switch (q.tipo) {
        TipoPergunta.numero => [_Quantidade(q, _p.numero(q.chave)?.toDouble() ?? q.limites.$3, semGramas: _p.semNumeros, onMudou: (v) => _guardar(q.chave, v))],
        TipoPergunta.remedios => [RemediosPlano(_p.remedios, key: _remedios)],
        TipoPergunta.texto => [TextoPlano(_p.um(q.chave) ?? '', chave: q.chave, titulo: q.titulo, key: _texto)],
        _ => [
            for (final e in q.opcoes.entries)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Opcao(_p.semNumeros && q.chave == 'mcarne' ? e.value.split('\n').first : e.value, marcada: q.tipo == TipoPergunta.uma ? _p.um(q.chave) == e.key : _p.tem(q.chave, e.key), onTap: () => _tocar(q, e.key)),
              ),
          ],
      },
      if (continua) BotaoLargo(corrigindo ? 'Pronto, voltar' : 'Continuar', tipo: TipoBotao.principal, onTap: () => _continuar(q)),
      if (!continua || !_p.respondeu(q.chave))
        LinkCuidar('Não sei agora, pular', onTap: () {
          _guardar(q.chave, null);
          ref.proximaPergunta();
        }),
      LinkCuidar(_porque ? 'Esconder o motivo' : 'Por que você pergunta isso?', onTap: () => setState(() => _porque = !_porque)),
      if (!corrigindo) LinkCuidar('Parar e continuar outro dia', onTap: _parar),
    ]);
  }
}

/// Mais e menos de meia em meia, com o desenho da quantidade.
class _Quantidade extends StatelessWidget {
  const _Quantidade(this.q, this.v, {required this.onMudou, required this.semGramas});
  final bool semGramas;
  final PerguntaPlano q;
  final double v;
  final ValueChanged<double> onMudou;

  @override
  Widget build(BuildContext context) {
    final (menor, maior, _) = q.limites;
    return CartaoCuidar(filhos: [
      Row(children: [
        BotaoRedondo('menos', dica: 'Diminuir', tamanho: 56, cor: NBColors.verdeClaro, onTap: v <= menor ? null : () => onMudou(v - .5)),
        Expanded(child: Semantics(liveRegion: true, child: Text(v == 0 ? 'Não como' : quantas(q, v, semGramas: semGramas), textAlign: TextAlign.center, style: NBText.tituloTela.copyWith(fontSize: 22, height: 1.25)))),
        BotaoRedondo('mais', dica: 'Aumentar', tamanho: 56, cor: NBColors.verdeClaro, onTap: v >= maior ? null : () => onMudou(v + .5)),
      ]),
      ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
            for (var i = 0; i < v; i++) Container(width: v - i < 1 ? 11 : 22, height: 22, decoration: BoxDecoration(color: NBColors.verde, borderRadius: v - i < 1 ? const BorderRadius.horizontal(left: Radius.circular(11)) : BorderRadius.circular(11))),
          ]),
        ),
      ),
    ]);
  }
}
