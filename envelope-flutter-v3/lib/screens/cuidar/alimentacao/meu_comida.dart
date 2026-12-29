import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart';
import '../../../core/cuidar/anamnese.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../core/services/cuidar_api_service.dart';
import '../../../ui/theme/nb_theme.dart';
import '../pecas/folha.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'guardar_comida.dart';
import 'hoje_comida.dart' show AtalhoExames;
import 'navegacao.dart';
import 'plano/atalho_plano.dart';

/// Marca ou desmarca o que a pessoa evita; a casa só fica sabendo se ela quis.
Future<void> mudarEvita(WidgetRef ref, MinhaComida m, String k) async {
  final l = m.eu.evita.contains(k) ? [for (final x in m.eu.evita) if (x != k) x] : [...m.eu.evita, k];
  ref.read(trocaIdeiaProvider.notifier).state = 0;
  final api = ref.read(cuidarApiProvider);
  await mudarComida(ref, {'evita': l});
  if (m.avisaCasa) await tentar(() => api.avisarRestricao(l));
}

class AbaMeuComida extends ConsumerWidget {
  const AbaMeuComida(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const TopoComida('Meu'),
        raposaNa('meu'),
        ToqueAqui.cartao('meu', child: Atalho('eu', 'Seu retrato', 'As suas respostas. Só você vê.', onTap: () => ref.irComida(TelaComida.retrato))),
        const AtalhoPlano(),
        AtalhoExames(m),
        Atalho('folha', 'Vitaminas e minerais', m.pouco.isEmpty ? 'O que cada um faz e onde tem' : 'Veja o que apareceu pouco na sua semana', onTap: () => ref.irComida(TelaComida.nutrientes)),
        if (m.eu.meio != null) LinkCuidar('Meus exames', onTap: () => ref.irComida(TelaComida.exames)),
        CartaoCuidar(titulo: 'O que eu quero com a comida', filhos: [
          Fichas({for (final e in objetivos.entries) e.key: e.value.$1}, marcadas: [m.eu.objetivo ?? ''], onTap: (k) => mudarComida(ref, {'obj': k})),
        ]),
        CartaoCuidar(titulo: 'Não posso ou não quero', filhos: [
          Fichas(restricoes, marcadas: m.eu.evita, onTap: (k) => mudarEvita(ref, m, k)),
          const SizedBox(height: 8),
          Text('As ideias já saem sem isso. Em alergia grave, confira sempre o rótulo.', style: apoio),
          Chave('Avisar a casa', 'Quem cozinha vê seu nome e o que você evita, sem o motivo.', ligada: m.avisaCasa, onMudou: (v) async {
            final api = ref.read(cuidarApiProvider);
            if (await tentar(() => api.avisarRestricao(v ? m.eu.evita : const []))) mudarComida(ref, {'avisa_casa': v});
          }),
        ]),
        CartaoCuidar(titulo: 'Calorias', filhos: [
          if (m.eu.semCalorias) ...[
            Text(m.eu.idade != null && m.eu.idade! < 18 ? 'Escondidas até os 18 anos.' : 'Escondidas, pelo que você me contou.', style: NBText.corpo),
            if (m.cuidar.secao('alimentacao')['trava'] == true) LinkCuidar('Quero mudar isso', onTap: () => _liberar(context, ref)),
          ] else
            Chave('Mostrar as calorias', 'Só no seu celular. Sem meta e sem aviso de que passou.', ligada: m.calorias, onMudou: (v) => mudarComida(ref, {'kcal': v})),
        ]),
        CartaoCuidar(titulo: 'Fotos', filhos: [
          Chave('Guardar a foto dos pratos', 'Fica só neste celular. Desligado, ela é apagada depois da leitura.', ligada: m.guardaFotos, onMudou: (v) => mudarComida(ref, {'fotos': v})),
          Text('Para reconhecer a comida, a foto passa pela inteligência artificial do Google. O que você escreve ou fala que comeu também. Fotografe só o prato, sem pessoas.', style: apoio),
        ]),
        CartaoCuidar(titulo: 'O de sempre', filhos: [
          if (m.sempre.isEmpty) Text('Nenhum prato guardado.', style: NBText.corpo),
          for (final (k, s) in m.sempre.indexed)
            Linha(s.n,
                traco: k > 0,
                fim: TextButton(
                    onPressed: () => mudarComida(ref, {'sempre': [for (final (n, x) in m.sempre.indexed) if (n != k) {'n': x.n, ...guardarItens(x.i)}]}),
                    child: Text('Tirar', semanticsLabel: 'Tirar ${s.n}'))),
        ]),
        CartaoCuidar(titulo: 'Importante', filhos: [
          Text('O app ajuda no dia a dia, mas não prescreve dieta. Para doença, gravidez ou relação difícil com a comida, procure nutricionista ou médico.', style: NBText.corpo),
        ]),
      ]);

  Future<void> _liberar(BuildContext context, WidgetRef ref) => abrirFolha(context, 'Mostrar calorias?', (c, _) => [
        Text('Você contou que isso já fez mal. Se quiser tentar de novo, vale conversar antes com alguém de confiança ou com um profissional.', style: NBText.corpo),
        BotaoLargo('Deixar escondido', tipo: TipoBotao.principal, onTap: () => Navigator.pop(c)),
        BotaoLargo('Liberar a opção', onTap: () {
          Navigator.pop(c);
          mudarComida(ref, {'trava': false});
        }),
      ]);
}
