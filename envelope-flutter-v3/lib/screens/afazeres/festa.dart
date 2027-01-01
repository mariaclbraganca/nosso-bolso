import 'package:flutter/material.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import 'afazeres_tela.dart';
import 'cores.dart';

/// Sweet comemora um marco da sequência. O que foi conquistado não se perde.
Future<void> mostrarFesta(BuildContext context, int dias) => showDialog<void>(
      context: context,
      builder: (c) => ComMinhaCor(
        child: Dialog(
          backgroundColor: NBColors.cartao,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const ExcludeSemantics(child: UnicornWidget(type: UnicornType.sweet, mood: UnicornMood.celebrate, size: 130)),
              Builder(builder: (c) => Text('$dias dias!', style: NBText.saldo.copyWith(fontSize: 38, color: Paleta.de(c).funda))),
              const SizedBox(height: 6),
              Text('Você fez pelo menos uma coisa em $dias dias. Esta conquista é sua e não se perde.', textAlign: TextAlign.center, style: NBText.corpo),
              BotaoLargo('Continuar', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
              LinkCuidar('Ver no calendário', onTap: () {
                Navigator.pop(c);
                abrirAfazeres(context, calendario: true);
              }),
            ]),
          ),
        ),
      ),
    );
