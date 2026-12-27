import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/mente/mente.dart';
import 'package:nosso_bolso_v3/core/providers/despensa_provider.dart';
import 'package:nosso_bolso_v3/core/viver/economia.dart';
import 'package:nosso_bolso_v3/core/viver/ideias.dart';
import 'package:nosso_bolso_v3/core/viver/meta_gasto.dart';
import 'package:nosso_bolso_v3/core/viver/seu_dia.dart';

final _hoje = DateTime(2026, 5, 14, 11, 5);
Map<String, dynamic> _conta(String id, String vence, {bool pago = false}) => {'id': id, 'nome': 'Conta $id', 'mes': '2026-05', 'dia_vencimento': int.parse(vence.substring(8)), 'vencimento': vence, 'pago': pago};

DadosDia _dados({List<Map<String, dynamic>> contas = const []}) => DadosDia(
      agora: _hoje,
      comida: (qual: 'Almoço', receita: 'Omelete', minutos: 15, temTudo: true, feita: false),
      contas: contas,
      treino: (titulo: 'Corpo todo', minutos: 20, curto: 5, diasDescanso: 2, feito: false),
      ideia: ideiaDoDia(_hoje, 0),
    );

DiaMente _dia(int d, Sente? s, [bool? dormiu]) => DiaMente(DateTime(2026, 5, d), {if (s != null) 's': s.name, if (dormiu != null) 'dormiu': dormiu});

