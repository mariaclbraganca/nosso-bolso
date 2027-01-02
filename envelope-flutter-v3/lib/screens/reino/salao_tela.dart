import 'package:flutter/material.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/familia/cartao_familia.dart';
import '../familia/da_casa.dart';
import '../reuniao/inicio_reuniao.dart';

/// Salão Encantado: o que é da casa toda. Junta os cartões que já existiam
/// na primeira tela: como cada um está, a reunião de domingo e a família.
class SalaoTela extends StatelessWidget {
  const SalaoTela({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Salão Encantado')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 12, NBSpacing.margemTela, 24),
            children: const [
              DaCasaAgora(),
              SizedBox(height: NBSpacing.m),
              CartaoReuniao(),
              SizedBox(height: NBSpacing.m),
              CartaoFamilia(),
            ],
          ),
        ),
      );
}
