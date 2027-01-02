part of 'nb_components.dart';

/// Topo de bottom sheet: título grande + apoio opcional.
class TopoSheet extends StatelessWidget {
  const TopoSheet({super.key, required this.titulo, this.subtitulo});
  final String titulo;
  final String? subtitulo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: NBText.tituloTela.copyWith(fontSize: 24)),
        if (subtitulo != null) ...[
          const SizedBox(height: 4),
          Text(subtitulo!, style: NBText.corpo.copyWith(color: NBColors.tintaSuave, fontSize: 14)),
        ],
      ],
    );
  }
}
