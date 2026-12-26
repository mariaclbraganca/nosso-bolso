import 'package:flutter/material.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../ui/components/nb_components.dart' show abrirSheet;
import '../../../ui/theme/nb_theme.dart';
import 'icone.dart';

/// Folha que sobe de baixo: título, conteúdo e botões, com rolagem.
Future<T?> abrirFolha<T>(BuildContext context, String titulo, List<Widget> Function(BuildContext context, StateSetter mudar) filhos) =>
    abrirSheet<T>(
      context,
      StatefulBuilder(
        builder: (c, mudar) => SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Text(titulo, style: NBText.secao.copyWith(fontSize: 21, height: 1.25)),
              const SizedBox(height: 8),
              ...filhos(c, mudar),
            ]),
          ),
        ),
      ),
    );

/// Frase de correção dentro da folha.
class ErroFolha extends StatelessWidget {
  const ErroFolha(this.texto, {super.key});
  final String? texto;

  @override
  Widget build(BuildContext context) => texto == null
      ? const SizedBox.shrink()
      : Semantics(
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(texto!, style: NBText.corpo.copyWith(color: NBColors.estouro, fontWeight: FontWeight.w700)),
          ),
        );
}

/// "Última refeição às  [20:00]": o toque abre o relógio de 24 horas.
class CampoHora extends StatelessWidget {
  const CampoHora({super.key, required this.rotulo, required this.hora, required this.onMudou, this.apoio});
  final String rotulo;
  final String? apoio;
  final DateTime? hora;
  final ValueChanged<TimeOfDay> onMudou;

  Future<void> _escolher(BuildContext context) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(hora ?? DateTime.now()),
      builder: (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: w!),
      helpText: rotulo,
      cancelText: 'Voltar',
      confirmText: 'Pronto',
      hourLabelText: 'Hora',
      minuteLabelText: 'Minuto',
    );
    if (t != null) onMudou(t);
  }

  @override
  Widget build(BuildContext context) => LinhaCampo(
        rotulo: rotulo,
        apoio: apoio,
        campo: Semantics(
          button: true,
          label: '$rotulo ${hora == null ? 'sem horário' : horaTexto(hora!)}. Mudar',
          excludeSemantics: true,
          child: OutlinedButton(
            onPressed: () => _escolher(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(112, 52),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              side: const BorderSide(color: NBColors.tintaSuave, width: 1.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(hora == null ? '--:--' : horaTexto(hora!), style: NBText.secao),
              const SizedBox(width: 8),
              const Icone('lapis', tamanho: 18, cor: NBColors.verde),
            ]),
          ),
        ),
      );
}

class LinhaCampo extends StatelessWidget {
  const LinhaCampo({super.key, required this.rotulo, required this.campo, this.apoio});
  final String rotulo;
  final String? apoio;
  final Widget campo;

  @override
  Widget build(BuildContext context) {
    final nome = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(rotulo, style: NBText.rotulo.copyWith(fontSize: 15, height: 1.3)),
      if (apoio != null) Text(apoio!, style: NBText.legenda.copyWith(fontSize: 14)),
    ]);
    // Letra grande em celular pequeno: o campo desce para a linha de baixo.
    final embaixo = MediaQuery.textScalerOf(context).scale(1) > 1.3 && MediaQuery.sizeOf(context).width < 400;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: embaixo
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [nome, const SizedBox(height: 6), campo])
          : Row(children: [Expanded(child: nome), const SizedBox(width: 12), campo]),
    );
  }
}
