import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/contas_proximas.dart' show venceEm;
import '../../core/plano/plano_mes.dart';
import '../../core/providers/seu_dia_provider.dart' show contasDoMesTodasProvider;
import '../../core/services/avisos_viver_service.dart';
import '../../core/services/mascote_aviso.dart';
import '../../core/viver/contas_em_fila.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'sheet_pagamento_conta.dart';

/// Uma conta por vez, da mais urgente para a que pode esperar.
class ContaPorVez extends ConsumerStatefulWidget {
  const ContaPorVez({super.key});

  @override
  ConsumerState<ContaPorVez> createState() => _ContaPorVezState();
}

class _ContaPorVezState extends ConsumerState<ContaPorVez> {
  final _depois = <String>{};

  void _lembrar(Map<String, dynamic> c, int dias) {
    final agora = DateTime.now(), k = chaveNaFila(c), aviso = AvisosViver.contaNoDia(k);
    // Conta fixa já tem o aviso do aplicativo no dia do vencimento.
    final jaAvisa = c['origem'] == 'fixo' && dias > 0;
    final hora = dias > 0 ? DateTime(agora.year, agora.month, agora.day + dias, 9) : agora.hour < 18 ? DateTime(agora.year, agora.month, agora.day, 18) : DateTime(agora.year, agora.month, agora.day + 1, 9);
    if (!jaAvisa) AvisosViver.marcar(aviso, Mascote.geronimo, hora, dias < 0 ? 'Conta em aberto' : 'Conta que vence hoje', '${c['nome'] ?? 'Uma conta'} ainda não foi marcada como paga.', abre: 'contas', discreto: true);
    setState(() => _depois.add(k));
    avisar(
        dias > 0
            ? 'Vou lembrar no dia do vencimento.'
            : hora.hour == 18
                ? 'Vou lembrar hoje, às 18h.'
                : 'Vou lembrar amanhã, às 9h.', desfazer: () {
      if (!jaAvisa) AvisosViver.desmarcar(aviso);
      if (mounted) setState(() => _depois.remove(k));
    });
  }

  @override
  Widget build(BuildContext context) {
    final hoje = DateTime.now(), todas = contasEmFila(ref.watch(contasDoMesTodasProvider), hoje);
    final fila = [for (final c in todas) if (!_depois.contains(chaveNaFila(c))) c];
    if (fila.isEmpty) {
      return TelaSimples('Pagar uma conta', filhos: [
        GuiaFala(UnicornType.geronimo, todas.isEmpty ? 'Nenhuma conta esperando. Pode ficar tranquilo com as contas.' : 'Já olhamos todas. As que ficaram para depois, eu lembro.', humor: UnicornMood.celebrate),
        BotaoLargo('Fechar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(context)),
      ]);
    }
    final c = fila.first, dias = diasAte(venceEm(c, hoje), hoje), iguais = fila.where((x) => (diasAte(venceEm(x, hoje), hoje) ?? 99) <= 0).length;
    final falta = ((c['valor'] as num?)?.toDouble() ?? 0) - CaixaDoMes.pagoDe(c), depois = fila.length - 1;
    return TelaSimples('Pagar uma conta', filhos: [
      GuiaFala(
          UnicornType.geronimo,
          dias == null
              ? 'Esta não tem dia marcado. Pague quando der.'
              : dias < 0
                  ? 'Comece por esta. Ela já venceu.'
                  : dias == 0
                      ? (iguais == 1 ? 'Comece por esta. É a única que vence hoje.' : 'Comece por esta. São $iguais contas para agora.')
                      : 'Esta não tem pressa. Pode deixar para o dia.',
          humor: (dias ?? 1) <= 0 ? UnicornMood.focus : UnicornMood.wave,
          mais: 'Mostro uma conta por vez, começando pela que vence primeiro. Já pagou? Toque em “Já paguei”. Tem o comprovante? Mande a foto e eu preencho para você.'),
      CartaoCuidar(titulo: '${c['nome'] ?? 'Conta'}', cor: (dias ?? 1) <= 0 ? NBColors.ambarClaro : NBColors.cartao, filhos: [
        Text(brl(falta), style: NBText.saldo.copyWith(fontSize: 36)),
        Text(quandoVence(dias), style: NBText.corpo),
        BotaoLargo('Já paguei', tipo: TipoBotao.principal, onTap: () => abrirPagamentoConta(context, ref, c)),
        BotaoLargo('Enviar foto do comprovante', onTap: () => lerComprovante(context, ref, [c], fixa: c)),
        LinkCuidar((dias ?? 1) > 0 ? 'Lembrar no dia' : 'Lembrar mais tarde', onTap: () => _lembrar(c, dias ?? 1)),
      ]),
      Nota(depois == 0 ? 'É a última.' : depois == 1 ? 'Depois falta mais 1 conta.' : 'Depois faltam mais $depois contas.', meio: true),
    ]);
  }
}
