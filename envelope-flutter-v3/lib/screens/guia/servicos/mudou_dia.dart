import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/guia_provider.dart';
import '../../../core/providers/recados_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/pecas/folha.dart' show CampoHora;
import '../../cuidar/pecas/tela_simples.dart';
import '../../sheets/comum.dart' show avisar;
import 'passo_servicos.dart';

/// O telefone tocou: a pessoa diz o tipo e a hora, e o dia se arruma.
class MudouDia extends ConsumerStatefulWidget {
  const MudouDia({super.key, this.quando = false});

  /// O tipo já foi escolhido; falta a hora.
  final bool quando;

  @override
  ConsumerState<MudouDia> createState() => _MudouDiaState();
}

class _MudouDiaState extends ConsumerState<MudouDia> {
  late var _quando = widget.quando;

  void _hora({int? ini, int? ate}) {
    final d = ref.read(guiaProvider)!.d, a = ini ?? d.comeca;
    var b = ate ?? d.termina;
    if (b <= a && b < 360) b += 1440; // termina depois da meia-noite
    if (b - a < 15) return avisar('O fim precisa ser depois do começo.');
    ref.mudarGuia((x) => x.comServico(x.servico, ini: a, ate: b));
  }

  @override
  Widget build(BuildContext context) {
    final e = ref.watch(guiaProvider);
    if (e == null) return const TelaSimples('O dia mudou', filhos: []);
    if (!_quando) {
      return TelaSimples('O dia mudou', filhos: [
        const GuiaFala(UnicornType.happy, 'Boa! Que serviço é?', mais: 'Você diz o tipo e a hora. Eu tiro o que não cabe mais e deixo comida, água e descanso.'),
        for (final (k, t, s) in tiposDeDia(e.r))
          Resposta(t, texto: s, marcada: e.d.servico == k, onTap: () {
            escolherDia(context, ref, k, fecha: true);
            if (k == 'foto' || k == 'fora') setState(() => _quando = true);
          }),
      ]);
    }
    final d = e.d, turno = turnos.entries.where((t) => t.value.$2 == d.comeca && t.value.$3 == d.termina).map((t) => t.key);
    CampoHora campo(String t, int m, void Function(int) muda) => CampoHora(rotulo: t, hora: DateTime(2000, 1, 1, 0, m % 1440), onMudou: (h) => muda(h.hour * 60 + h.minute));
    return TelaSimples('O dia mudou', onVoltar: widget.quando ? null : () => setState(() => _quando = false), filhos: [
      const GuiaFala(UnicornType.happy, 'Quando é o serviço?', humor: UnicornMood.focus),
      CartaoCuidar(filhos: [
        Fichas({for (final t in turnos.entries) t.key: t.value.$1}, marcadas: turno, onTap: (k) => _hora(ini: turnos[k]!.$2, ate: turnos[k]!.$3)),
        const SizedBox(height: 8),
        campo('Começa', d.comeca, (m) => _hora(ini: m)),
        campo('Termina, mais ou menos', d.termina, (m) => _hora(ate: m)),
      ]),
      OQueMuda(e),
      BotaoLargo('Pronto. Mostrar o meu dia', tipo: TipoBotao.principal, onTap: () => Navigator.of(context).pop()),
    ]);
  }
}

/// O que deixou de caber. Avisar a família é sempre escolha da pessoa.
class OQueMuda extends ConsumerWidget {
  const OQueMuda(this.e, {super.key});
  final EstadoGuia e;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = e.r, d = e.d, semAlmoco = r.cozinha(e.dia, d) && foraNaHoraDeCozinhar(d), semPasseio = r.cachorros && !e.passos.any((p) => p.chave == 'dog2');
    Future<void> manda(String tipo) async {
      if (await tentar(() => ref.mandarRecado(tipo))) avisar('Recado enviado para a casa.');
    }

    final l = [
      if (aulaNoMesmoHorario(r, e.dia, d)) const Linha('A aula é no mesmo horário', texto: 'Escolha com calma. Falta também pesa na nota.', traco: false),
      if (semAlmoco) ...[
        const Linha('Você não vai fazer o almoço hoje', texto: 'Avise a família, para ela se organizar.', traco: false),
        BotaoLargo('Avisar a família sobre o almoço', onTap: () => manda('almoco')),
      ],
      if (semPasseio) ...[
        const Linha('O segundo passeio dos cachorros não cabe', texto: 'Pergunte na família quem pode levar.', traco: false),
        BotaoLargo('Perguntar quem leva os cachorros', onTap: () => manda('cachorros')),
      ],
      if (d.servico == 'foto') const Linha('Entrou no guia', texto: 'Separar o equipamento, copiar as fotos e anotar o que recebeu.', traco: false),
    ];
    return l.isEmpty ? const SizedBox.shrink() : CartaoCuidar(titulo: 'O que muda', cor: NBColors.ambarClaro, filhos: l);
  }
}
