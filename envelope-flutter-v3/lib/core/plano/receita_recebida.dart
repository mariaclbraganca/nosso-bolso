import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';
import 'fatura_cartao.dart' show somarMeses;

/// Quem grava a receita no servidor (trocado nos testes).
final enviarReceitaProvider = Provider<Future<void> Function(String metodo, String rota, Map<String, dynamic> dados)>(
    (ref) => (metodo, rota, dados) => metodo == 'PATCH' ? ApiService.patch(rota, dados) : ApiService.post(rota, dados));

String diaIso(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Receitas do plano que ainda não caíram: salário, aluguel, bolsas. O vale tem conta própria.
List<Map<String, dynamic>> receitasQueFaltam(List<Map<String, dynamic>> receitas) =>
    [for (final r in receitas) if (r['tipo'] != 'vale' && r['recebido'] != true) r];

/// Receita do mesmo valor no Extrato, até 10 dias de distância: pode ser o
/// mesmo dinheiro, que entrou sozinho pelo aviso do Pix. Quem decide é a pessoa.
Map<String, dynamic>? receitaParecida(List<Map<String, dynamic>> transacoes, double valor, DateTime dia) {
  Map<String, dynamic>? melhor;
  var perto = 11;
  for (final t in transacoes) {
    if (t['tipo'] != 'receita' || t['deleted_at'] != null) continue;
    if ((((t['valor'] as num?) ?? 0) - valor).abs() > 0.005) continue;
    final d = DateTime.tryParse(t['data']?.toString() ?? '');
    if (d == null) continue;
    final dias = DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(dia.year, dia.month, dia.day)).inDays.abs();
    if (dias < perto) (melhor, perto) = (t, dias);
  }
  return melhor;
}

/// O lançamento que a folha de receita criou para [nome]: o mais recente com o
/// mesmo nome e valor. Um Pix que entrou sozinho tem outro nome e fica de fora.
/// Só olha o mês da receita e o começo do seguinte: aluguel se repete igual.
Map<String, dynamic>? lancamentoDaReceita(List<Map<String, dynamic>> transacoes, String nome, double valor, String mes) {
  final fim = '${somarMeses(mes, 1)}-10';
  bool noPrazo(String d) => d.length >= 10 && d.compareTo('$mes-01') >= 0 && d.substring(0, 10).compareTo(fim) <= 0;
  final l = [
    for (final t in transacoes)
      if (t['tipo'] == 'receita' &&
          t['deleted_at'] == null &&
          noPrazo(t['data']?.toString() ?? '') &&
          (((t['valor'] as num?) ?? 0) - valor).abs() <= 0.005 &&
          '${t['descricao'] ?? ''}'.startsWith('$nome · '))
        t,
  ]..sort((a, b) => b['data'].toString().compareTo(a['data'].toString()));
  return l.firstOrNull;
}
