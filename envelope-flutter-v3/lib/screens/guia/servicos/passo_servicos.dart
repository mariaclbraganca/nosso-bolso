import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/guia/trabalho.dart';
import '../../../core/providers/guia_provider.dart';
import '../../cuidar/exercicios/caminhada_tela.dart';
import '../../cuidar/pecas/tela_simples.dart';
import '../../lancar/lancar.dart' show abrirNovoLancamento;
import '../../mente/calma.dart';
import '../../sheets/comum.dart' show avisar;
import 'cliente_tela.dart';
import 'fotos_tela.dart';
import 'mudou_dia.dart';

const rotulosDoFim = {'deitar': 'Fui deitar', 'aula': 'Voltei da aula', 'servico': 'Terminei o serviço', 'venda': 'Voltei'};

/// O que costuma ser difícil de começar: oferece só 5 minutos.
const custaComecar = {'estuda', 'edita1', 'edita2', 'buscar', 'meta'};

/// Dança e artes marciais ainda não têm aula: a pessoa faz o que já sabe.
bool semAula(EstadoGuia e) => e.r.servicos && e.x.podeBicicleta && const {'danca', 'luta'}.contains(e.d.jeito);

(String, VoidCallback)? abreServico(BuildContext context, WidgetRef ref, EstadoGuia e, PassoGuia p) => switch (p.chave) {
      'edita1' || 'edita2' => ('Ver quantas fotos faltam', () => abrirTela(context, const FotosTela())),
      'buscar' => ('Abrir as mensagens prontas', () => abrirTela(context, const ClienteTela())),
      'recebeu' || 'caixa' => ('Anotar no Nosso Bolso', () => abrirNovoLancamento(context)),
      'mexer' when e.x.podeBicicleta && e.d.jeito == 'bike' => ('Preparar a bicicleta', () => abrirTela(context, const CaminhadaTela(bike: true))),
      'amanha' => ('Respirar comigo por 1 minuto', () => abrirTela(context, const RespirarTela())),
      _ => null,
    };

/// As escolhas e a lista curta que só existem no jeito "cada dia é diferente".
class PassoServicos extends ConsumerWidget {
  const PassoServicos(this.e, this.p, {super.key});
  final EstadoGuia e;
  final PassoGuia p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lista = listasDoPasso[p.chave];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (p.chave == 'como') ...[
        const SizedBox(height: 12),
        for (final (k, t, s) in tiposDeDia(e.r)) Resposta(t, texto: s, onTap: () => escolherDia(context, ref, k)),
      ],
      if (lista != null) ...[
        const SizedBox(height: 10),
        for (final (i, t) in lista.indexed) Linha('${i + 1}. $t', traco: i > 0),
      ],
      if (p.chave == 'mexer' && e.x.podeBicicleta) ...[
        const SizedBox(height: 14),
        Text('O que combina com agora?', style: forte),
        Fichas({for (final x in jeitosDeMexer.entries) x.key: x.value.$1}, marcadas: [e.d.jeito], onTap: (k) => ref.mudarGuia((d) => d.mudar('ex', k))),
      ],
    ]);
  }
}

/// Os tipos de dia que servem para esta pessoa.
List<(String, String, String)> tiposDeDia(Rotina r) => [
      ('livre', 'Sem serviço hoje', 'O dia já vem com começo, meio e fim'),
      if (r.trabalhos.contains('foto')) ('foto', 'Trabalho de foto', 'Bateria, endereço, cópia e pagamento'),
      if (r.trabalhos.contains('fora') || r.trabalhos.isEmpty) ('fora', 'Serviço fora', 'Cozinha, atendimento ou outro'),
      if (r.trabalhos.contains('venda')) ('venda', r.oQueVende.isEmpty ? 'Vender' : 'Vender ${r.oQueVende}', 'Das 16h até o fim da tarde'),
    ];

/// Serviço com hora pergunta quando é; os outros já montam o dia.
void escolherDia(BuildContext context, WidgetRef ref, String k, {bool fecha = false}) {
  final volta = ref.mudarGuia((d) => d.comServico(k).terminar('como', 'fez'));
  if (k == 'foto' || k == 'fora') {
    if (!fecha) abrirTela(context, const MudouDia(quando: true));
    return;
  }
  if (fecha) Navigator.of(context).pop();
  avisar('Dia montado.', desfazer: volta);
}
