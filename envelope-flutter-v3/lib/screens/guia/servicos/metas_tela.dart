import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/cuidar_provider.dart';
import '../../../core/providers/guia_provider.dart';
import '../../../core/providers/relogio_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/exercicios/pecas_treino.dart' show BarraProgresso;
import '../../cuidar/pecas/tela_simples.dart';
import '../../sheets/comum.dart' show avisar;

/// Sonho grande, passo pequeno. Até três por vez.
class MetasTela extends ConsumerWidget {
  const MetasTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = Rotina(ref.watch(estadoCuidarProvider).secao('rotina')), dia = diaDoGuia(ref.watch(relogioProvider)), n = r.clientesDaSemana(dia);
    void muda(int novo, String fala) {
      final c = ref.read(cuidarProvider.notifier);
      ref.guardarRotina(r.comClientes(dia, novo));
      avisar(fala, desfazer: () => c.guardarSecao('rotina', r.comClientes(dia, n)));
    }

    return TelaSimples('Metas do ano', filhos: [
      const GuiaFala(UnicornType.happy, 'Sonho grande, passo pequeno. Até $maximoDeMetas por vez.', mais: 'Fazer todas juntas cansa e nenhuma anda. As outras continuam aqui. Quando uma virar costume, você põe a próxima.'),
      EscolherMetas(r),
      if (r.metas.contains('cliente'))
        CartaoCuidar(titulo: 'Clientes nesta semana', filhos: [
          Text('$n de 3', style: NBText.saldo),
          const SizedBox(height: 8),
          BarraProgresso((n / 3).clamp(0, 1).toDouble(), NBColors.verde),
          BotaoLargo('Fechei mais um', tipo: TipoBotao.principal, onTap: () => muda(n + 1, 'Cliente anotado. Boa!')),
          Text('Semana sem cliente não apaga as outras.', style: apoio),
        ]),
    ]);
  }
}

class EscolherMetas extends ConsumerWidget {
  const EscolherMetas(this.r, {super.key});
  final Rotina r;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final m in metasDoAno.entries)
          Resposta(m.value.$1, texto: m.value.$2, marcada: r.metas.contains(m.key), onTap: () {
            final tem = r.metas.contains(m.key);
            if (!tem && r.metas.length >= maximoDeMetas) return avisar('Já são $maximoDeMetas. Tire uma para pôr outra.');
            ref.guardarRotina({'metas_ano': [for (final k in metasDoAno.keys) if (k == m.key ? !tem : r.metas.contains(k)) k]});
          }),
      ]);
}
