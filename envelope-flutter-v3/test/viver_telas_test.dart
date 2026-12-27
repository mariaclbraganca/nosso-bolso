import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nosso_bolso_v3/core/plano/contas_proximas.dart' show mesDoDia;
import 'package:nosso_bolso_v3/core/providers/envelopes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/metas_provider.dart';
import 'package:nosso_bolso_v3/core/providers/orcamento_mes_provider.dart';
import 'package:nosso_bolso_v3/core/providers/seu_dia_provider.dart';
import 'package:nosso_bolso_v3/core/providers/transacoes_provider.dart';
import 'package:nosso_bolso_v3/core/services/aparelho_cuidar.dart';
import 'package:nosso_bolso_v3/core/services/economia_api.dart';
import 'package:nosso_bolso_v3/core/viver/economia.dart';
import 'package:nosso_bolso_v3/core/viver/meta_gasto.dart';
import 'package:nosso_bolso_v3/screens/cuidar/pecas/tela_simples.dart' show TelaSimples;
import 'package:nosso_bolso_v3/screens/economia/economia_tela.dart';
import 'package:nosso_bolso_v3/screens/mente/mente_screen.dart';
import 'package:nosso_bolso_v3/screens/meta_gasto/meta_escolher.dart';
import 'package:nosso_bolso_v3/screens/meta_gasto/meta_fim.dart';
import 'package:nosso_bolso_v3/screens/viver/curtir_telas.dart';
import 'package:nosso_bolso_v3/screens/viver/seu_dia_cartao.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

class _Economia extends EconomiaApi {
  final metas = <String, MetaGasto>{};
  @override
  Future<Precos> precos() async => lerPrecos({
        'produtos': [
          {'chave': 'cafe', 'nome': 'Café', 'medida': 'kg', 'historico': [{'mes': '2026-03', 'preco': 38}, {'mes': '2026-04', 'preco': 42}]},
        ],
        'mes': [{'nome': 'Arroz', 'pagou': 25, 'costume': 27}, {'nome': 'Carne', 'pagou': 88, 'costume': 79}],
        'economia': -7,
      });
  @override
  Future<MetaGasto?> meta(String mes) async => metas[mes];
  @override
  Future<void> guardarMeta(MetaGasto m) async => metas[m.mes] = m;
  @override
  Future<void> apagarMeta(String mes) async => metas.remove(mes);
}

final _agora = DateTime.now(), _mes = mesDoDia(_agora);
String get _hojeTexto => '$_mes-${_agora.day.toString().padLeft(2, '0')}';
Map<String, dynamic> _compra(String env, double v, [String? data]) => {'id': '$env$v$data', 'tipo': 'despesa', 'envelope_id': env, 'valor': v, 'data': data ?? '$_mes-01'};

Future<void> _abrir(WidgetTester t, Widget tela, ApiFalsa api, {_Economia? eco, double largura = 390, double texto = 1, List<Map<String, dynamic>> contas = const [], List<Map<String, dynamic>> compras = const [], AparelhoFalso? aparelho}) async {
  await t.pumpWidget(const SizedBox()); // cada abertura começa do zero
  await abrirJejum(t, api, largura: largura, texto: texto, tela: tela, mais: [
      economiaApiProvider.overrideWithValue(eco ?? _Economia()),
      aparelhoProvider.overrideWithValue(aparelho ?? AparelhoFalso()),
      contasDoMesTodasProvider.overrideWithValue(contas),
      metasProvider.overrideWith((ref) async => [{'_id': 'm1', 'nome': 'Viagem para a praia', 'valor_meta': 3000, 'valor_atual': 600}]),
      envelopesProvider.overrideWith((ref) => Stream.value(const [
            {'id': 'mer', 'nome_envelope': 'Supermercado', 'valor_planejado': 1500},
            {'id': 'laz', 'nome_envelope': 'Lazer', 'valor_planejado': 200},
            {'id': 'res', 'nome_envelope': 'Reserva de emergência', 'valor_planejado': 100, 'natureza': 'reserva'},
          ])),
      transacoesStreamProvider.overrideWith((ref) => Stream.value(compras)),
      orcamentoMesProvider.overrideWith((ref, mes) async => {}),
      estimativasMesProvider.overrideWith((ref, mes) async => {}),
    ]);
}

Widget get _dia => const Scaffold(body: SafeArea(child: SingleChildScrollView(padding: EdgeInsets.all(16), child: SeuDia())));