void main() {
  group('Seu dia', () {
    final contas = [_conta('futura', '2026-05-20'), _conta('hoje', '2026-05-14'), _conta('velha', '2026-05-10'), _conta('paga', '2026-05-14', pago: true)];
    test('conta de hoje e atrasada aparecem em todo tipo de dia', () {
      for (final m in ModoDia.values) {
        final l = tarefasDoDia(m, _dados(contas: contas));
        expect([for (final t in l) if (t.conta != null) t.conta!['id']], ['velha', 'hoje'], reason: m.nome);
        expect(l.firstWhere((t) => t.conta != null).atrasada, isTrue);
      }
    });
    test('dia difícil não pede treino nem lazer', () {
      final l = tarefasDoDia(ModoDia.dificil, _dados(), extras: [(chave: 'x', de: 'Lazer', titulo: 'Dançar'), (chave: 'y', de: 'Você pediu', titulo: 'Anotar')]);
      expect([for (final t in l) t.chave], ['comida:Almoço', 'y']);
      expect(tarefasDoDia(ModoDia.corrido, _dados()).last.titulo, contains('5 minutos'));
    });
    test('feito e adiado somem; o que o app já viu também', () {
      final l = tarefasDoDia(ModoDia.normal, _dados());
      final m = MeuDia({'modo': 'normal', 'feitos': ['comida:Almoço'], 'adiados': ['treino']});
      expect([for (final t in m.restam(l)) t.chave], ['lazer']);
    });
  });

  group('Economia', () {
    final cafe = ProdutoPreco.deJson({'chave': 'cafe', 'nome': 'Café', 'medida': 'kg', 'historico': [{'mes': '2026-03', 'preco': 38}, {'mes': '2026-04', 'preco': 42}]});
    test('compara por quilo, no tamanho do pacote', () {
      expect(cafe.costume, 40);
      expect(cafe.tamanhoNormal, .5);
      expect(compararPreco(cafe, 24, .5), (nivel: 1, porMedida: 48.0, diferenca: 4.0));
      expect(compararPreco(cafe, 9, .25).nivel, -1);
      expect(compararPreco(cafe, 20.5, .5).nivel, 0);
    });
    test('tamanhos escritos como na embalagem', () {
      expect([for (final t in cafe.tamanhos) cafe.tamanhoEscrito(t)], ['250 g', '500 g', '1 kg', '2 kg', '5 kg']);
      final leite = ProdutoPreco.deJson({'chave': 'leite', 'nome': 'Leite', 'medida': 'litro', 'historico': []});
      expect(leite.tamanhoEscrito(12), 'Caixa com 12');
      expect(compararPreco(leite, 5, 1).nivel, 0);
    });
    test('o que acaba primeiro vem em cima; sem ritmo não chuta', () {
      Map<String, dynamic> a(String em, int dias) => {'tem': true, 'em': em, 'ritmo': {'quanto': 1000, 'de': '2026-04-01', 'ate': '2026-04-11', 'dias': dias, 'por_dia': 1000 / dias}};
      final l = oQueAcaba(Casa({'alimentos': {'arroz': a('2026-05-10', 20), 'leite': a('2026-05-10', 5), 'banana': {'tem': true, 'em': '2026-05-13'}, 'cafe': {...a('2026-05-01', 9), 'tem': false}}}), _hoje);
      expect([for (final x in l) (x.chave, quandoAcaba(x.dias))], [('leite', 'Acaba amanhã'), ('arroz', 'Dura mais 16 dias')]);
    });
    test('pôr na lista não diz que acabou', () {
      const casa = Casa({'alimentos': {'leite': {'tem': true, 'levar': true}, 'arroz': {'tem': false}, 'cafe': {'tem': true}}});
      expect(casa.paraComprar, ['leite', 'arroz']);
      expect(casa.faltando, ['arroz']);
    });
  });

  group('Meta de gasto', () {
    const c = ContaDaMeta(limite: 1500, gasto: 640, dia: 14, diasNoMes: 30);
    test('contas da meta', () {
      expect(c.sugerido, 1300);
      expect(c.ritmo.round(), 1371);
      expect(c.porSemana(1300), closeTo(660 / 17 * 7, .01));
      expect(c.folego(1300), Folego.atencao);
      expect(c.folego(1100), Folego.apertado);
      expect(c.folego(1450), Folego.tranquilo);
    });
    test('nunca abaixo do já gasto nem acima do limite', () {
      expect(c.mudar(650, -1), 650);
      expect(c.mudar(1500, 1), 1500);
      expect(const ContaDaMeta(limite: 300, gasto: 295, dia: 20, diasNoMes: 30).cabe, isFalse);
      expect(const ContaDaMeta(limite: 300, gasto: 100, dia: 30, diasNoMes: 30).porSemana(200), 100);
    });
    test('vai e volta do servidor', () {
      final m = MetaGasto.deJson('2026-05', {'envelope_id': 'e', 'alvo': 1300, 'destino': 'meta:1'})!;
      expect(m.fechar(20).json, {'envelope_id': 'e', 'alvo': 1300.0, 'destino': 'meta:1', 'separado': 20.0});
      expect(MetaGasto.deJson('2026-05', {}), isNull);
    });
  });

  group('Mente', () {
    test('texto de perigo abre a ajuda; conversa comum, não', () {
      for (final t in ['quero morrer', 'Não aguento mais viver', 'penso em suicídio', 'vontade de sumir', 'vou me matar', 'quero acabar com tudo']) {
        expect(pedeAjuda(t), isTrue, reason: t);
      }
      for (final t in ['marcar o dentista', 'a conta de luz sumiu', 'morri de rir', 'matar a saudade']) {
        expect(pedeAjuda(t), isFalse, reason: t);
      }
    });
    test('conversa uma vez, só depois de muitos dias difíceis', () {
      final ruins = [for (var i = 1; i <= 5; i++) _dia(i, Sente.cansaco)], hoje = DateTime(2026, 5, 6);
      expect(conversarSobreOsDias(ruins, hoje, null), isTrue);
      expect(conversarSobreOsDias(ruins, hoje, DateTime(2026, 5, 1)), isFalse);
      expect(conversarSobreOsDias(ruins, hoje, DateTime(2026, 4, 1)), isTrue);
      expect(conversarSobreOsDias([...ruins, _dia(6, Sente.bem)], hoje, null), isFalse);
      expect(conversarSobreOsDias(ruins.take(3).toList(), hoje, null), isFalse);
    });
    test('a pista do sono só aparece quando se repete', () {
      expect(pistaDoSono([_dia(1, Sente.tristeza, false)]), isNull);
      expect(pistaDoSono([_dia(1, Sente.tristeza, false), _dia(2, Sente.raiva, false), _dia(3, Sente.bem, true)]), contains('Nos 2 dias'));
      expect(pistaDoSono([_dia(1, Sente.tristeza, false), _dia(2, Sente.raiva, false), _dia(3, Sente.raiva, true), _dia(4, Sente.raiva, true)]), isNull);
    });
    test('horário de dormir passa da meia-noite', () {
      expect(horaEscrita(22 * 60), '22h');
      expect(horaEscrita(mudarHoraDeDormir(23 * 60 + 30, 60)), '0h30');
      expect(mudarHoraDeDormir(25 * 60, 30), 25 * 60);
    });
  });
}
