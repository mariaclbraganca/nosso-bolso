import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/cartoes.dart';
import '../../core/plano/fatura_cartao.dart';
import '../../core/providers/cartoes_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import 'cartoes_widgets.dart';

/// Cartões de crédito: a fatura de cada cartão (ou de todos juntos), com as
/// compras do ciclo, quem comprou, e as parcelas e assinaturas.
/// Abre pela fatura no Início e por "Ver compras" nas faturas em Contas.
class CartoesScreen extends ConsumerStatefulWidget {
  const CartoesScreen({super.key, this.cartaoId});

  /// Cartão já selecionado ao abrir (null = todos).
  final String? cartaoId;

  @override
  ConsumerState<CartoesScreen> createState() => _CartoesScreenState();
}

class _CartoesScreenState extends ConsumerState<CartoesScreen> {
  late String? _cartao = widget.cartaoId;
  String? _pessoa;
  int _desloc = 0; // 0 = fatura aberta; -1 anterior; +1 próxima

  @override
  Widget build(BuildContext context) {
    final cartoes = ref.watch(cartoesProvider).valueOrNull ?? const [Cartao.padrao];
    final membros = ref.watch(listaUsuariosProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    final nomeDe = {for (final m in membros) m['id'] as String: ((m['nome'] as String?) ?? '').split(' ').first};
    final compras = ref.watch(comprasCartaoProvider);
    final compromissos = ref.watch(compromissosCartaoProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    final hoje = DateTime.now();
    final selecionados = _cartao == null ? cartoes : cartoes.where((c) => c.id == _cartao).toList();

    // mês de vencimento de cada fatura mostrada (a aberta de cada cartão + deslocamento)
    final mesDe = {for (final c in selecionados) c.id: somarMeses(mesDaFaturaAberta(c, hoje), _desloc)};
    final faturas = [
      for (final c in selecionados)
        (
          cartao: c,
          mes: mesDe[c.id]!,
          total: totalDaFatura(c, mesDe[c.id]!, compras, comprometidoNaFatura(compromissos, mesDe[c.id]!)),
        ),
    ];
    final doCiclo = [
      for (final x in compras)
        if (selecionados.any((c) => c.id == x.cartaoId && c.naFatura(x.data, mesDe[c.id]!)))
          if (_pessoa == null || x.usuarioId == _pessoa) x,
    ];
    final principal = selecionados.where((c) => c.principal).firstOrNull;
    final itensFixos = principal == null ? const <({String descricao, double valor, int? parcela, int? total})>[] : itensDaFatura(compromissos, mesDe[principal.id]!);
    final nomeCartao = {for (final c in cartoes) c.id: c.nome};

    return Scaffold(
      appBar: AppBar(title: const Text('Cartões de crédito')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 8, NBSpacing.margemTela, 40),
        children: [
          if (cartoes.length > 1)
            Segmentado<String>(
              opcoes: {'': 'Todos', for (final c in cartoes) c.id: c.nome},
              valor: _cartao ?? '',
              onChanged: (v) => setState(() => _cartao = v.isEmpty ? null : v),
            ),
          const SizedBox(height: NBSpacing.m),
          SeletorFatura(
            rotulo: _desloc == 0 ? 'Fatura aberta' : (_desloc < 0 ? 'Fatura anterior${_desloc < -1 ? ' (${-_desloc})' : ''}' : 'Próxima fatura'),
            onAnterior: () => setState(() => _desloc--),
            onProxima: _desloc >= 1 ? null : () => setState(() => _desloc++),
          ),
          const SizedBox(height: NBSpacing.s),
          ResumoFaturas(faturas: faturas),
          const SizedBox(height: NBSpacing.l),
          if (membros.length > 1)
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChipNB(rotulo: 'Todos', selecionado: _pessoa == null, onTap: () => setState(() => _pessoa = null)),
              for (final m in membros)
                ChipNB(
                  rotulo: nomeDe[m['id']] ?? '',
                  selecionado: _pessoa == m['id'],
                  onTap: () => setState(() => _pessoa = m['id'] as String),
                ),
            ]),
          const SizedBox(height: NBSpacing.m),
          ListaComprasCartao(
            compras: doCiclo,
            nomeDe: nomeDe,
            nomeCartao: selecionados.length > 1 ? nomeCartao : const {},
          ),
          if (itensFixos.isNotEmpty && _pessoa == null) ...[
            const SizedBox(height: NBSpacing.l),
            Text('Parcelas e assinaturas · ${principal!.nome}', style: NBText.secao),
            const SizedBox(height: NBSpacing.s),
            CartaoNB(
              child: Column(children: [
                for (final i in itensFixos)
                  LinhaPrevia(
                    rotulo: i.parcela == null ? '${i.descricao} · assinatura' : '${i.descricao} · ${i.parcela}/${i.total}',
                    valor: i.valor,
                  ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}
