import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/cuidar/horarios.dart';
import '../../core/providers/guia_provider.dart' show guiaProvider;
import '../../core/providers/comida_provider.dart';
import '../../core/providers/compras_provider.dart';
import '../../core/providers/fixos_provider.dart';
import '../../core/providers/jejum_provider.dart';
import '../../core/providers/plano_provider.dart';
import '../../core/providers/treino_provider.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';
import '../config/config_screen.dart';
import '../config/relatorio_completo_screen.dart';
import '../cuidar/familia/cartao_familia.dart';
import '../config/ajudas_tela.dart';
import '../guia/guia_tela.dart';
import '../reuniao/inicio_reuniao.dart';
import '../sheets/comum.dart';
import '../viver/curtir_telas.dart';
import '../viver/seu_dia_cartao.dart';
import 'shell_screen.dart' show Modulo;

// ── Escolha do módulo ──────────────────────────────────────────────────

/// Tela inicial: os três módulos com um resumo de cada.
class EscolhaModuloScreen extends ConsumerWidget {
  const EscolhaModuloScreen({super.key, required this.onEscolher});
  final ValueChanged<Modulo> onEscolher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(perfilUsuarioLogadoProvider).valueOrNull;
    final nome = ((perfil?['nome'] as String?) ?? '').split(' ').first;
    final agora = DateTime.now();
    final data = DateFormat("EEEE, d 'de' MMMM", 'pt_BR').format(agora);

    // Finanças
    final l = ref.watch(limiteMesProvider).valueOrNull;
    final vencendo = ref.watch(contasProximasProvider);
    final valorVencendo = vencendo.fold(0.0, (s, c) => s + c.falta);
    final pendentes = ref.watch(comprasPendentesProvider).valueOrNull?.length ?? 0;

    // Alimentação e exercícios (sempre o seu)
    final comida = ref.watch(minhaComidaProvider), jejum = ref.watch(meuJejumProvider);
    final treino = ref.watch(meuTreinoProvider), guia = ref.watch(guiaProvider.select((g) => g?.r.pronta ?? false));

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(NBSpacing.margemTela, 20, NBSpacing.margemTela, 24),
          children: [
            Text(nome.isEmpty ? 'Olá' : 'Olá, $nome', style: NBText.tituloTela.copyWith(fontSize: 26)),
            const SizedBox(height: 2),
            Text('${data[0].toUpperCase()}${data.substring(1)}', style: NBText.legenda),
            const SizedBox(height: NBSpacing.l),
            // Quem montou o guia segue por ele; os outros respondem como está o dia.
            if (!guia) ...[const SeuDia(), const SizedBox(height: NBSpacing.m)],
            const CartaoGuia(),
            const SizedBox(height: NBSpacing.l),
            const CartaoReuniao(),
            const SizedBox(height: NBSpacing.m),
            _CartaoModulo(
              titulo: 'Finanças',
              icone: Icons.account_balance_wallet_outlined,
              cor: NBColors.verde,
              fundo: NBColors.verdeClaro,
              linhas: [
                if (l != null) ('Pode gastar ainda', brl(l.podeGastar)),
                ('Contas vencendo em 7 dias', vencendo.isEmpty ? 'nenhuma' : '${vencendo.length} · ${brl(valorVencendo)}'),
                if (pendentes > 0) ('Compras a confirmar', '$pendentes'),
              ],
              onTap: () => onEscolher(Modulo.financas),
            ),
            const SizedBox(height: NBSpacing.m),
            _CartaoModulo(
              titulo: 'Alimentação e jejum',
              icone: Icons.restaurant_outlined,
              cor: NBColors.lavanda,
              fundo: NBColors.lavandaClara,
              linhas: [
                ('No prato hoje', comida == null || !comida.eu.feita ? 'vamos começar?' : '${comida.gruposHoje.length} de 5 grupos'),
                if (jejum != null && !jejum.fechado) ('Jejum', jejum.ativo == null ? 'hora de comer' : 'há ${horasMinutos(agora.difference(jejum.ativo!.inicio))}'),
              ],
              onTap: () => onEscolher(Modulo.alimentacao),
            ),
            const SizedBox(height: NBSpacing.m),
            _CartaoModulo(
              titulo: 'Exercícios',
              icone: Icons.directions_run_rounded,
              cor: NBColors.ambarTexto,
              fundo: NBColors.ambarClaro,
              linhas: [('Cuidado de hoje', _resumoTreino(treino))],
              onTap: () => onEscolher(Modulo.exercicios),
            ),
            const SizedBox(height: NBSpacing.m),
            _CartaoModulo(
              titulo: 'Cuidando da mente',
              icone: Icons.favorite_outline_rounded,
              cor: NBColors.reserva,
              fundo: NBColors.reservaClaro,
              linhas: const [('Com o Rabbit', 'só você vê')],
              onTap: () => onEscolher(Modulo.mente),
            ),
            const SizedBox(height: NBSpacing.m),
            _CartaoModulo(
              titulo: 'Lazer e sonhos',
              icone: Icons.wb_sunny_outlined,
              cor: NBColors.ambarTexto,
              fundo: NBColors.ambarClaro,
              linhas: const [('Ideias de graça e os sonhos da casa', '')],
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CurtirTela())),
            ),
            const SizedBox(height: NBSpacing.m),
            const CartaoFamilia(),
            const SizedBox(height: NBSpacing.s),
            BotaoSecundario(
              rotulo: 'Pedir relatório completo ao Astrix',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RelatorioCompletoScreen())),
            ),
            const SizedBox(height: NBSpacing.s),
            BotaoSecundario(
              rotulo: 'Escolher minhas ajudas',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AjudasTela())),
            ),
            const SizedBox(height: NBSpacing.s),
            BotaoSecundario(
              rotulo: 'Configurações',
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ConfigScreen())),
            ),
          ],
        ),
      ),
    );
  }
}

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
