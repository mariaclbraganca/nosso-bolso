import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/cuidar/exercicio/passeio.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/passeio_provider.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../mural/fotos_passeio_tela.dart';
import '../pecas/tela_simples.dart';
import 'passeio_caminho.dart';
import 'ultrax_fala.dart';

/// O mês de passeios da própria pessoa. Sem comparar com ninguém.
class PasseiosDoMes extends ConsumerWidget {
  const PasseiosDoMes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(meuTreinoProvider);
    if (m == null) return const TelaSimples('Meus passeios do mês', filhos: []);
    final conferida = DateTime.tryParse('${m.cuidar.secao('exercicios')['bike_ok']}'), r = ResumoPasseios(m.treinos, m.agora, conferida: conferida), n = r.doMes.length;
    return TelaSimples('Meus passeios do mês', filhos: [
      FalaUltrax(n == 0 ? 'Nenhum passeio neste mês ainda. Quando quiser, eu vou junto.' : 'Você saiu ${n == 1 ? 'uma vez' : '$n vezes'}. Cada uma contou.'),
      if (n > 0)
        CartaoCuidar(filhos: [
          Text('$n ${n == 1 ? 'passeio' : 'passeios'}', style: NBText.saldo),
          Text('${tempoDito(r.minutos)} de movimento', style: grande),
          const SizedBox(height: 8),
          Text('O mais longo foi de ${tempoDito(r.maior)}.${r.lugar.isEmpty ? '' : ' O lugar que você mais foi: ${r.lugar}.'}', style: NBText.corpo),
        ]),
      if (r.conferirBike)
        CartaoCuidar(titulo: 'Cuidar da bicicleta', cor: NBColors.ambarClaro, filhos: [
          Text('Você já pedalou ${r.pedaladas} vezes. Confira pneus, freios e corrente.', style: NBText.corpo),
          BotaoLargo('Conferi', onTap: () {
            final c = ref.read(cuidarProvider.notifier);
            c.guardarSecao('exercicios', {'bike_ok': chaveDia(m.agora)});
            avisar('Anotado. Lembro de novo daqui a $ridesPorConferencia pedaladas.', desfazer: () => c.guardarSecao('exercicios', {'bike_ok': conferida == null ? null : chaveDia(conferida)}));
          }),
        ]),
      CartaoCaminho(bike: r.doMes.lastOrNull?.pratica == 'bicicleta', titulo: 'O último caminho'),
      if (n > 0)
        CartaoCuidar(titulo: 'Um por um', filhos: [
          for (final (i, t) in r.doMes.reversed.indexed)
            Linha('${DateFormat('dd/MM').format(t.dia)}  ${t.titulo}, ${tempoDito(t.minutos)}',
                texto: [if (t.json['de'] != null) 'Em família, com ${t.json['de']}', if (t.json['quem'] == true) 'Em família', if ('${t.json['lugar'] ?? ''}'.isNotEmpty) '${t.json['lugar']}'].join('. '),
                traco: i > 0,
                fim: t.json['de'] == null
                    ? null
                    : TextButton(onPressed: () => avisar('Tirei do seu dia.', desfazer: PasseioFamilia.naoFui(ref, t.dia, '${t.json['id']}')), child: const Text('Não fui'))),
        ]),
      Atalho('camera', 'Fotos dos passeios', 'Neste celular ou no seu Google Drive', onTap: () => abrirTela(context, const FotosPasseioTela())),
      const Nota('A família vê só a soma da semana de todos, sem dizer quem. Não mostro calorias nem comparo pessoas.'),
    ]);
  }
}
