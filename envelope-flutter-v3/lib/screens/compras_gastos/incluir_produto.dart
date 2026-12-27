import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/compras_gastos_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'acaba_tela.dart';

/// Uma pergunta só, uma vez só, para o produto que apareceu em um cupom.
class PerguntaDura extends ConsumerWidget {
  const PerguntaDura(this.p, {super.key});
  final Produto p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoje = DateTime.now(), v = p.ultima!.valor;
    return CartaoCuidar(cor: NBColors.ambarClaro, titulo: 'Quanto tempo dura na sua casa?', filhos: [
      Text([p.nome, if (p.quantia.isNotEmpty) p.quantia, if (v > 0) brl(v)].join(' · '), style: forte),
      Fichas({for (final e in duracoes.entries) '${e.key}': e.value}, marcadas: const [], onTap: (k) {
        final n = int.parse(k);
        guardarProduto(ref, p, p.respondeu(n, hoje), n == 0 ? 'Tudo bem. Na próxima compra eu descubro sozinho.' : 'Anotado. Na segunda compra eu corrijo pelo que aconteceu de verdade.');
      }),
      const SizedBox(height: 6),
      Text('Pergunto uma vez só para cada produto novo.', style: apoio),
    ]);
  }
}

class IncluirProdutoTela extends ConsumerStatefulWidget {
  const IncluirProdutoTela({super.key});

  @override
  ConsumerState<IncluirProdutoTela> createState() => _IncluirProdutoTelaState();
}

class _IncluirProdutoTelaState extends ConsumerState<IncluirProdutoTela> {
  final _outro = TextEditingController();
  String _nome = '', _chave = '';
  var _escrever = false;

  @override
  void dispose() {
    _outro.dispose();
    super.dispose();
  }

  void _escolher(String chave, String nome) {
    if ((ref.read(reposicaoProvider).valueOrNull ?? const []).any((p) => p.chave == chave)) return avisar('$nome já está aqui.');
    setState(() {
      _chave = chave;
      _nome = nome;
    });
  }

  void _escreveu() {
    final n = _outro.text.trim(), k = chaveDoProduto(n);
    if (k.length < 2) return avisar('Escreva o nome do produto.');
    FocusScope.of(context).unfocus();
    _escolher(k, n);
  }

  Future<void> _guardar(int dias) async {
    final n = ref.read(reposicaoProvider.notifier), novo = Produto.novo(_chave, _nome, dias, DateTime.now());
    final ok = await guardarProduto(ref, novo.semAcompanhar(DateTime.now()), novo, '$_nome está aqui. Eu aviso antes de acabar.');
    if (!ok || !mounted) return;
    Navigator.pop(context);
    n.atualizar();
  }

  @override
  Widget build(BuildContext context) {
    final tem = {for (final p in ref.watch(reposicaoProvider).valueOrNull ?? const <Produto>[]) p.chave};
    if (_nome.isNotEmpty) {
      return TelaSimples('Quanto tempo dura?', onVoltar: () => setState(() => _nome = ''), filhos: [
        GuiaFala(UnicornType.astrix, 'Quanto tempo dura $_nome na sua casa, contando de hoje?', mais: 'Pode ser um palpite. Quando comprarem de novo, eu corrijo pelo que aconteceu de verdade.'),
        for (final e in duracoes.entries) Resposta(e.value, onTap: () => _guardar(e.key)),
      ]);
    }
    return TelaSimples('Incluir um produto', filhos: [
      const GuiaFala(UnicornType.astrix, 'O que acaba aí e vocês compram de novo?'),
      Fichas({for (final e in produtosComuns.entries) if (!tem.contains(e.key)) e.key: e.value}, marcadas: const [], onTap: (k) => _escolher(k, produtosComuns[k]!)),
      const SizedBox(height: 16),
      if (_escrever) ...[
        CampoGrande(_outro, pergunta: 'Qual produto?', exemplo: 'Exemplo: vela', limite: 40),
        BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: _escreveu),
      ] else
        BotaoLargo('Escrever outro', onTap: () => setState(() => _escrever = true)),
    ]);
  }
}
