part of 'unicorn.dart';

class _PainelTime extends StatelessWidget {
  const _PainelTime({required this.momento, required this.onFechar});
  final TeamMoment momento;
  final VoidCallback onFechar;

  static const _humor = {
    UnicornType.astrix: UnicornMood.celebrate,
    UnicornType.sweet: UnicornMood.love,
    UnicornType.happy: UnicornMood.focus,
    UnicornType.geronimo: UnicornMood.chaos,
  };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onFechar,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
        decoration: BoxDecoration(
          color: NBColors.cartao,
          borderRadius: BorderRadius.circular(NBRadius.destaque),
          border: Border.all(color: NBColors.linha),
          boxShadow: const [BoxShadow(color: Color(0x1F1A2420), blurRadius: 24, offset: Offset(0, 8))],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final t in _humor.keys)
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if ((momento.messages[t] ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          momento.messages[t]!,
                          textAlign: TextAlign.center,
                          style: NBText.legenda.copyWith(color: NBColors.tinta, fontSize: 11),
                        ),
                      ),
                    UnicornWidget(type: t, mood: _humor[t]!, size: 54),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Estado vazio: unicórnio grande (≥160) + título + apoio + ação opcional.
class UnicornVazio extends StatelessWidget {
  const UnicornVazio({
    super.key,
    this.type = UnicornType.astrix,
    required this.titulo,
    this.texto = '',
    this.acao,
    this.rotuloAcao,
  });

  final UnicornType type;
  final String titulo;
  final String texto;
  final VoidCallback? acao;
  final String? rotuloAcao;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(NBSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UnicornWidget(type: type, size: 160, mood: UnicornMood.wave),
            const SizedBox(height: NBSpacing.l),
            Text(titulo, style: NBText.secao, textAlign: TextAlign.center),
            if (texto.isNotEmpty) ...[
              const SizedBox(height: NBSpacing.s),
              Text(texto, style: NBText.corpo.copyWith(color: NBColors.tintaSuave), textAlign: TextAlign.center),
            ],
            if (acao != null && rotuloAcao != null) ...[
              const SizedBox(height: NBSpacing.xl),
              FilledButton(
                onPressed: acao,
                style: FilledButton.styleFrom(minimumSize: const Size(200, 50)),
                child: Text(rotuloAcao!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Substitui spinners. Happy fica em foco enquanto algo carrega.
class UnicornCarregando extends StatelessWidget {
  const UnicornCarregando({super.key, this.texto, this.type = UnicornType.happy, this.tamanho = 96});
  final String? texto;
  final UnicornType type;
  final double tamanho;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UnicornWidget(type: type, size: tamanho, mood: UnicornMood.thinking),
          const SizedBox(height: NBSpacing.m),
          Text(texto ?? 'Carregando…', style: NBText.legenda),
        ],
      ),
    );
  }
}

/// Erro com Geronimo (alertas) e botão de tentar de novo.
class UnicornErro extends StatelessWidget {
  const UnicornErro({super.key, required this.mensagem, this.onTentar});
  final String mensagem;
  final VoidCallback? onTentar;

  @override
  Widget build(BuildContext context) {
    return UnicornVazio(
      type: UnicornType.geronimo,
      titulo: 'Algo deu errado',
      texto: mensagem,
      acao: onTentar,
      rotuloAcao: onTentar == null ? null : 'Tentar de novo',
    );
  }
}

/// Tela de celebração com partículas (Sweet comemora).
class UnicornCelebracao extends StatelessWidget {
  const UnicornCelebracao({
    super.key,
    required this.titulo,
    required this.texto,
    required this.onContinuar,
    this.type = UnicornType.sweet,
  });

  final String titulo;
  final String texto;
  final VoidCallback onContinuar;
  final UnicornType type;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: NBColors.papel,
      child: Stack(
        children: [
          Positioned.fill(child: IgnorePointer(child: FullScreenParticles(type: particleTypeForUnicorn(type)))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(NBSpacing.x3),
              child: Column(
                children: [
                  const Spacer(),
                  UnicornWidget(type: type, size: 180, mood: UnicornMood.celebrate),
                  const SizedBox(height: NBSpacing.xxl),
                  Text(titulo, style: NBText.tituloTela, textAlign: TextAlign.center),
                  const SizedBox(height: NBSpacing.m),
                  Text(texto, style: NBText.corpo.copyWith(color: NBColors.tintaSuave), textAlign: TextAlign.center),
                  const Spacer(),
                  FilledButton(onPressed: onContinuar, child: const Text('Continuar')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
