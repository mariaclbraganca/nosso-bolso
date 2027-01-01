import 'package:flutter/material.dart';
import '../../../core/plano/fatura_cartao.dart' show somarMeses;
import '../../../core/plano/plano_mensal.dart';
import '../../../core/providers/plano_mensal_provider.dart' show mesDeHoje;
import '../../../ui/components/nb_components.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../home/widgets/home_cartao_saldo.dart' show nomeMes;
import '../../lancar/sheet_receita.dart';
import '../plano_acoes.dart';
import '../plano_acoes_itens.dart';
import '../receita_nao_caiu.dart';
import '../sheets/sheet_receita_plano.dart';
import 'linha_plano.dart';

/// Receitas do plano: as certas já contam; as incertas, só quando caírem.
class ReceitasPlanoCard extends StatelessWidget {
  const ReceitasPlanoCard({super.key, required this.plano});
  final PlanoMensal plano;

  @override
  Widget build(BuildContext context) {
    final p = plano;
    final pessoas = [for (final e in p.porPessoa.entries) '${e.key} ${brl(e.value)}'].join(' · ');
    return BlocoPlano(
      titulo: 'Receitas de ${nomeMes(p.mes)}',
      total: p.entra,
      legenda: pessoas.isEmpty ? null : pessoas,
      incluir: 'Incluir receita',
      onIncluir: () => abrirSheet(context, SheetReceitaPlano(mes: p.mes)),
      filhos: [
        for (final r in p.receitas) _linha(context, r, certa: true),
        if (p.incertas.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: NBSpacing.m),
            child: Text('Só entram quando caírem na conta', style: NBText.rotulo),
          ),
          for (final r in p.incertas) _linha(context, r, certa: false),
        ],
      ],
    );
  }

  Widget _linha(BuildContext context, Map<String, dynamic> r, {required bool certa}) {
    final acoes = PlanoAcoes(context, plano.mes);
    final nome = r['nome'] as String? ?? 'Receita';
    final valor = valorDaReceita(r), caiu = r['recebido'] == true, vale = r['tipo'] == 'vale';
    final quem = (r['quem'] as String?)?.trim() ?? '';
    final mes = r['do_mes_anterior'] == true ? somarMeses(plano.mes, -1) : plano.mes;
    return LinhaPlano(
      key: ValueKey(r['id']),
      nome: nome,
      valor: valor,
      onValor: caiu
          ? null
          : (v) => acoes.mudarReceita(r, {'valor': v}, '$nome: de ${brl(valor)} para ${brl(v)}. Salvo.'),
      onTirar: caiu ? null : () => acoes.tirarReceita(r),
      abaixo: [
        Etiquetas([if (quem.isNotEmpty) SeloNB(quem), if (caiu) seloBom('✓ Recebido')]),
        if (r['do_mes_anterior'] == true)
          Text('Cai no fim de ${nomeMes(somarMeses(plano.mes, -1))} e paga ${nomeMes(plano.mes)}.', style: NBText.legenda),
        if (vale) Text('Conta própria: só para alimentação.', style: NBText.legenda),
        Wrap(children: [
          LinkPlano('Editar', () => abrirSheet(context, SheetReceitaPlano(mes: plano.mes, receita: r))),
          // Mesma folha do Lançar: marca no plano e soma no saldo, uma vez só.
          if (!caiu && !vale && (!certa || mes.compareTo(mesDeHoje()) <= 0))
            LinkPlano('Já caiu', () => abrirSheet(context, SheetReceita(prevista: r, mes: mes))),
          if (!certa && !vale)
            // Sem dia: um dia de fim de mês jogaria a receita para o mês seguinte.
            LinkPlano('É renda certa', () => acoes.mudarReceita(r, {'tipo': 'dinheiro', 'dia': null}, '$nome agora conta no plano.')),
          if (certa && !caiu && r['do_mes_anterior'] != true)
            LinkPlano('Só quando cair', () => acoes.mudarReceita(r, {'tipo': 'eventual'}, '$nome só conta quando cair.')),
          if (caiu && !vale) LinkPlano('Não caiu', () => naoCaiu(context, acoes, r)),
        ]),
      ],
    );
  }
}
