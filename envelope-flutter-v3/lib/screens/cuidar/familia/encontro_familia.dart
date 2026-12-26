import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/plano/falas.dart' show AcaoFala;
import '../../../core/providers/casa_provider.dart';
import '../../../core/providers/comida_provider.dart' show contasDaSemanaProvider;
import '../../../core/providers/treino_provider.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../home/widgets/home_fala_time.dart' show FalaDoTime;
import '../exercicios/navegacao.dart' show TituloTreino;
import '../exercicios/pecas_treino.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import 'cartao_familia.dart' show faltaNaDespensa;

const _acoes = [
  ('Uma refeição por dia juntos, sem celular', 'Alimentação'),
  ('Um movimento em família no sábado', 'Exercícios'),
  ('Conferir juntos as contas da semana', 'Finanças'),
];
const _combinadoDeVoces = 'O combinado de vocês';

/// O encontro da família: seis passos em um celular só e uma ação para a semana.
/// Nada sobre humor, dor ou treino de alguém aparece aqui.
class EncontroFamilia extends ConsumerStatefulWidget {
  const EncontroFamilia(this.f, {super.key});
  final FamiliaCuidando f;

  @override
  ConsumerState<EncontroFamilia> createState() => _EncontroFamiliaState();
}

class _EncontroFamiliaState extends ConsumerState<EncontroFamilia> {
  int n = 0;
  String? como, acao;
  bool _guardando = false;

  /// Combinado feito hoje mesmo não vira "e o da semana passada?".
  late final antes = widget.f.combinadoEm != null && DateTime.now().difference(widget.f.combinadoEm!).inDays < 2 ? '' : widget.f.combinado;

  Future<void> _segue() async {
    if (n < 5) return setState(() => n++);
    setState(() => _guardando = true);
    final ok = await tentar(() => ref.read(cuidarApiProvider).guardarEncontro(acao!, como));
    if (!mounted) return;
    setState(() => _guardando = false);
    if (!ok) return;
    ref.invalidate(familiaCuidandoProvider);
    Navigator.of(context).pop();
  }

  Widget _conversa(String pergunta, [String? antes]) => CartaoCuidar(filhos: [
        if (antes != null) ...[Text(antes, style: NBText.corpo), const SizedBox(height: 8)],
        Text('Para conversar:', style: forte),
        Text(pergunta, style: NBText.corpo),
      ]);

  /// (título, quem fala, humor, fala, conteúdo)
  (String, UnicornType, UnicornMood, String, List<Widget>) _passo() {
    final f = widget.f, contas = ref.watch(contasDaSemanaProvider);
    switch (n) {
      case 0:
        return antes.isEmpty
            ? ('Encontro da família', UnicornType.sweet, UnicornMood.love, 'Um celular só, todo mundo por perto. São uns 10 minutos.', [
                CartaoCuidar(filhos: [
                  Text('Cada unicórnio traz uma coisa. No fim, vocês escolhem uma única ação para a semana.', style: NBText.corpo),
                  const SizedBox(height: 6),
                  Text('Nada sobre humor, dor ou treino de cada um aparece aqui.', style: apoio),
                ]),
              ])
            : ('E o combinado da semana passada?', UnicornType.sweet, UnicornMood.love, 'Vocês escolheram: ${antes[0].toLowerCase()}${antes.substring(1)}.', [
                Escolhas(const {'fizemos': 'Fizemos', 'parte': 'Em parte', 'nao': 'Não deu'}, marcada: como, onTap: (v) => setState(() => como = v)),
                if (como != null)
                  Text(switch (como) {
                    'fizemos' => 'Que lindo. Contem um para o outro como foi.',
                    'parte' => 'Em parte já é caminho. O que ajudou?',
                    _ => 'Tudo bem. Talvez fosse grande demais. Hoje escolhemos menor.',
                  }, style: NBText.corpo),
              ]);
      case 1:
        return ('O dinheiro', UnicornType.astrix, UnicornMood.focus,
            contas == 0 ? 'Semana tranquila: nenhuma conta para vencer.' : contas == 1 ? 'Uma conta vence nos próximos sete dias.' : '$contas contas vencem nos próximos sete dias.',
            [_conversa('Tem algum gasto da semana que vem que os outros precisam saber?')]);
      case 2:
        final casa = ref.watch(casaProvider).valueOrNull;
        return ('O corpo e a comida', UnicornType.raposa, UnicornMood.celebrate, 'Vocês somaram ${f.somados} ${f.somados == 1 ? 'cuidado' : 'cuidados'} na semana, de ${f.meta}.', [
          BarraProgresso(f.meta == 0 ? 0 : f.somados / f.meta, NBColors.verde),
          const SizedBox(height: 12),
          _conversa('Qual comida todos querem ter nesta semana?', casa == null ? null : faltaNaDespensa([for (final k in casa.faltando) itensDespensa[k] ?? k])),
        ]);
      case 3:
        return ('Um ponto de atenção', UnicornType.geronimo, UnicornMood.focus,
            f.somados < f.meta ? 'Eu vi: a meta da família não fechou. Será que ela está grande demais?' : 'Eu fico de olho mesmo quando está tudo bem. Descansem também!',
            [_conversa('O que mais atrapalhou, e o que um pode fazer pelo outro?')]);
      case 4:
        return ('Uma coisa boa', UnicornType.sweet, UnicornMood.celebrate, 'Agora, sem tela: cada um conta em voz alta uma coisa boa da semana.',
            [CartaoCuidar(filhos: [Text('Ninguém precisa digitar. Quando todos falarem, continuem.', style: NBText.corpo)])]);
      default:
        return ('Uma ação para a semana', UnicornType.sweet, UnicornMood.love, acao == null ? 'Escolham só uma. Pequena o bastante para caber.' : 'Combinado! Pergunto no próximo encontro.', [
          for (final (t, m) in _acoes) OpcaoTreino(t, sub: m, marcada: acao == t, onTap: () => setState(() => acao = t)),
          OpcaoTreino('Outra, combinada em voz alta', sub: 'O app só lembra vocês no próximo encontro', marcada: acao == _combinadoDeVoces, onTap: () => setState(() => acao = _combinadoDeVoces)),
        ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (titulo, quem, humor, fala, filhos) = _passo();
    return PopScope(
      canPop: n == 0,
      onPopInvokedWithResult: (saiu, _) {
        if (!saiu) setState(() => n--);
      },
      child: Scaffold(
        backgroundColor: CorCuidar.neutro,
        body: SafeArea(
          child: SingleChildScrollView(
            key: ValueKey(n),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  ProgressoTreino('${n + 1} de 6', (n + 1) / 6, onVoltar: () => Navigator.of(context).maybePop()),
                  TituloTreino(titulo),
                  FalaDoTime(fala: (quem: quem, humor: humor, texto: fala, acao: AcaoFala.nenhuma)),
                  const SizedBox(height: 4),
                  ...filhos,
                  BotaoLargo(n == 5 ? 'Encerrar o encontro' : 'Continuar', tipo: TipoBotao.principal, onTap: _guardando || (n == 5 && acao == null) ? null : _segue),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
