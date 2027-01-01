import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/ajudas_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/campo_grande.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'acoes.dart';
import 'cores.dart';
import 'pecas_afazeres.dart';

/// Abre pelo aviso da noite: anota o dia seguinte e acabou.
class VesperaTela extends ConsumerStatefulWidget {
  const VesperaTela({super.key});

  @override
  ConsumerState<VesperaTela> createState() => _VesperaTelaState();
}

class _VesperaTelaState extends ConsumerState<VesperaTela> {
  late final _texto = TextEditingController()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _fim() {
    Navigator.pop(context);
    avisar('Pronto. Boa noite!');
  }

  @override
  Widget build(BuildContext context) {
    final hoje = ref.watch(hojeProvider), amanha = somaDias(hoje, 1), ja = ref.watch(afazeresProvider).valueOrNull?.doDia(amanha) ?? const <Afazer>[], l = umPorLinha(_texto.text);
    return ComMinhaCor(
      child: TelaSimples('Como vai ser amanhã?', filhos: [
        Text(nomeDoDia(amanha, somaDias(hoje, -5)), style: apoio),
        const GuiaFala(UnicornType.happy, 'Anote agora e tire da cabeça. Amanhã a lista espera você no Início.', mais: 'Escreva um afazer por linha. Não precisa lembrar de tudo: dá para acrescentar amanhã.'),
        CampoGrande(_texto, pergunta: 'O que precisa ser feito amanhã?', exemplo: 'Um por linha.', linhas: 3, foco: false),
        BotaoLargo(l.length > 1 ? 'Guardar ${l.length > maximoPorVez ? maximoPorVez : l.length} afazeres' : 'Guardar', tipo: TipoBotao.principal, onTap: l.isEmpty
            ? null
            : () {
                _texto.clear();
                FocusScope.of(context).unfocus();
                ref.anotarAfazeres(l, dia: amanha);
              }),
        const SizedBox(height: 16),
        GrupoAfazeres('Já está anotado', ja),
        BotaoLargo('Pronto por hoje', onTap: _fim),
        if (ja.isEmpty) LinkCuidar('Amanhã não tenho nada', onTap: _fim),
      ]),
    );
  }
}

/// Mudar a hora do aviso, ou ficar sem ele.
class AvisoDaNoite extends ConsumerWidget {
  const AvisoDaNoite({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(vesperaProvider);
    return TelaSimples('Aviso da noite', filhos: [
      Text('O Happy pergunta como vai ser amanhã. O aviso nunca mostra os seus afazeres.', style: NBText.corpo),
      const SizedBox(height: 12),
      for (final (v, t) in const [(19, 'Às 19 horas'), (20, 'Às 20 horas'), (21, 'Às 21 horas'), (22, 'Às 22 horas'), (0, 'Sem aviso')])
        Resposta(t, marcada: h == v, onTap: () => tentar(() => ref.mudarAjuda('vespera', v))),
      BotaoLargo('Anotar o dia de amanhã agora', onTap: () => abrirTela(context, const VesperaTela())),
    ]);
  }
}
