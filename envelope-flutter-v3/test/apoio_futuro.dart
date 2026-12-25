import 'package:nosso_bolso_v3/core/futuro/futuro_base.dart';

LinhaFuturo l(String n, double v) => (nome: n, valor: v, detalhe: null);
Map<String, dynamic> p(String n, double v, int atual, int total) =>
    {'id': n, 'descricao': n, 'valor': v, 'mes_fatura': '2027-01', 'parcela_atual': atual, 'total_parcelas': total};
Map<String, dynamic> a(String n, double v) => {'id': n, 'descricao': n, 'valor': v, 'mes_fatura': '2027-01'};

/// Família fictícia com números inventados.
FuturoBase familia({List<LinhaFuturo>? receitas}) {
  final r = receitas ?? [l('Salário', 5000), l('Salário 2', 600), l('Bolsa', 300)];
  return FuturoBase(
    mesInicial: '2027-01',
    receitasDoPrimeiro: r,
    receitasFixas: r,
    contasFixas: [
      l('Aluguel', 2000), l('Plano de saúde', 1200), l('Condomínio', 500), l('Energia', 450),
      l('MEI', 150), l('Gás', 90), l('Internet', 110), l('Água', 40),
    ],
    compromissos: [
      p('Clínica', 300, 5, 5), p('Dentista', 160, 9, 10), p('Loja', 140, 3, 6), p('Bicicleta', 120, 2, 2),
      p('Compra', 70, 4, 12), a('Assistente', 100), a('YouTube Premium', 50), a('Seguro', 40), a('Nuvem', 45),
    ],
    categorias: const [
      (id: 'm', nome: 'Supermercado', valor: 1100, compras3Meses: 20),
      (id: 'r', nome: 'Suplemento', valor: 480, compras3Meses: 2),
      (id: 'c', nome: 'Combustível', valor: 380, compras3Meses: 9),
      (id: 'l', nome: 'Lazer', valor: 420, compras3Meses: 9),
      (id: 'f', nome: 'Farmácia', valor: 210, compras3Meses: 2),
      (id: 'p', nome: 'Pets', valor: 130, compras3Meses: 2),
      (id: 't', nome: 'Recarga de celular', valor: 60, compras3Meses: 3),
      (id: 'v', nome: 'Viagem', valor: 30, compras3Meses: 1),
    ],
    media3Meses: 4900,
    incertas: [l('Aluguel da casa', 1200)],
    decimoTerceiro: 3500,
  );
}
