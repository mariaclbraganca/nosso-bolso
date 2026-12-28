import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/alimentos.dart' show junta;
import '../../../core/cuidar/exames.dart';
import '../../../core/cuidar/repetir_exames.dart';
import '../../../core/providers/comida_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../pecas/linhas.dart';
import '../pecas/pecas.dart';
import '../pecas/raposa_tela.dart';
import 'exames_acoes.dart';
import 'navegacao.dart';

/// O prazo que o médico deu, contado da última coleta.
DateTime? prazoDoMedico(MinhaComida m) => m.lembreteExame == null || m.exames.ultimo == null ? null : somaMeses(m.exames.ultimo!.data, m.lembreteExame!);

/// O próximo exame em uma frase, com o caminho para o motivo.
class CartaoRepetir extends ConsumerWidget {
  const CartaoRepetir(this.m, {super.key});
  final MinhaComida m;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = m.repetir, medico = prazoDoMedico(m), hora = p.naHora;
    final (titulo, texto) = medico != null
        ? (mesLongo(medico), 'É o prazo que o médico deu.')
        : hora.isNotEmpty
            ? ('Já está na hora', junta([for (final x in hora) x.nome]))
            : p.depois.isNotEmpty
                ? (mesLongo(p.depois.first.quando!), p.depois.first.nome)
                : p.comMedico.isNotEmpty
                    ? ('Combine com o médico', junta([for (final x in p.comMedico) x.nome]))
                    : ('Nenhum com data marcada', 'Só se o médico pedir ou se algo mudar em você.');
    return CartaoCuidar(titulo: 'Próximo exame', filhos: [
      Text(titulo, style: NBText.secao),
      Text(texto, style: NBText.corpo),
      BotaoLargo('Ver quando repetir cada um', onTap: () => ref.irComida(TelaComida.exameRepetir)),
    ]);
  }
}

class RepetirExames extends ConsumerWidget {
  const RepetirExames(this.m, {super.key});
  final MinhaComida m;

  Widget _bloco(String titulo, String apoioTexto, List<Repetir> l) => l.isEmpty
      ? const SizedBox.shrink()
      : CartaoCuidar(titulo: titulo, filhos: [
          if (apoioTexto.isNotEmpty) Text(apoioTexto, style: apoio),
          for (final (i, x) in l.indexed)
            Linha(x.quando == null ? x.nome : '${x.nome}: ${mesLongo(x.quando!)}', texto: '${x.porque.isEmpty ? '' : '${x.porque} '}Último: ${mesLongo(m.exames.quando(x.chave)!)}.', traco: i > 0),
        ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = m.repetir, medico = prazoDoMedico(m), n = p.naHora.length;
    if (m.exames.ultimo == null) return const TopoComida('Quando repetir', para: TelaComida.exames);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Quando repetir', para: TelaComida.exames),
      raposaNa('repetir',
          texto: medico != null
              ? 'Vale o prazo do médico: ${mesLongo(medico)}.'
              : n > 0
                  ? '${n == 1 ? 'Um exame já está' : '$n exames já estão'} na hora. Marque a consulta e mostre esta tela.'
                  : null,
          humor: UnicornMood.love),
      _bloco('Já está na hora', '', p.naHora),
      _bloco('Mais para a frente', '', p.depois),
      _bloco('Quem marca é o médico', '', p.comMedico),
      _bloco('Pergunte na consulta', 'Faz 1 ano ou mais. As sociedades médicas não dão prazo de rotina para quem está bem, então quem decide é o médico.', p.perguntar),
      _bloco('Sem data marcada', 'Resultado dentro da referência, em quem está bem, não tem prazo para repetir: só se o médico pedir ou se algo mudar em você.', p.semData),
      BotaoLargo('O médico deu outro prazo', onTap: () => quandoRepetir(context, ref, m)),
      const SizedBox(height: 10),
      Text('Prazos da Sociedade Brasileira de Diabetes e do Royal College of Pathologists. Sentiu algo diferente? Não espere a data.', textAlign: TextAlign.center, style: apoio),
    ]);
  }
}

/// Todas as coletas guardadas, da mais nova para a mais antiga.
class HistoricoExames extends ConsumerWidget {
  const HistoricoExames(this.lista, {super.key});
  final List<Exame> lista;

  @override
  Widget build(BuildContext context, WidgetRef ref) => CartaoCuidar(titulo: 'Seu histórico', filhos: [
        Text('Toque em uma coleta para comparar com as anteriores.', style: apoio),
        for (final (i, e) in lista.reversed.indexed)
          Linha(diaCompleto(e.data),
              traco: i > 0,
              onTap: () {
                ref.read(coletaProvider.notifier).state = e.data;
                ref.irComida(TelaComida.exameComparar);
              },
              texto: junta([for (final k in e.itens.keys) marcadores[k]!.nome]),
              fim: TextButton(onPressed: () => apagarExame(context, ref, e), child: Text('Apagar', semanticsLabel: 'Apagar o exame de ${diaCompleto(e.data)}'))),
      ]);
}
