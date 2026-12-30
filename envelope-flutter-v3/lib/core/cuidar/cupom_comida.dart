/// O cupom do que a pessoa comprou para comer na hora. O peso vem do papel; a
/// pessoa só diz o que comeu. Preço não aparece e nada disso entra na despensa.
library;

import 'alimentos.dart';
import 'comida_lida.dart';
import 'gramas.dart';

class ItemCupom {
  const ItemCupom(this.nome, {this.quantidade = 1, this.gramas, this.ml = false});
  final String nome;
  final double quantidade;

  /// O peso que está no papel; null quando ele não diz.
  final int? gramas;
  final bool ml;

  /// Um saco de 5 kg não é porção: nesse caso o peso do papel não vale.
  bool get muito => (gramas ?? 0) > gramasMaximo;
  String get titulo => nome[0].toUpperCase() + nome.substring(1);

  /// "140 g", "300 ml", "5 kg"; sem peso, "2 unidades".
  String get peso {
    final g = gramas;
    if (g == null) return quantidade == 1 ? '1 unidade' : '${_n(quantidade)} unidades';
    return g > gramasMaximo ? '${_n(g / 1000)} ${ml ? 'litros' : 'kg'}' : '$g ${ml ? 'ml' : 'g'}';
  }

  /// O peso comido, ou null quando é a pessoa quem diz.
  int? comido(double parte) => gramas == null || muito ? null : (gramas! * parte).round().clamp(1, gramasMaximo);

  /// Como a pessoa escreveria: "140 g de biscoito de queijo".
  String frase(double parte) => switch (comido(parte)) {
        final int g => '$g ${ml ? 'ml' : 'g'} de $nome',
        _ => muito ? nome : '${_n(quantidade * parte)} $nome',
      };

  /// Sem a IA: o app usa só o que conhece por este nome, sem trocar por outra.
  ComidaLida sozinho(double parte) {
    final e = entender(nome).itens.keys.firstOrNull;
    return ComidaLida(nome, chave: e ?? '', gramas: comido(parte), quantidade: comido(parte) == null && !muito ? quantidade * parte : null);
  }

  static String _n(double v) => (v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1)).replaceAll('.', ',');
}

class CupomComida {
  const CupomComida(this.itens, {this.hora = '', this.data, this.fora = const []});

  /// null quando a foto não é de cupom.
  static CupomComida? ler(Object? j) {
    if (j is! Map) return null;
    return CupomComida([
      for (final x in (j['itens'] as List?) ?? const [])
        if (x is Map && '${x['nome'] ?? ''}'.trim().isNotEmpty)
          ItemCupom('${x['nome']}'.trim(),
              quantidade: x['quantidade'] is num && (x['quantidade'] as num) > 0 ? (x['quantidade'] as num).toDouble() : 1,
              gramas: x['gramas'] is num && (x['gramas'] as num) > 0 ? (x['gramas'] as num).round() : null, ml: x['ml'] == true),
    ], hora: '${j['hora'] ?? ''}', data: DateTime.tryParse('${j['data'] ?? ''}'), fora: [for (final f in (j['fora'] as List?) ?? const []) '$f']);
  }

  final List<ItemCupom> itens;
  final String hora;
  final DateTime? data;
  final List<String> fora;

  bool deHoje(DateTime agora) => data == null || data!.year == agora.year && data!.month == agora.month && data!.day == agora.day;

  /// A hora da compra, só quando é de hoje e já passou.
  String horaValida(DateTime agora) {
    final h = int.tryParse(hora.split(':').first), m = int.tryParse(hora.split(':').last);
    return h == null || m == null || !deHoje(agora) || h * 60 + m > agora.hour * 60 + agora.minute ? '' : hora;
  }

  /// A refeição da hora do cupom; null se o papel não ajuda.
  String? refeicao(DateTime agora) => horaValida(agora).isEmpty ? null : refeicaoDaHora(int.parse(hora.split(':').first));
}

/// O peso do papel vale mais do que o que a IA repetiu dele.
List<ComidaLida> comPesoDoCupom(List<ComidaLida> lidas, List<ItemCupom> itens, double parte) => lidas.length != itens.length
    ? lidas
    : [for (final (i, c) in lidas.indexed) itens[i].comido(parte) == null ? c : c.comGramas(itens[i].comido(parte)!)];
