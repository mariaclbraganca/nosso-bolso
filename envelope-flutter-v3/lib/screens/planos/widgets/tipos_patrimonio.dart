part of 'form_patrimonio_sheet.dart';

abstract final class FormPatrimonioSheetTipos {
  // Mesmos tipos da v2 (os que a tabela contas_patrimonio já recebe).
  static const tipos = [
    {'id': 'conta_corrente', 'nome': 'Conta corrente', 'emoji': '🏦'},
    {'id': 'poupanca', 'nome': 'Poupança', 'emoji': '🐷'},
    {'id': 'investimento', 'nome': 'Investimento', 'emoji': '📈'},
    {'id': 'caixinha', 'nome': 'Caixinha', 'emoji': '📦'},
    {'id': 'carteira', 'nome': 'Carteira física', 'emoji': '👛'},
  ];

  static String nome(String? id) =>
      tipos.firstWhere((t) => t['id'] == id, orElse: () => {'nome': id ?? 'Outro'})['nome']!;
}
