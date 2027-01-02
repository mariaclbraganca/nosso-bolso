import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/providers/ajudas_provider.dart';
import '../../core/providers/guia_provider.dart' show guiaProvider;
import '../../core/providers/relogio_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/reino/ficha.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../config/ajudas_tela.dart';
import '../config/config_screen.dart';
import '../shell/escolha_modulo_screen.dart';
import '../shell/shell_screen.dart' show Modulo;
import 'vila_arte.dart';
import 'vila_linhas.dart';
import 'vila_mapa.dart';

/// A pessoa escolheu ver em lista (true) ou no mapa (false). Sem escolha, quem
/// usa letra grande começa na lista.
final verEmListaProvider = StateProvider<bool?>((ref) => null);

const _tinta = Color(0xFF2E2A55);

/// A Vila encantada: a primeira tela do app. Um castelo para cada função.
class VilaTela extends ConsumerWidget {
  const VilaTela({super.key, required this.onAbrir, required this.onEscolher});
  final ValueChanged<Ficha> onAbrir;
  final ValueChanged<Modulo> onEscolher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arte = ref.watch(vilaArteProvider), lista = ref.watch(verEmListaProvider) ?? ref.watch(ajudasProvider).letra > 0;
    void verMapa() => ref.read(verEmListaProvider.notifier).state = false;
    // Se o desenho não abrir, a lista de sempre continua funcionando.
    if (lista || arte.hasError) return EscolhaModuloScreen(onEscolher: onEscolher, onVerMapa: arte.hasError ? null : verMapa);
    final a = arte.valueOrNull;
    if (a == null) return const Scaffold(body: UnicornCarregando(texto: 'Abrindo a Vila…'));
    final agora = ref.watch(relogioProvider), nome = ((ref.watch(perfilUsuarioLogadoProvider).valueOrNull?['nome'] as String?) ?? '').split(' ').first;
    final data = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(agora);
    return Scaffold(
      backgroundColor: const Color(0xFF4BA474),
      body: Stack(fit: StackFit.expand, children: [
        VilaMapa(arte: a, periodo: periodoDoDia(agora), linhas: linhasDoReino(ref), onAbrir: onAbrir, folgaEmbaixo: 96),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: IgnorePointer(child: Container(height: 130, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x66141235), Color(0x00141235)])))),
        ),
        SafeArea(
          child: _SomeNaEntrada(
              child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 12),
            child: Column(children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(nome.isEmpty ? 'Olá' : 'Olá, $nome', maxLines: 1, overflow: TextOverflow.ellipsis, style: NBText.tituloTela.copyWith(fontSize: 22, color: Colors.white, shadows: _sombra)),
                    Text('${data[0].toUpperCase()}${data.substring(1)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: NBText.legenda.copyWith(color: Colors.white, fontWeight: FontWeight.w600, shadows: _sombra)),
                  ]),
                ),
                _Pilula('Lista', () => ref.read(verEmListaProvider.notifier).state = true),
                const SizedBox(width: 6),
                _Pilula('Ajudas', () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AjudasTela()))),
                const SizedBox(width: 6),
                Semantics(
                  button: true,
                  label: 'Configurações',
                  child: Material(
                    color: const Color(0xF2FFFFFF),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ConfigScreen())),
                      child: const SizedBox(width: 44, height: 44, child: Icon(Icons.settings_outlined, color: _tinta, size: 22)),
                    ),
                  ),
                ),
              ]),
              const Spacer(),
              _Pergaminho(onAbrir: () => onAbrir(fichasDoReino.firstWhere((f) => f.id == 'guia'))),
            ]),
          )),
        ),
      ]),
    );
  }
}

/// Durante a entrada no castelo, o cabeçalho e o pergaminho saem da frente.
class _SomeNaEntrada extends ConsumerWidget {
  const _SomeNaEntrada({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entrando = ref.watch(entrandoNoCasteloProvider);
    return IgnorePointer(ignoring: entrando, child: AnimatedOpacity(opacity: entrando ? 0 : 1, duration: const Duration(milliseconds: 180), child: child));
  }
}

const _sombra = [Shadow(blurRadius: 6, color: Color(0x99000000), offset: Offset(0, 1))];

class _Pilula extends StatelessWidget {
  const _Pilula(this.rotulo, this.onTap);
  final String rotulo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xF2FFFFFF),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(widthFactor: 1, child: Text(rotulo, style: NBText.rotulo.copyWith(fontSize: 14, fontWeight: FontWeight.w800, color: _tinta))),
            ),
          ),
        ),
      );
}

/// O pergaminho fixo embaixo: o próximo passo do dia, para quem montou o guia.
class _Pergaminho extends ConsumerWidget {
  const _Pergaminho({required this.onAbrir});
  final VoidCallback onAbrir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final g = ref.watch(guiaProvider), pronta = g != null && g.r.pronta, p = pronta ? g.agora : null;
    return Semantics(
      button: true,
      label: pronta ? 'Agora: ${p?.titulo ?? 'o dia acabou'}. Abrir o Meu Dia.' : 'Montar o meu guia do dia.',
      excludeSemantics: true,
      child: Material(
        color: const Color(0xFFFFF9E8),
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE9D7A5), width: 2)),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onAbrir,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(pronta ? 'AGORA' : 'MEU DIA', style: NBText.eyebrow.copyWith(color: const Color(0xFF9A7B35))),
                  Text(pronta ? (p?.titulo ?? 'O dia acabou') : 'Montar o meu guia do dia', maxLines: 2, overflow: TextOverflow.ellipsis, style: NBText.rotulo.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: _tinta)),
                ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: const Color(0xFFE94B8F), borderRadius: BorderRadius.circular(22)),
                child: Text('Abrir o Meu Dia', style: NBText.rotulo.copyWith(fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
