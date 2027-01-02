part of 'escolha_modulo_screen.dart';

/// Uma palavra sobre o treino de hoje, para a lista e para a placa do castelo.
String resumoDoTreino(MeuTreino? m) => _resumoTreino(m);

String _resumoTreino(MeuTreino? m) => m == null
    ? '—'
    : !m.perfil.conversou
        ? 'vamos nos conhecer?'
        : m.deHoje.isNotEmpty
            ? 'feito'
            : m.hojeNao
                ? 'descanso'
                : m.perfil.alerta
                    ? 'respiração'
                    : switch (m.dia.tipo) { 'forca' => 'força', 'respirar' => 'respirar', _ => 'yoga' };

class _CartaoModulo extends StatelessWidget {
  const _CartaoModulo({
    required this.titulo,
    required this.icone,
    required this.cor,
    required this.fundo,
    required this.linhas,
    required this.onTap,
  });
  final String titulo;
  final IconData icone;
  final Color cor;
  final Color fundo;
  final List<(String, String)> linhas;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Abrir $titulo',
        child: CartaoNB(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(10)),
                  child: Icon(icone, color: cor, size: 22),
                ),
                const SizedBox(width: NBSpacing.m),
                Expanded(child: Text(titulo, style: NBText.rotulo.copyWith(fontSize: 17))),
                Icon(Icons.chevron_right_rounded, color: cor),
              ]),
              const SizedBox(height: NBSpacing.s),
              for (final (r, v) in linhas)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(children: [
                    Expanded(child: Text(r, style: NBText.corpo.copyWith(fontSize: 14, color: NBColors.tintaSuave))),
                    const SizedBox(width: 8),
                    Text(v, style: NBText.corpo.copyWith(fontSize: 14, fontWeight: FontWeight.w700)),
                  ]),
                ),
            ],
          ),
        ),
      );
}