Future<void> _voltar(WidgetTester t) async {
  Navigator.of(t.element(find.byType(TelaSimples).last)).pop();
  await assentar(t);
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR'));

  testWidgets('Seu dia: pergunta, uma coisa por vez, difícil só com o essencial', (t) async {
    final api = ApiFalsa(p: respondido())..casaTem = casaCheia();
    await _abrir(t, _dia, api, contas: [{'id': 'c1', 'nome': 'Internet', 'mes': _mes, 'dia_vencimento': _agora.day, 'vencimento': _hojeTexto, 'pago': false}]);
    await tocar(t, find.text('Dia difícil'));
    expect(find.text('O que fazer agora'), findsOneWidget);
    expect(find.text('Falar com o Rabbit'), findsOneWidget);
    await tocar(t, find.text('Já fiz'));
    expect(find.text('Pagar a conta: Internet'), findsOneWidget);
    await tocar(t, find.text('Deixar para amanhã'));
    expect(find.text('Por hoje é só isso'), findsOneWidget);
    expect((api.ultima('dia') as (String, Map)).$2['seu_dia']['modo'], 'dificil');
  });

  testWidgets('Lazer: ideia vai para o dia; sonho novo é guardado', (t) async {
    final api = ApiFalsa(p: respondido());
    await _abrir(t, const CurtirTela(), api, compras: [_compra('laz', 50)]);
    await tocar(t, find.text('Ver o dinheiro para lazer'));
    expect(find.textContaining('150,00'), findsOneWidget);
    await _voltar(t);
    await tocar(t, find.text('Ver os sonhos da família'));
    expect(find.text('Viagem para a praia'), findsOneWidget);
  });

  testWidgets('Economia: preço comparado e item na lista', (t) async {
    final antes = _agora.subtract(const Duration(days: 4)).toIso8601String().substring(0, 10);
    final api = ApiFalsa(p: respondido())
      ..casaTem = casaCheia(mais: {'cafe': {'tem': true, 'em': antes, 'ritmo': {'quanto': 500, 'de': '2026-01-01', 'ate': '2026-01-06', 'dias': 5, 'por_dia': 100}}});
    await _abrir(t, const EconomiaTela(), api);
    await tocar(t, find.text('Ver o que vai acabar'));
    expect(find.text('Acaba amanhã'), findsOneWidget);
    await tocar(t, find.text('Pôr na lista'));
    expect(api.ultima('alimentos'), {'cafe': {'levar': true}});
    expect(find.text('Tirar da lista'), findsOneWidget);
    await _voltar(t);
    await tocar(t, find.text('Ver quanto economizamos'));
    expect(find.text('As compras do mês saíram mais caras'), findsOneWidget);
    await _voltar(t);
    await tocar(t, find.text('Saber se o preço está bom'));
    await tocar(t, find.text('Café'));
    for (final k in ['2', '4', '0', '0']) {
      await tocar(t, find.text(k));
    }
    await tocar(t, find.text('Ver'));
    expect(find.text('Está mais caro que o normal'), findsOneWidget);
    expect(find.textContaining('4,00 a mais'), findsOneWidget);
  });

  testWidgets('Meta de gasto: escolhe, guarda e no fim pergunta antes de separar', (t) async {
    final eco = _Economia();
    await _abrir(t, const EscolherGastoTela(), ApiFalsa(p: respondido()), eco: eco, compras: [_compra('mer', 300)]);
    expect(find.text('Reserva de emergência'), findsNothing);
    await tocar(t, find.text('Supermercado'));
    await tocar(t, find.text('Continuar'));
    await tocar(t, find.text('Viagem para a praia'));
    await tocar(t, find.text('Começar esta meta'));
    expect(eco.metas[_mes]!.json, {'envelope_id': 'mer', 'alvo': 1300.0, 'destino': 'meta:m1'});
    expect(find.text('Como está a minha meta'), findsOneWidget);
    await _abrir(t, FimDaMetaTela(MetaGasto(mes: _mes, envelopeId: 'mer', alvo: 1300)), ApiFalsa(p: respondido()), eco: eco, compras: [_compra('mer', 1200), _compra('laz', 260)]);
    expect(find.text('Antes de separar'), findsOneWidget);
    await tocar(t, find.text('Não separar nada'));
    expect(eco.metas[_mes]!.separado, 0);
  });

  testWidgets('Mente: diz como está, guarda preocupação e o texto de perigo abre a ajuda', (t) async {
    final api = ApiFalsa(p: respondido()), ap = AparelhoFalso(fala: 'quero morrer');
    await _abrir(t, const MenteScreen(), api, aparelho: ap);
    await tocar(t, find.text('Dizer como estou agora'));
    await tocar(t, find.text('Com ansiedade'));
    expect((api.ultima('dia') as (String, Map)).$2['mente'], {'s': 'ansiedade'});
    await tocar(t, find.text('Tirar uma preocupação da cabeça'));
    await tocar(t, find.text('Falar'));
    await tocar(t, find.text('Continuar'));
    expect(find.text('Ligar para 188'), findsOneWidget);
    expect(api.nomes, isNot(contains('perfil')));
    await _voltar(t);
    await t.enterText(find.byType(TextField), 'marcar o dentista');
    await tocar(t, find.text('Continuar'));
    await tocar(t, find.text('Me lembrar amanhã de manhã'));
    final l = (api.ultima('perfil') as Map)['mente']['lembrar'] as List;
    expect(l.single['t'], 'marcar o dentista');
    expect(find.text('Acalmar a mente'), findsOneWidget);
  });

  for (final (largura, texto) in const [(390.0, 1.0), (320.0, 1.5)]) {
    testWidgets('Telas novas cabem em $largura com letra $texto', (t) async {
      if (pastaFotos.isNotEmpty) await t.runAsync(carregarLetras);
      var n = 0;
      Future<void> f(String nome) async {
        expect(t.takeException(), isNull, reason: nome);
        if (pastaFotos.isNotEmpty) await foto(t, '${texto == 1 ? 'n' : 'p'}${(n++).toString().padLeft(2, '0')}_$nome');
      }

      final api = ApiFalsa(p: {...respondido(), 'mente': {'boas': ['Descansei', 'Ri de alguma coisa'], 'comb': {'ajuda': ['Silêncio', 'Música']}}}, d: [
        for (var i = 1; i < 6; i++) {'data': diaTexto(i), 'mente': {'s': i == 3 ? 'bem' : 'cansaco', 'dormiu': i == 3}},
      ])..casaTem = casaCheia();
      final eco = _Economia()..metas[_mes] = MetaGasto(mes: _mes, envelopeId: 'mer', alvo: 1300);
      Future<void> abre(Widget w) => _abrir(t, w, api, eco: eco, largura: largura, texto: texto, compras: [_compra('mer', 640), _compra('laz', 50)]);
      Future<void> vai(String botao, String nome) async {
        await tocar(t, find.text(botao));
        await f(nome);
      }

      await abre(_dia);
      await f('dia_pergunta');
      await vai('Dia normal', 'dia_normal');
      await vai('Por que isto agora?', 'dia_porque');
      await _voltar(t);
      await vai('Ver o dia todo', 'dia_todo');
      await abre(const CurtirTela());
      await f('curtir');
      await vai('Ter uma ideia para agora', 'ideia_filtro');
      await vai('Mostrar uma ideia', 'ideia');
      await abre(const CurtirTela());
      await vai('Ver o dinheiro para lazer', 'lazer');
      await _voltar(t);
      await vai('Ver os sonhos da família', 'sonhos');
      await vai('Anotar um sonho novo', 'sonho_novo');
      await abre(const EconomiaTela());
      await f('economia');
      await vai('Ver quanto economizamos', 'economia_mes');
      await _voltar(t);
      await vai('Saber se o preço está bom', 'produto');
      await vai('Café', 'preco');
      await vai('Outro tamanho', 'preco_outro');
      await tocar(t, find.text('500 g'));
      for (final k in ['2', '4', '0', '0']) {
        await tocar(t, find.text(k));
      }
      await vai('Ver', 'preco_resposta');
      await abre(const EscolherGastoTela());
      await f('meta_escolher');
      await vai('Ver a meta que já começou', 'meta_ver');
      await vai('Mudar a meta', 'meta_valor');
      await vai('Continuar', 'meta_destino');
      await abre(FimDaMetaTela(MetaGasto(mes: _mes, envelopeId: 'mer', alvo: 1300)));
      await f('meta_fim');
      await abre(const MenteScreen());
      await f('mente');
      await vai('Ver tudo o que o Rabbit faz', 'mente_tudo');
      await vai('Tirar uma preocupação da cabeça', 'mente_tira');
      await _voltar(t);
      await vai('Me preparar para dormir', 'mente_sono');
      await vai('Começar agora', 'mente_sono_passo');
      await _voltar(t);
      await _voltar(t);
      await vai('Guardar uma coisa boa', 'mente_boas');
      await _voltar(t);
      await vai('Ver como foram meus dias', 'mente_dias');
      await vai('Mostrar em uma consulta', 'mente_mostrar');
      await _voltar(t);
      await _voltar(t);
      await vai('Preparar meu combinado', 'mente_combinado');
      await _voltar(t);
      await vai('Ajudar uma pessoa da casa', 'mente_ajudar');
      await _voltar(t);
      await vai('Preciso de ajuda agora', 'mente_ajuda');
      await abre(const MenteScreen());
      await vai('Dizer como estou agora', 'mente_sente');
      await vai('Com a mente acelerada', 'mente_acelerado');
      await abre(const MenteScreen());
      await vai('Acalmar a mente', 'mente_calma');
      await vai('Prestar atenção em volta', 'mente_volta');
      await _voltar(t);
      await vai('Respirar comigo', 'mente_ar');
      await _voltar(t);
      await abre(const MenteScreen());
      if (find.text('Posso falar uma coisa com você?').evaluate().isNotEmpty) await vai('Posso falar uma coisa com você?', 'mente_seguidos');
    });
  }
}
