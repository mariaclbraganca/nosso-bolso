import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/afazeres_provider.dart';
import '../../core/providers/ajudas_provider.dart';
import '../../core/services/voz_raposa.dart';
import '../../ui/theme/nb_theme.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../sheets/comum.dart' show avisar;
import 'calendario_aba.dart';
import 'cores.dart';
import 'lista_aba.dart';
import 'opcoes_tela.dart';
import 'pecas_afazeres.dart';
import 'vespera_tela.dart';

final abaCalendarioProvider = StateProvider<bool>((_) => false);
const _rota = 'afazeres';

/// Abre a lista ou o calendário; se a tela já está aberta, volta para ela.
void abrirAfazeres(BuildContext context, {bool calendario = false}) {
  ProviderScope.containerOf(context, listen: false).read(abaCalendarioProvider.notifier).state = calendario;
  final n = Navigator.of(context);
  if (_AfazeresTelaState.abertas > 0) return n.popUntil((r) => r.settings.name == _rota || r.isFirst);
  n.push(MaterialPageRoute<void>(settings: const RouteSettings(name: _rota), builder: (_) => const AfazeresTela()));
}

class AfazeresTela extends ConsumerStatefulWidget {
  const AfazeresTela({super.key});

  @override
  ConsumerState<AfazeresTela> createState() => _AfazeresTelaState();
}

class _AfazeresTelaState extends ConsumerState<AfazeresTela> {
  static var abertas = 0;
  late final VozRaposa _voz = ref.read(vozRaposaProvider);
  var _explica = false;

  @override
  void initState() {
    super.initState();
    abertas++;
    _voz;
  }

  @override
  void dispose() {
    abertas--;
    _voz.calar();
    super.dispose();
  }

  void _aba(bool cal) {
    _voz.calar();
    setState(() => _explica = false);
    ref.read(abaCalendarioProvider.notifier).state = cal;
  }

  Future<void> _ouvir(String t) async {
    if (!await _voz.dizer(t) && mounted) avisar('Este celular não conseguiu falar. O texto continua na tela.');
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(afazeresProvider), a = estado.valueOrNull, hoje = ref.watch(hojeProvider), cal = ref.watch(abaCalendarioProvider), voz = ref.watch(ajudasProvider.select((x) => x.voz));
    final (curta, longa) = a == null ? ('', '') : cal ? falaDoCalendario(a, hoje) : falaDaLista(a, hoje);
    final fala = _explica ? longa : curta;
    return ComMinhaCor(
      child: TelaSimples('Afazeres', fim: BotaoCores(onTap: () => abrirTela(context, const CoresTela())), filhos: [
        LadoALado([
          Opcao('Lista', marcada: !cal, onTap: () => _aba(false)),
          Opcao('Calendário', marcada: cal, onTap: () => _aba(true)),
        ]),
        if (a == null)
          if (estado.hasError)
            CartaoCuidar(filhos: [
              Text('Não consegui abrir os seus afazeres agora. Confira a internet.', style: NBText.corpo),
              BotaoLargo('Tentar de novo', tipo: TipoBotao.principal, onTap: () => ref.invalidate(afazeresProvider)),
            ])
          else
            const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else ...[
          if (cal) CalendarioAba(a, hoje, fala: fala) else ListaAba(a, hoje, fala: fala),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
              if (voz) PilulaFala('Ouvir', icone: 'som', onTap: () => _ouvir(fala)),
              PilulaFala(_explica ? 'Voltar ao resumo' : 'Explicar melhor', onTap: () {
                _voz.calar();
                setState(() => _explica = !_explica);
              }),
            ]),
          ),
          if (cal) LinkCuidar('Ver o que deixei pra lá', onTap: () => abrirColorida(context, const PraLaTela())) else LinkCuidar('Aviso da noite', onTap: () => abrirColorida(context, const AvisoDaNoite())),
        ],
      ]),
    );
  }
}

class BotaoCores extends StatelessWidget {
  const BotaoCores({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        icon: Container(width: 20, height: 20, decoration: BoxDecoration(shape: BoxShape.circle, color: Paleta.de(context).forte)),
        label: Text('Cores', style: TextStyle(color: Paleta.de(context).forte)),
      );
}
