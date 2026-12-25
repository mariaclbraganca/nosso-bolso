import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/futuro/falas_futuro.dart';
import '../../../core/futuro/futuro_base.dart';
import '../../../core/plano/fatura_cartao.dart';
import '../../../core/providers/sincronia_provider.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/time_fala.dart';
import 'pecas.dart';
import 'sheet_parcela.dart';

/// Parcelas e assinaturas do cartão: quanto pesam em cada mês e quando acabam.
class ParcelasTab extends ConsumerWidget {
  const ParcelasTab({super.key, required this.base});
  final FuturoBase base;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = base, ativos = compromissosAtivos(b.compromissos, b.mesInicial);
    final pesos = [for (var k = 0; k < mesesNaTela; k++) b.parcelas(k)];
    final maior = pesos.fold(1.0, (m, v) => v > m ? v : m);
    double valor(Map<String, dynamic> c) => ((c['valor'] as num?) ?? 0).toDouble();
    final doPrimeiro = ativos.parcelas.where((c) => itemNaFatura(c, b.mesInicial) != null).fold(0.0, (s, c) => s + valor(c));

    Widget linha(Map<String, dynamic> c) => LinhaFuturoItem(
          nome: c['descricao'] as String? ?? '',
          detalhe: situacaoDoCompromisso(c, b.mesInicial),
          valor: brl(valor(c)),
          onTap: () => abrirSheet(context, SheetParcela(compromisso: c, mesInicial: b.mesInicial)),
        );

    return PaginaFuturo(onAtualizar: () async => relerDados(ref.invalidate), filhos: [
      TimeFala(key: const PageStorageKey('fala-parcelas'), falas: falasDasParcelas(b)),
      CartaoLista(
        titulo: 'Quanto pesa em cada mês',
        explicacao: 'Parcelas e assinaturas do cartão, no mês em que a fatura é paga.',
        linhas: [for (final (k, v) in pesos.indexed) _Barra(nome: b.nomeInicio(k), valor: v, fracao: v / maior)],
      ),
      CartaoLista(
        titulo: 'Parcelas',
        valor: '${brl(doPrimeiro)} em ${b.nome(0)}',
        explicacao: 'As que terminam primeiro vêm antes. Toque para editar.',
        vazio: 'Nenhuma parcela.',
        linhas: [for (final c in ativos.parcelas) linha(c)],
      ),
      CartaoLista(
        titulo: 'Assinaturas',
        valor: '${brl(ativos.assinaturas.fold(0.0, (s, c) => s + valor(c)))} por mês',
        vazio: 'Nenhuma assinatura.',
        linhas: [for (final c in ativos.assinaturas) linha(c)],
      ),
    ]);
  }
}

/// "Parcela 3 de 6 em janeiro. Termina em abril".
String situacaoDoCompromisso(Map<String, dynamic> c, String mesInicial) {
  if (ehAssinatura(c)) return 'Todo mês, sem data para acabar';
  final comeca = c['mes_fatura'] as String, mes = comeca.compareTo(mesInicial) > 0 ? comeca : mesInicial;
  final i = itemNaFatura(c, mes);
  final parcela = i == null ? '' : 'Parcela ${i.parcela} de ${i.total} em ${nomeDoMesNoFuturo(mes, mesInicial)}. ';
  return '${parcela}Termina em ${nomeDoMesNoFuturo(ultimoMes(c)!, mesInicial)}';
}

class _Barra extends StatelessWidget {
  const _Barra({required this.nome, required this.valor, required this.fracao});
  final String nome;
  final double valor;
  final double fracao;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: MergeSemantics(
          child: Row(children: [
            SizedBox(width: 92, child: Text(nome, style: NBText.corpo.copyWith(fontSize: 14))),
            Expanded(child: BarraProgresso(fracao: fracao, cor: NBColors.reserva, altura: 10)),
            SizedBox(width: 96, child: Text(brl(valor), textAlign: TextAlign.end, style: NBText.rotulo)),
          ]),
        ),
      );
}
