import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/cuidar_provider.dart';
import '../../core/providers/guia_provider.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'ajustes_guia.dart';
import 'estudos_guia.dart';
import 'servicos/montar_servicos.dart';

/// Três perguntas e o guia está pronto. Sair no meio não perde nada.
class MontarGuia extends ConsumerStatefulWidget {
  const MontarGuia({super.key});

  @override
  ConsumerState<MontarGuia> createState() => _MontarGuiaState();
}

class _MontarGuiaState extends ConsumerState<MontarGuia> {
  int _n = 0;
  var _servicos = false;

  @override
  Widget build(BuildContext context) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina'));
    if (_servicos) return MontarServicos(onVoltar: () => setState(() => _servicos = false));
    return TelaSimples('Montar o meu guia', passo: (_n + 1, 3), onVoltar: _n == 0 ? null : () => setState(() => _n--), filhos: [
      ...switch (_n) {
        0 => [
            const GuiaFala(UnicornType.sweet, 'Eu vou dizer uma coisa por vez, na hora certa. Você não precisa lembrar.', humor: UnicornMood.love),
            Text('Como são os seus dias de semana?', style: grande),
            const SizedBox(height: 10),
            for (final (fora, t, s) in const [(true, 'Trabalho fora', 'E volto para almoçar em casa'), (false, 'Fico mais em casa', 'Estudo, trabalho ou cuido da casa')])
              Resposta(t, texto: s, marcada: r.m.containsKey('fora') && !r.servicos && r.fora == fora, onTap: () {
                ref.guardarRotina({'fora': fora, 'servicos': false});
                setState(() => _n = 1);
              }),
            Resposta('Cada dia é diferente', texto: 'Serviços que chamam na hora, vendas e aula', marcada: r.servicos, onTap: () {
              ref.guardarRotina({'fora': false, 'servicos': true});
              setState(() => _servicos = true);
            }),
          ],
        1 => [
            const GuiaFala(UnicornType.sweet, 'Toque na hora para mudar. Pode ser mais ou menos.'),
            HorariosGuia(r),
            BotaoLargo('Continuar: estudos', tipo: TipoBotao.principal, onTap: () => setState(() => _n = 2)),
          ],
        _ => [
            const GuiaFala(UnicornType.happy, 'Quer estudar? Eu cuido da hora e guardo onde você parou.'),
            EscolherEstudos(r),
            BotaoLargo('Terminar e ligar o guia', tipo: TipoBotao.principal, onTap: () {
              ref.guardarRotina({'pronta': true, 'avisos': true});
              avisar('Pronto. Eu aviso na hora de cada coisa.');
            }),
          ],
      },
      if (_n == 0) Text('O seu guia fica só na sua conta.', style: apoio),
    ]);
  }
}
