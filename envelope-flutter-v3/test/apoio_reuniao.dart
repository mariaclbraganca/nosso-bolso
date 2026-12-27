import 'package:nosso_bolso_v3/core/cuidar/horarios.dart';
import 'package:nosso_bolso_v3/core/plano/plano_mensal.dart';
import 'package:nosso_bolso_v3/core/plano/ritmo_gastos.dart';
import 'package:nosso_bolso_v3/core/providers/reuniao_provider.dart';

/// Família inventada, em um domingo inventado.
final domingoTeste = DateTime(2030, 5, 19, 18);

DinheiroDaSemana dinheiroInventado({bool tranquilo = false, DateTime? hoje}) {
  CategoriaPlano cat(String n, double v, double g) => CategoriaPlano(env: {'id': n, 'nome_envelope': n}, valor: v, gasto: g);
  CompraLida c(int mes, int dia, double v, String nome, String cat) => (id: '$nome$mes$dia', nome: nome, categoria: cat, data: DateTime.utc(2030, mes, dia), valor: v);
  final compras = [
    for (final m in [3, 4]) for (var d = 1; d < 28; d += 3) c(m, d, 40, 'padaria', 'Mercado'),
    c(5, 8, 60, 'feira', 'Mercado'), c(5, 14, 38, 'padaria', 'Mercado'), c(5, 16, 95, 'posto', 'Transporte'),
    if (!tranquilo) c(5, 18, 190, 'padaria', 'Mercado'),
  ];
  final plano = PlanoMensal(
      mes: '2030-05', rascunho: false,
      categorias: [cat('Mercado', 1200, tranquilo ? 400 : 910), cat('Lazer com um nome bem comprido', 300, tranquilo ? 90 : 320), cat('Transporte', 380, 190), if (!tranquilo) cat('Presentes', 0, 55)],
      receitas: [
        {'nome': 'Salário', 'tipo': 'dinheiro', 'valor': 4900},
        {'nome': 'Fotos', 'tipo': 'eventual', 'recebido': true, 'valor_recebido': tranquilo ? 1600 : 300},
      ],
      incertas: const [], contas: const [{'nome': 'Aluguel', 'valor': 3180}], faturas: const [], parcelas: 1200, reservas: const []);
  return DinheiroDaSemana(RelatorioSemana(plano: plano, compras: compras, hoje: hoje ?? domingoTeste),
      assinaturas: const [(nome: 'Filmes', valor: 60), (nome: 'Música', valor: 35)],
      parceladas: 1105,
      nomes: {for (final x in compras) x.id: x.nome[0].toUpperCase() + x.nome.substring(1)},
      contas: tranquilo ? const [] : [(conta: const {'nome': 'Internet'}, vence: DateTime(2030, 5, 20), falta: 110), (conta: const {'nome': 'Fatura do cartão'}, vence: DateTime(2030, 5, 24), falta: 1280)],
      saldo: 900);
}

Map<String, dynamic> reuniaoInventada({bool vazia = false}) => {
      'hora': 18, 'mudou': null,
      'comida': vazia ? {'agora': [0, 0, 0], 'antes': [0, 0, 0], 'folha': false, 'estragou': []} : {'agora': [35, 8, 3], 'antes': [30, 10, 6], 'folha': false, 'estragou': ['Alface', 'Banana']},
      'movimento': vazia ? {} : {'treinos': 6, 'caminhadas': 2, 'bicicleta': 1},
      'eu': {'id': 'u1', 'mostra': false, 'treinos': vazia ? 0 : 3, 'caminhadas': vazia ? 0 : 1, 'bicicleta': 0},
      'outros': vazia ? [] : [{'nome': 'Bia Souza', 'treinos': 2, 'caminhadas': 0, 'bicicleta': 1}],
      'moradores': [{'id': 'u1', 'nome': 'Teste'}, {'id': 'u2', 'nome': 'Bia Souza'}, {'id': 'u3', 'nome': 'Caio'}],
      'combinados': vazia
          ? []
          : [
              {'chave': 'comb-antigo1', 'texto': 'Pesquisar outro plano de internet', 'quem': 'u1', 'dia': '2030-05-15', 'como': null, 'em': '2030-05-12'},
              {'chave': 'comb-antigo2', 'texto': 'Jantar juntos', 'quem': '', 'dia': '2030-05-16', 'como': 'fez', 'em': '2030-05-12'},
            ],
      'semanas': vazia ? [] : [{'data': '2030-05-12', 'gasto': 544, 'fecha': 2100, 'combinado': 2000, 'industrializadas': 6, 'movimentos': 8}, {'data': '2030-05-05', 'gasto': 426, 'fecha': 1900, 'combinado': 2000, 'industrializadas': 8, 'movimentos': 6}],
    };

String hojeTeste([int mais = 0]) => chaveDia(somaDias(domingoTeste, mais));
