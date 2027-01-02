import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/plano/plano_mes.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import 'lancar_previa.dart';

/// Dia em que o dinheiro caiu. Começa em hoje; um toque muda.
class QuandoCaiu extends StatelessWidget {
  const QuandoCaiu(this.data, {super.key, required this.onMudar});
  final DateTime data;
  final ValueChanged<DateTime> onMudar;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: Text('Caiu em ${DateFormat('dd/MM/yyyy').format(data)}', style: NBText.corpo)),
        TextButton(
          onPressed: () async {
            final hoje = DateTime.now();
            final d = await showDatePicker(context: context, initialDate: data, firstDate: DateTime(hoje.year - 1, hoje.month), lastDate: hoje);
            if (d != null) onMudar(d);
          },
          child: const Text('Mudar o dia'),
        ),
      ]);
}

/// O Pix pode ter entrado sozinho: pergunta antes de somar de novo.
class JaEstaNoExtrato extends StatelessWidget {
  const JaEstaNoExtrato(this.receita, {super.key, this.dinheiro = false, required this.mesma, required this.onEscolher});
  final Map<String, dynamic> receita;
  final bool dinheiro;
  final bool? mesma;
  final ValueChanged<bool> onEscolher;

  @override
  Widget build(BuildContext context) {
    final d = DateTime.parse(receita['data'].toString());
    return Padding(
      padding: const EdgeInsets.only(top: NBSpacing.l),
      child: CartaoNB(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('É este dinheiro aqui?', style: NBText.secao),
          const SizedBox(height: 4),
          Text('O Extrato já tem ${brl(receita['valor'] as num)} em ${DateFormat('dd/MM').format(d)}: ${receita['descricao'] ?? 'Receita'}.', style: NBText.corpo),
          const SizedBox(height: NBSpacing.m),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChipNB(rotulo: 'É este mesmo', selecionado: mesma == true, onTap: () => onEscolher(true)),
            ChipNB(rotulo: 'É outro', selecionado: mesma == false, onTap: () => onEscolher(false)),
          ]),
          if (mesma != null) ...[
            const SizedBox(height: NBSpacing.s),
            Text(mesma! ? 'Só marco no plano. O Extrato já tem este valor.' : dinheiro ? 'Marco no plano e no Extrato. O saldo do banco não muda.' : 'Marco no plano e somo no saldo.', style: NBText.legenda),
          ],
        ]),
      ),
    );
  }
}

/// O que a receita muda, antes de gravar.
class EfeitoReceita extends StatelessWidget {
  const EfeitoReceita(this.l, {super.key, required this.valor, required this.destino, this.prevista, this.outroMes = false, this.dinheiro = false});
  final LimiteMes l;
  final double valor;
  final String destino;
  final Map<String, dynamic>? prevista;
  final bool outroMes, dinheiro;

  @override
  Widget build(BuildContext context) {
    final renda = prevista != null && (prevista!['tipo'] ?? 'dinheiro') == 'dinheiro', falta = l.saiDaReservaAteOSalario;
    return Padding(
      padding: const EdgeInsets.only(top: NBSpacing.l),
      child: destino == 'reserva'
          ? outroMes
              ? Text('Fica guardado na reserva. Não soma no saldo do mês.', style: NBText.corpo)
              : PreviaImpacto(
                  titulo: 'Efeito desta receita',
                  linhas: [(rotulo: 'Guardado na reserva neste mês', agora: l.guardadoNaReserva, depois: l.guardadoNaReserva + valor)],
                  nota: 'Não muda o limite do mês. Ajuda a repor o que saiu da reserva.',
                )
          : renda
              ? Text(dinheiro ? 'O plano já contava com esta renda. Em dinheiro, ela não soma no saldo do banco.' : 'O plano já contava com esta renda. Agora ela também soma no saldo.', style: NBText.corpo)
              : outroMes
                  ? Text(dinheiro ? 'Entra no plano e não soma no saldo do banco.' : 'Entra no plano e soma no saldo.', style: NBText.corpo)
                  : PreviaImpacto(
                      saldoFica: dinheiro,
                      titulo: 'Efeito desta receita',
                      linhas: [(rotulo: 'Vai sair da reserva até o salário', agora: falta, depois: valor < falta ? falta - valor : 0)],
                      nota: 'Entra no caixa do mês: ajuda a pagar as contas e reduz o que sai da reserva.',
                    ),
    );
  }
}
