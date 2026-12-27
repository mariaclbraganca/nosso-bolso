import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/exames.dart' show mesLongo;
import '../../core/providers/economia_provider.dart';
import '../../core/utils/moeda.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'teclado_valor.dart';

/// Mostra a espera e a falha dos preços sempre do mesmo jeito.
class ComPrecos extends ConsumerWidget {
  const ComPrecos(this.monta, {super.key});
  final List<Widget> Function(Precos) monta;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(precosProvider).when(
        loading: () => const SizedBox(height: 240, child: UnicornCarregando(texto: 'Olhando os cupons…')),
        error: (_, __) => UnicornErro(mensagem: 'Não consegui ver os preços agora.', onTentar: () => ref.invalidate(precosProvider)),
        data: (p) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: monta(p)),
      );
}

class QualProdutoTela extends StatelessWidget {
  const QualProdutoTela({super.key});

  @override
  Widget build(BuildContext context) => TelaSimples('Qual produto você vai comprar?', filhos: [
        ComPrecos((p) => [
              if (p.produtos.isEmpty) const GuiaFala(UnicornType.astrix, 'Ainda não conheço os preços de vocês. Leia um cupom do mercado e eu começo a lembrar.'),
              for (final x in p.produtos) Resposta(x.nome, onTap: () => abrirTela(context, PrecoTela(x))),
              if (p.produtos.isNotEmpty) const Nota('Aqui ficam os produtos dos seus cupons.'),
            ]),
      ]);
}

/// Tamanho e preço da etiqueta. O app faz a conta por quilo, litro ou unidade.
class PrecoTela extends StatefulWidget {
  const PrecoTela(this.p, {super.key});
  final ProdutoPreco p;

  @override
  State<PrecoTela> createState() => _PrecoTelaState();
}

class _PrecoTelaState extends State<PrecoTela> {
  late var _tam = widget.p.tamanhoNormal;
  var _outro = false, _centavos = 0;
  final _digitado = TextEditingController();

  @override
  void dispose() {
    _digitado.dispose();
    super.dispose();
  }

  bool get _unidade => widget.p.medida == 'unidade';

  void _ver() {
    final t = _outro ? parseMoeda(_digitado.text) / (_unidade ? 1 : 1000) : _tam;
    if (t <= 0) return avisar('Diga o tamanho do pacote primeiro.');
    if (_centavos == 0) return avisar('Digite o preço da etiqueta primeiro.');
    abrirTela(context, RespostaPreco(widget.p, _centavos / 100, t));
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    return TelaSimples('Preço do produto: ${p.nome.toLowerCase()}', filhos: [
      const GuiaFala(UnicornType.astrix, 'Toque no tamanho e digite o preço da etiqueta.', mais: 'Olhe a etiqueta na prateleira. Toque no tamanho do pacote. Depois digite o preço usando os números. Eu faço a conta para você.'),
      Text('Qual é o tamanho do pacote?', style: grande),
      const SizedBox(height: 8),
      Fichas({for (final t in p.tamanhos) '$t': p.tamanhoEscrito(t), 'outro': 'Outro tamanho'}, marcadas: [_outro ? 'outro' : '$_tam'], onTap: (k) => setState(() {
            _outro = k == 'outro';
            if (!_outro) _tam = double.parse(k);
          })),
      const SizedBox(height: 14),
      if (_outro) CampoGrande(_digitado, pergunta: _unidade ? 'Quantas unidades vêm?' : p.medida == 'kg' ? 'Quantos gramas tem?' : 'Quantos ml tem?', exemplo: _unidade ? 'Exemplo: 10' : 'Exemplo: 340', numero: true),
      Text('Quanto está custando?', style: grande),
      const SizedBox(height: 8),
      TecladoValor(centavos: _centavos, onMudar: (v) => setState(() => _centavos = v), onVer: _ver),
    ]);
  }
}

class RespostaPreco extends StatelessWidget {
  const RespostaPreco(this.p, this.preco, this.tamanho, {super.key});
  final ProdutoPreco p;
  final double preco, tamanho;

  @override
  Widget build(BuildContext context) {
    final r = compararPreco(p, preco, tamanho), dif = brl(r.diferenca.abs());
    final (titulo, fala) = switch (r.nivel) {
      1 => ('Está mais caro que o normal', 'São $dif a mais neste pacote. Se ainda tem em casa, dá para esperar.'),
      -1 => ('Está mais barato que o normal', 'São $dif a menos neste pacote. Leve só o que a casa gasta antes de vencer.'),
      _ => ('O preço está normal', 'É parecido com o que vocês sempre pagam. Pode comprar tranquilo.'),
    };
    final linhas = [for (final h in p.historico) (mesLongo(DateTime.parse('${h.mes}-01')), h.preco, false), ('Hoje', r.porMedida, true)];
    final max = linhas.map((l) => l.$2).reduce((a, b) => a > b ? a : b);
    return TelaSimples(titulo, filhos: [
      GuiaFala(UnicornType.astrix, fala, humor: r.nivel > 0 ? UnicornMood.thinking : UnicornMood.celebrate, mais: 'A barra escura é o preço de hoje. As outras são os preços que vocês pagaram nos meses anteriores. Barra maior quer dizer mais caro.'),
      CartaoCuidar(titulo: 'Preço de cada ${p.medida == 'kg' ? 'quilo' : p.medida}', filhos: [
        for (final (nome, v, hoje) in linhas)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(nome, style: hoje ? forte : NBText.corpo)), Text(brl(v), style: forte)]),
              const SizedBox(height: 4),
              FractionallySizedBox(
                widthFactor: (v / max).clamp(.02, 1.0),
                child: Container(height: 14, decoration: BoxDecoration(color: hoje ? NBColors.verde : NBColors.verdeClaro, borderRadius: BorderRadius.circular(4), border: Border.all(color: NBColors.verde))),
              ),
            ]),
          ),
        Nota('Comparo por ${p.medida == 'kg' ? 'quilo' : p.medida}, porque o pacote grande nem sempre é o mais barato.'),
      ]),
      BotaoLargo('Vou comprar', tipo: TipoBotao.principal, onTap: () => _fim(context, 'Certo. Quando você ler o cupom, eu guardo este preço.')),
      BotaoLargo('Vou esperar', onTap: () => _fim(context, 'Certo. O preço de hoje não foi guardado.')),
      LinkCuidar('Digitar outro preço', onTap: () => Navigator.pop(context)),
    ]);
  }

  /// Volta para a escolha do produto, pronto para o próximo da prateleira.
  void _fim(BuildContext context, String dito) {
    Navigator.of(context)
      ..pop()
      ..pop();
    avisar(dito);
  }
}
