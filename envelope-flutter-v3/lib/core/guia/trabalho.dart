/// Fotos com prazo e mensagens prontas para cliente.
library;

class TrabalhoFoto {
  const TrabalhoFoto(this.id, this.nome, this.total, this.feitas, this.entrega);
  final String id, nome;
  final int total, feitas;
  final DateTime entrega;
  int get faltam => total - feitas;

  static TrabalhoFoto? de(Object? x) {
    if (x is! Map) return null;
    final d = DateTime.tryParse('${x['entrega']}'), t = (x['total'] as num?)?.toInt() ?? 0;
    return d == null || t <= 0 ? null : TrabalhoFoto('${x['id']}', '${x['nome'] ?? ''}', t, ((x['feitas'] as num?)?.toInt() ?? 0).clamp(0, t), d);
  }

  Map<String, dynamic> get mapa => {'id': id, 'nome': nome, 'total': total, 'feitas': feitas, 'entrega': entrega.toIso8601String().substring(0, 10)};
  TrabalhoFoto com(int n) => TrabalhoFoto(id, nome, total, n.clamp(0, total), entrega);

  /// Dias até a entrega; negativo quando já passou.
  int dias(DateTime hoje) => DateTime.utc(entrega.year, entrega.month, entrega.day).difference(DateTime.utc(hoje.year, hoje.month, hoje.day)).inDays;

  /// Quantas por dia, contando hoje e deixando o dia da entrega para mandar.
  int porDia(DateTime hoje) => dias(hoje) <= 1 ? faltam : (faltam / dias(hoje)).ceil();
}

List<TrabalhoFoto> trabalhosDeFoto(Object? l) => [for (final x in (l as List?) ?? const []) if (TrabalhoFoto.de(x) case final t?) t]..sort((a, b) => a.entrega.compareTo(b.entrega));
int fotosDeHoje(List<TrabalhoFoto> l, DateTime hoje) => l.fold(0, (s, t) => s + (t.faltam > 0 ? t.porDia(hoje) : 0));

String prazoDito(TrabalhoFoto t, DateTime hoje) => switch (t.dias(hoje)) { < 0 => 'O prazo já passou. Avise o cliente', 0 => 'Entrega hoje', 1 => 'Entrega amanhã', final n => 'Entrega em $n dias' };

const mensagensDeCliente = <(String, String)>[
  ('Pediram o preço', 'Oi! Que bom que você me chamou. Para passar o valor certo, me diga: qual é o dia, o lugar, quantas horas e para que são as fotos?'),
  ('Fechar e pedir o sinal', 'Combinado! Para reservar a data, peço metade agora e metade na entrega. Assim que o Pix cair, seu dia está garantido.'),
  ('Confirmar na véspera', 'Oi! Passando para confirmar amanhã, no horário e no lugar que combinamos. Mudou alguma coisa?'),
  ('Dizer quando entrego', 'As fotos ficaram lindas. Estou editando e entrego até o dia combinado. Se precisar de alguma antes, me fala qual.'),
  ('Pediram mais do que foi combinado', 'Dá para fazer, sim! Isso não estava no nosso combinado, então tem um valor a mais. Quer que eu te passe?'),
  ('Lembrar o pagamento', 'Oi! As fotos já estão com você. Falta só a segunda metade. Pode mandar por Pix quando puder hoje?'),
];

const passosDeBusca = ['Responda quem escreveu', 'Ofereça a 3 pessoas ou lugares', 'Mostre um trabalho seu'];
const listasDoPasso = <String, List<String>>{
  'buscar': passosDeBusca,
  'mochila': ['Baterias carregadas', 'Cartão com espaço', 'Lentes limpas', 'Endereço e telefone do cliente', 'Água e lanche'],
  'amanha': ['Escolha a primeira coisa', 'Deixe a roupa separada', 'Celular carregando fora da cama'],
};
