part of 'nb_components.dart';

class BarraProgresso extends StatelessWidget {
  const BarraProgresso({super.key, required this.fracao, required this.cor, this.altura = 6, this.trilho = NBColors.afundado});
  final double fracao;
  final Color cor;
  final double altura;
  final Color trilho;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(NBRadius.pilula),
      child: SizedBox(
        height: altura,
        width: double.infinity,
        child: ColoredBox(
          color: trilho,
          child: Align(
            alignment: Alignment.centerLeft,
            // Um pouquinho visível mesmo com uso pequeno (ex.: 3%).
            child: FractionallySizedBox(
              widthFactor: fracao <= 0 ? 0 : fracao.clamp(0.02, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: cor),
            ),
          ),
        ),
      ),
    );
  }
}

/// Estado visual de um envelope, derivado dos dados do Supabase e gastos do mês.
class EstadoEnvelope {
  EstadoEnvelope(Map<String, dynamic> env, {this.gastoMes = 0.0})
      : natureza = NaturezaEnvelope.from(env),
        nome = ((env['nome_envelope'] as String?) ?? 'Categoria') + (env['temporaria_mes'] != null ? ' · temporária' : ''),
        emoji = env['emoji'] as String?,
        saldo = _num(env['saldo_atual']),
        planejado = _num(env['valor_planejado']),
        objetivo = _num(env['valor_objetivo']),
        estimativa = _num(env['estimativa_mes']);

  final NaturezaEnvelope natureza;
  final String nome;
  final String? emoji;
  final double saldo;
  final double planejado;
  final double objetivo;
  final double estimativa;
  final double gastoMes;

  /// Consumo: estoura quando o gasto do mês passa do teto. Reserva/objetivo
  /// acumulam saldo: estouram quando o saldo fica negativo.
  bool get estourado => natureza == NaturezaEnvelope.consumo
      ? planejado > 0 && gastoMes > planejado
      : saldo < 0;

  /// Quanto ainda dá para gastar no mês (negativo = passou do teto).
  double get restante => planejado - gastoMes;

  bool get semPlanejamento => planejado <= 0;

  bool get naoAbastecido => saldo == 0 && gastoMes == 0 && planejado > 0;

  double get fracaoGasta {
    if (planejado <= 0) return 0;
    return (gastoMes / planejado).clamp(0.0, 1.0);
  }

  bool get noLimite => natureza == NaturezaEnvelope.consumo && !estourado && fracaoGasta > 0.85;

  double get fracaoObjetivo => objetivo > 0 ? (saldo / objetivo).clamp(0.0, 1.0) : 0;
}
