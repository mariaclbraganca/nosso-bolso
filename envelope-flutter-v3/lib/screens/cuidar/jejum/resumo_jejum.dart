import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/cuidar/jejum_regras.dart';
import '../../../core/providers/jejum_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/pecas.dart';
import 'folhas_dia.dart' show grade3;
import 'folhas_jejum.dart';
import 'navegacao.dart';

/// O fim do jejum: conferir horários, dizer como está e guardar.
class ResumoJejum extends ConsumerStatefulWidget {
  const ResumoJejum(this.j, this.e, {super.key});
  final MeuJejum j;
  final Encerramento e;

  @override
  ConsumerState<ResumoJejum> createState() => _ResumoJejumState();
}

class _ResumoJejumState extends ConsumerState<ResumoJejum> {
  var _guardando = false;

  void _mudar({DateTime? inicio, DateTime? fim, String? como}) {
    final e = widget.e;
    ref.read(encerramentoProvider.notifier).state = (inicio: inicio ?? e.inicio, fim: fim ?? e.fim, como: como ?? e.como);
  }

  Future<void> _guardar() async {
    setState(() => _guardando = true);
    final navegar = ref.read(telaJejumProvider.notifier);
    if (await guardarEncerramento(ref, widget.j.ativo!, widget.e.inicio, widget.e.fim, widget.e.como)) {
      navegar.state = TelaJejum.hoje;
    } else if (mounted) {
      setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.e, a = widget.j.ativo!, agora = DateTime.now(), durou = e.fim.difference(e.inicio);
    final chegou = durou.inMinutes >= (a.meta ?? 0) * 60;
    final erro = conferirFim(e.inicio, e.fim, passouReal: agora.difference(a.inicio));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        BotaoRedondo('volta', dica: 'Voltar para o jejum', onTap: () => ref.irJejum(TelaJejum.jejum)),
        BotaoRedondo('lixo', dica: 'Descartar este jejum', onTap: () => descartarJejum(context, ref)),
      ]),
      const SizedBox(height: 12),
      Text(chegou ? 'Você chegou onde queria!' : 'Muito bem!',
          textAlign: TextAlign.center, style: NBText.tituloTela.copyWith(fontSize: 26)),
      Text(chegou ? 'Agora é hora de comer com calma.' : 'Toda hora cuidada conta.', textAlign: TextAlign.center, style: NBText.corpo),
      const SizedBox(height: 16),
      CartaoCuidar(filhos: [
        Text('Você jejuou por', textAlign: TextAlign.center, style: NBText.legenda.copyWith(fontSize: 14)),
        FittedBox(fit: BoxFit.scaleDown, child: Text(relogio(durou), style: NBText.saldo.copyWith(height: 1.3))),
        CampoHora(
          rotulo: 'Início',
          apoio: quando(e.inicio, agora),
          hora: e.inicio,
          onMudou: (t) => _mudar(inicio: ultimaVez(t.hour, t.minute, e.fim.subtract(const Duration(minutes: 1)))),
        ),
        CampoHora(
          rotulo: 'Fim',
          apoio: quando(e.fim, agora),
          hora: e.fim,
          onMudou: (t) => _mudar(fim: ultimaVez(t.hour, t.minute, DateTime.now())),
        ),
        ErroFolha(erro),
      ]),
      CartaoCuidar(titulo: 'Como você está?', filhos: [
        grade3([
          for (final (k, nome) in const [('bem', 'Com energia'), ('ok', 'Normal'), ('fraco', 'Sem forças')])
            Opcao(nome, marcada: e.como == k, onTap: () => _mudar(como: k)),
        ]),
      ]),
      Row(children: [
        Expanded(child: BotaoLargo('Continuar', onTap: () => ref.irJejum(TelaJejum.jejum))),
        const SizedBox(width: 10),
        Expanded(child: BotaoLargo('Guardar', tipo: TipoBotao.principal, onTap: erro != null || _guardando ? null : _guardar)),
      ]),
    ]);
  }
}
