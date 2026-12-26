/// Regras do jejum, sem tela e sem internet. Sem promessa de emagrecer,
/// sem prêmio por ir mais longe: o app para em 18 horas de propósito.
library;

import 'horarios.dart';

const jejumMinimo = 10, jejumMaximo = 18, planoInicial = 12;

/// Depois disso sem jejum novo, a tela volta ao convite simples.
const _janelaParada = Duration(hours: 24);

typedef EtapaJejum = ({double inicio, String icone, String nome, String resumo, String texto});

/// Etapas por hora de jejum. São um guia, não um exame.
const etapasCorpo = <EtapaJejum>[
  (inicio: 0, icone: 'prato', nome: 'Digestão', resumo: 'O corpo está cuidando da última refeição.', texto: 'Ele usa a energia do que você acabou de comer e guarda uma parte. Se bater vontade de beliscar, água ou chá sem açúcar ajudam.'),
  (inicio: 4, icone: 'gota', nome: 'Açúcar voltando ao normal', resumo: 'A digestão está terminando.', texto: 'O açúcar no sangue se acalma. A fome costuma vir em ondas: aparece, fica um pouco e passa.'),
  (inicio: 8, icone: 'reserva', nome: 'Usando a reserva', resumo: 'O corpo abriu a despensa dele.', texto: 'O fígado libera a energia que guardou. Boa parte disso costuma acontecer enquanto você dorme.'),
  (inicio: 12, icone: 'chama', nome: 'Mais gordura como energia', resumo: 'A mudança é aos poucos.', texto: 'O corpo passa a usar mais gordura. O horário muda de pessoa para pessoa, e isso sozinho não quer dizer emagrecer.'),
  (inicio: 16, icone: 'lua', nome: 'Jejum longo', resumo: 'Já é bastante. Ouça o corpo.', texto: 'Ir além não é melhor. O que você come depois conta tanto quanto as horas que ficou sem comer.'),
];

/// Etapas da hora de comer, pela parte da janela que já passou (0 a 1).
const etapasComer = <EtapaJejum>[
  (inicio: 0, icone: 'prato', nome: 'Primeiro prato', resumo: 'Comece por algo leve.', texto: 'Fruta, ovo, iogurte ou sopa caem bem. Coma devagar e espere um pouco antes de repetir.'),
  (inicio: .25, icone: 'tigela', nome: 'Hora de se alimentar bem', resumo: 'Proteína, legumes, arroz e feijão.', texto: 'É aqui que o corpo recebe o que precisa. Não economize comida boa: jejum não é comer menos do que precisa.'),
  (inicio: .8, icone: 'ampulheta', nome: 'Quase na hora', resumo: 'Faça a última refeição com calma.', texto: 'Uma refeição completa agora deixa o próximo jejum mais tranquilo.'),
];

/// (horas, exigência de 1 a 3)
const planosJejum = [(12, 1), (13, 1), (14, 1), (15, 2), (16, 2), (18, 3)];

typedef SemanaJejum = ({String nome, String texto, List<int> dias, int exigencia});
const semanasJejum = <SemanaJejum>[
  (nome: 'Três dias', texto: 'Segunda, quarta e sexta', dias: [1, 3, 5], exigencia: 1),
  (nome: 'Dias de semana', texto: 'Sábado e domingo livres', dias: [1, 2, 3, 4, 5], exigencia: 2),
  (nome: 'Todos os dias', texto: 'Com descanso sempre que quiser', dias: [0, 1, 2, 3, 4, 5, 6], exigencia: 3),
];

/// Tudo que a tela precisa saber agora: em jejum, na hora de comer ou parado.
class MomentoJejum {
  const MomentoJejum({
    required this.emJejum,
    required this.parado,
    required this.passou,
    required this.falta,
    required this.parte,
    required this.etapas,
    required this.etapaAtual,
    required this.inicio,
    required this.fim,
  });

  final bool emJejum;
  final bool parado;
  final Duration passou;
  final Duration falta;

