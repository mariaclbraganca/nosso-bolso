import 'package:flutter/widgets.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../navegacao.dart';
import 'entendi_plano.dart';
import 'folha_plano.dart';
import 'inicio_plano.dart';
import 'meu_plano.dart';
import 'pergunta_plano.dart';
import 'trocar_plano.dart';

/// As telas da entrevista e do plano alimentar.
Widget telaDoPlano(TelaComida t, MeuPlano m, String? linha) => switch (t) {
      TelaComida.planoSei => SeiPlano(m),
      TelaComida.planoLista => const ListaPerguntasPlano(),
      TelaComida.planoPergunta => PerguntaDoPlano(m),
      TelaComida.plano => m.comecou ? TelaMeuPlano(m) : InicioPlano(m),
      TelaComida.planoTroca => TrocarNoPlano(m, m.dia.linha(linha ?? '')!),
      TelaComida.planoTrocas => ListaDeTrocas(m),
      TelaComida.planoEntendi => EntendiPlano(m),
      TelaComida.planoFolha => FolhaDaConsulta(m),
      _ => InicioPlano(m),
    };
