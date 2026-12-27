import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/metas_provider.dart';
import '../../core/providers/seu_dia_provider.dart';
import '../../ui/theme/nb_theme.dart';
import '../../ui/unicorn/unicorn.dart';
import '../cuidar/pecas/tela_simples.dart';
import '../planos/widgets/form_meta_sheet.dart';
import '../planos/widgets/meta_aporte_sheet.dart';
import '../../ui/components/nb_components.dart' show abrirSheet;
import '../sheets/comum.dart' show avisar, idMongo;
import 'sonho_novo.dart';

/// Os sonhos da casa. Os que custam dinheiro são os objetivos de Planejar;
/// aqui cada um ganha só o próximo passo.
class SonhosTela extends ConsumerWidget {
  const SonhosTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sonhos = ref.watch(sonhosProvider).valueOrNull ?? const <Sonho>[], metas = ref.watch(metasProvider).valueOrNull ?? const <Map<String, dynamic>>[];
    final semValor = [for (final s in sonhos) if (s.meta.isEmpty) s];
    return TelaSimples('Sonhos da família', filhos: [
      const GuiaFala(UnicornType.sweet, 'Sonho grande anda com passo pequeno. E nem todo sonho custa dinheiro.',
          humor: UnicornMood.love, mais: 'Cada cartão é um sonho da casa. Embaixo dele está só o próximo passo, bem pequeno. Quando fizer, toque no botão e escolha outro passo. A família toda vê esta tela.'),
      for (final m in metas) _Cartao(_passoDaMeta(sonhos, m), meta: m),
      for (final s in semValor) _Cartao(s),
      if (metas.isEmpty && semValor.isEmpty) CartaoCuidar(filhos: [Text('Ainda não há sonhos aqui. Pode ser um bem pequeno.', style: NBText.corpo)]),
      BotaoLargo('Anotar um sonho novo', tipo: TipoBotao.principal, onTap: () => abrirTela(context, const SonhoNovo())),
      BotaoLargo('Criar um sonho com valor para juntar', onTap: () async {
        await abrirSheet(context, const FormMetaSheet());
        ref.invalidate(metasProvider);
      }),
      const Nota('Os sonhos com valor são as mesmas metas que já existem em Patrimônio, na parte Metas.'),
    ]);
  }

  static Sonho _passoDaMeta(List<Sonho> l, Map<String, dynamic> m) {
    final id = idMongo(m);
    return l.where((s) => s.meta == id).firstOrNull ?? Sonho(chave: 'meta-$id', nome: '${m['nome'] ?? 'Objetivo'}', meta: id);
  }
}

class _Cartao extends ConsumerWidget {
  const _Cartao(this.s, {this.meta});
  final Sonho s;
  final Map<String, dynamic>? meta;

  void _feito(WidgetRef ref) {
    final antes = s;
    tentar(() => ref.read(sonhosProvider.notifier).guardar(s.com(passo: '', feitos: [...s.feitos, s.passo])));
    avisar('Que bom! Agora dá para escolher o próximo passo.', desfazer: () => tentar(() => ref.read(sonhosProvider.notifier).guardar(antes)));
  }

  void _apagar(WidgetRef ref) {
    final antes = s;
    tentar(() => ref.read(sonhosProvider.notifier).apagar(s));
    avisar('Tirei este sonho da lista.', desfazer: () => tentar(() => ref.read(sonhosProvider.notifier).guardar(antes)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = meta, tem = (m?['valor_atual'] as num?)?.toDouble() ?? 0, alvo = (m?['valor_meta'] as num?)?.toDouble() ?? 0;
    return CartaoCuidar(titulo: s.nome, filhos: [
      if (m == null)
        Text('Não precisa de dinheiro.', style: apoio)
      else ...[
        Text('Juntaram ${brl(tem)} de ${brl(alvo)}', style: NBText.corpo),
        const SizedBox(height: 6),
        ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(minHeight: 10, value: alvo <= 0 ? 0 : (tem / alvo).clamp(0, 1), color: NBColors.verde, backgroundColor: NBColors.linha)),
        const SizedBox(height: 6),
      ],
      if (s.feitos.isNotEmpty) Text(s.feitos.length == 1 ? 'Um passo já foi dado: ${s.feitos.last}' : '${s.feitos.length} passos já foram dados. O último: ${s.feitos.last}', style: apoio),
      if (s.passo.isNotEmpty) ...[
        const SizedBox(height: 4),
        Text('Próximo passo: ${s.passo}', style: forte),
        BotaoLargo('Já fizemos este passo', tipo: TipoBotao.principal, onTap: () => _feito(ref)),
      ] else
        BotaoLargo('Escolher o próximo passo', onTap: () => abrirTela(context, PassoDoSonho(s))),
      if (m != null) BotaoLargo('Guardar dinheiro neste sonho', onTap: () async {
        await abrirSheet(context, MetaAporteSheet(meta: m));
        ref.invalidate(metasProvider);
      }),
      if (m == null) LinkCuidar('Tirar da lista', onTap: () => _apagar(ref)),
    ]);
  }
}