  /// Quanto já andou, de 0 em diante (1 = chegou).
  final double parte;

  /// Etapas com [EtapaJejum.inicio] convertido em posição no arco (0 a 1).
  final List<EtapaJejum> etapas;
  final int etapaAtual;

  /// Em jejum: começo e fim planejado. Comendo: próximo começo e próximo fim.
  final DateTime inicio;
  final DateTime fim;

  bool get chegou => emJejum && parte >= 1;
  EtapaJejum get etapa => etapas[etapaAtual];

  static MomentoJejum em({
    required DateTime agora,
    required int plano,
    DateTime? inicioAtivo,
    double? metaAtiva,
    DateTime? fimUltimo,
    DateTime? proximo,
  }) {
    if (inicioAtivo != null) {
      final meta = Duration(minutes: ((metaAtiva ?? plano) * 60).round());
      final passou = agora.isBefore(inicioAtivo) ? Duration.zero : agora.difference(inicioAtivo);
      final horasMeta = meta.inMinutes / 60;
      final etapas = [
        for (final e in etapasCorpo)
          if (e.inicio < horasMeta) (inicio: e.inicio / horasMeta, icone: e.icone, nome: e.nome, resumo: e.resumo, texto: e.texto),
      ];
      final parte = passou.inSeconds / meta.inSeconds;
      return MomentoJejum(
        emJejum: true, parado: false, passou: passou, falta: meta - passou, parte: parte,
        etapas: etapas, etapaAtual: _atual(etapas, parte), inicio: inicioAtivo, fim: inicioAtivo.add(meta),
      );
    }
    final parado = fimUltimo == null || agora.difference(fimUltimo) > _janelaParada;
    final base = parado ? agora : fimUltimo;
    final marcado = proximo != null && proximo.isAfter(base) ? proximo : null;
    final comeca = marcado ?? base.add(Duration(hours: 24 - plano));
    final passou = parado || agora.isBefore(base) ? Duration.zero : agora.difference(base);
    final total = comeca.difference(base);
    final parte = total.inSeconds <= 0 ? 1.0 : passou.inSeconds / total.inSeconds;
    return MomentoJejum(
      emJejum: false, parado: parado, passou: passou, falta: total - passou, parte: parte,
      etapas: etapasComer, etapaAtual: _atual(etapasComer, parte), inicio: comeca, fim: comeca.add(Duration(hours: plano)),
    );
  }

  static int _atual(List<EtapaJejum> l, double parte) {
    final i = l.lastIndexWhere((e) => parte >= e.inicio - 1e-9);
    return i < 0 ? 0 : i;
  }
}

/// Mensagem quando o horário não serve; null quando está tudo certo.
String? conferirComeco(DateTime inicio, DateTime agora) => agora.difference(inicio) > const Duration(hours: jejumMaximo)
    ? 'Isso dá mais de $jejumMaximo horas. Confira o horário.'
    : null;

String? conferirMeta(double horas) => horas < jejumMinimo || horas > jejumMaximo
    ? 'Isso dá ${horasTexto(horas)} de jejum. Fique entre $jejumMinimo e $jejumMaximo.'
    : null;

/// [passouReal] é quanto o jejum durou antes da correção: quem passou de 18
/// horas de verdade consegue guardar.
String? conferirFim(DateTime inicio, DateTime fim, {Duration passouReal = Duration.zero}) {
  final d = fim.difference(inicio);
  if (d <= Duration.zero) return 'O fim precisa ser depois do início e até agora.';
  if (d > const Duration(hours: jejumMaximo, minutes: 30) && d > passouReal + const Duration(minutes: 1)) {
    return 'Passou de $jejumMaximo horas. Confira os horários.';
  }
  return null;
}

/// Quem terminou sem forças recebe um próximo plano mais curto.
int planoDepoisDeCansar(int meta) => (meta - 2).clamp(planoInicial, jejumMaximo);
