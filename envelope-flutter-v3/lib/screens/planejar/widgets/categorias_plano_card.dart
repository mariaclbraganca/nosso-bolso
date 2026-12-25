import 'package:flutter/material.dart';
import '../../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../../core/plano/plano_mensal.dart';
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../sheets/comum.dart';
import '../../sheets/sheet_envelope.dart';
import '../plano_acoes.dart';
import '../sheets/sheet_incluir_categoria.dart';
import 'linha_plano.dart';

/// Quanto separar para cada categoria no mês.
class CategoriasPlanoCard extends StatelessWidget {
  const CategoriasPlanoCard({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context) {
    final p = plano;
    final acoes = PlanoAcoes(context, p.mes);
    return BlocoPlano(
      titulo: 'Categorias',
      total: p.totalCategorias,
      legenda: p.rascunho ? null : 'Categoria com gasto entra na lista sozinha.',
      incluir: 'Incluir categoria',
      onIncluir: () => abrirSheet(context, SheetIncluirCategoria(plano: p)),
      filhos: [
        for (final c in p.categorias)
          LinhaPlano(
            key: ValueKey('${p.mes}-${c.id}'),
            emoji: c.emoji,
            nome: c.nome,
            valor: c.valor,
            aceitaZero: true,
            onValor: (v) => acoes.trocarCategoria(c, v, rascunho: p.rascunho),
            onTirar: c.valor > 0 || c.estimativa > 0 ? () => acoes.tirarCategoria(c) : null,
            abaixo: [
              Etiquetas([
                if (p.rascunho) c.definido ? seloBom('Definido por você') : SeloNB(_origem(c)),
                if (c.semCobertura > 0)
                  seloAviso('Estimativa ${brl(c.estimativa)} · faltam ${brl(c.semCobertura)}')
                else if (c.gasto > 0 && c.valor <= 0)
                  seloAviso(c.estimativa > 0 ? 'Estimativa ${brl(c.estimativa)}' : 'Sem orçado'),
                if (c.soNesteMes) SeloNB('Só em ${nomeMes(p.mes)}'),
              ]),
              if (p.rascunho && c.media > 0)
                Text('${c.motivo == null || _ehMedia(c) ? '' : '${c.motivo} '}Média: ${brl(c.media)}', style: NBText.legenda),
              if (!p.rascunho && (c.valor > 0 || c.gasto > 0)) _Gasto(c),
              if (p.rascunho && c.definido && c.sugestao != null && (c.sugestao! - c.valor).abs() > 0.004)
                LinkPlano('Voltar para a sugestão (${brl(c.sugestao!)})', () => acoes.orcar(c.id, null)),
              if (!p.rascunho && c.soNesteMes)
                LinkPlano('Usar também em ${nomeMes(somarMeses(p.mes, 1))}', () => _repetir(acoes, c)),
            ],
          ),
      ],
    );
  }

  /// Sem a resposta do Astrix, a sugestão é a própria média.
  static bool _ehMedia(CategoriaPlano c) => c.motivo?.startsWith('Média dos') ?? false;

  static String _origem(CategoriaPlano c) => switch (c) {
        _ when _ehMedia(c) => 'Média dos 3 meses',
        CategoriaPlano(motivo: _?) => 'Sugestão do Astrix',
        _ => 'Do rascunho',
      };

  Future<void> _repetir(PlanoAcoes acoes, CategoriaPlano c) async {
    final prox = somarMeses(plano.mes, 1);
    if (acoes.jaTemTemporaria(c.nome, prox)) return avisar('${c.nome} já está em ${nomeMes(prox)}.');
    final v = c.valor > 0 ? c.valor : c.gasto;
    if (await acoes.criarCategoria(c.nome, v, todosOsMeses: false, emoji: c.emoji, noMes: prox)) {
      avisar('${c.nome} entrou em ${nomeMes(prox)} com ${brl(v)}.');
    }
  }
}

class _Gasto extends StatelessWidget {
  const _Gasto(this.c);
  final CategoriaPlano c;

  @override
  Widget build(BuildContext context) {
    // Com estimativa maior que o orçado, o gasto se compara com ela.
    final teto = c.estimativa > c.valor ? c.estimativa : c.valor;
    final resta = teto - c.gasto, passou = resta < -0.004;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 6),
      BarraProgresso(fracao: teto > 0 ? (c.gasto / teto).clamp(0.0, 1.0) : 1, cor: passou ? NBColors.estouro : NBColors.verde),
      const SizedBox(height: 4),
      Text('Gasto ${brl(c.gasto)} · ${passou ? 'passou ${brl(-resta)}' : 'restam ${brl(resta)}'}', style: NBText.legenda),
    ]);
  }
}

/// Dinheiro que se guarda todo mês. Não entra na conta do mês.
class ReservasPlanoCard extends StatelessWidget {
  const ReservasPlanoCard({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context) {
    final acoes = PlanoAcoes(context, plano.mes);
    return BlocoPlano(
      titulo: 'Guardar na reserva',
      total: plano.reservas.fold<double>(0.0, (s, r) => s + r.valor),
      legenda: 'Não entra na conta do mês.',
      incluir: 'Incluir reserva',
      onIncluir: () => abrirEnvelope(context, natureza: NaturezaEnvelope.reserva),
      filhos: [
        for (final r in plano.reservas)
          LinhaPlano(
            key: ValueKey('${plano.mes}-${r.id}'),
            emoji: r.emoji,
            nome: r.nome,
            valor: r.valor,
            onValor: (v) => acoes.trocarCategoria(r, v, rascunho: false),
            onTirar: () => acoes.tirarCategoria(r),
            abaixo: [LinkPlano('Editar', () => abrirEnvelope(context, envelope: r.env))],
          ),
      ],
    );
  }
}
