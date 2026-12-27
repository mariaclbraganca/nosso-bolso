part of 'config_screen.dart';

/// Seções da central. Cada funcionalidade nova entra aqui.
List<SecaoConfig> secoesConfig(BuildContext context, WidgetRef ref) {
  void abrir(Widget tela) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
  final admin = ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['role'] == 'admin';
  return [
    SecaoConfig('Conta e família', [
      ItemConfig(
        icone: Icons.family_restroom_rounded,
        titulo: 'Perfil e família',
        subtitulo: 'Seu nome, membros e código de convite',
        abrir: () => abrir(const PerfilFamiliaScreen()),
      ),
      ItemConfig(
        icone: Icons.accessibility_new_rounded,
        titulo: 'Minhas ajudas',
        subtitulo: 'Letra, voz, personagens e perguntas por vez',
        abrir: () => abrir(const AjudasTela()),
      ),
    ]),
    SecaoConfig('Notificações', [
      ItemConfig(
        icone: Icons.notifications_active_outlined,
        titulo: 'Notificações e captura',
        subtitulo: 'Leitor do Nubank e iFood, lembretes e alarmes',
        abrir: () => abrir(const NotificacoesScreen()),
      ),
    ]),
    SecaoConfig('Inteligência', [
      ItemConfig(
        icone: Icons.auto_awesome_outlined,
        titulo: 'Inteligência artificial',
        subtitulo: 'Chaves do Gemini usadas pelo app',
        abrir: () => abrir(const IaConfigScreen()),
      ),
    ]),
    if (admin)
      SecaoConfig('Segurança', [
        ItemConfig(
          icone: Icons.lock_outline_rounded,
          titulo: 'PIN do Patrimônio',
          subtitulo: 'Criar, trocar ou remover',
          abrir: () => abrir(const PinConfigScreen()),
        ),
      ]),
  ];
}

class _LinhaConfig extends StatelessWidget {
  const _LinhaConfig({required this.item});
  final ItemConfig item;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: item.abrir,
      leading: Icon(item.icone, color: NBColors.verde),
      title: Text(item.titulo, style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
      subtitle: item.subtitulo == null ? null : Text(item.subtitulo!, style: NBText.legenda),
      trailing: const Icon(Icons.chevron_right_rounded, color: NBColors.tintaSuave),
      minVerticalPadding: 12,
    );
  }
}

/// Patrimônio e reserva (com o PIN) e as metas de economia, aberto pelo Mais.
class PatrimonioScreen extends StatefulWidget {
  const PatrimonioScreen({super.key});

  @override
  State<PatrimonioScreen> createState() => _PatrimonioScreenState();
}

class _PatrimonioScreenState extends State<PatrimonioScreen> {
  var _metas = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Patrimônio e reserva')),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: NBSpacing.margemTela, vertical: 8),
            child: Segmentado<bool>(
              opcoes: const {false: 'Patrimônio', true: 'Metas'},
              valor: _metas,
              onChanged: (v) => setState(() => _metas = v),
            ),
          ),
          Expanded(child: _metas ? const MetasTab() : const PatrimonioTab()),
        ]),
      );
}
