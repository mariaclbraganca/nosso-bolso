import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nosso_bolso_v3/core/plano/cupom_foto.dart';
import 'package:nosso_bolso_v3/core/services/aparelho_cuidar.dart';
import 'package:nosso_bolso_v3/core/services/cupom_foto_service.dart';
import 'package:nosso_bolso_v3/screens/compras/conferir_cupom.dart';
import 'package:nosso_bolso_v3/screens/compras/foto_cupom.dart';
import 'package:nosso_bolso_v3/ui/theme/nb_theme.dart';

final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');
final _hoje = DateTime(2026, 1, 20);

Map<String, dynamic> _resposta({Object? total = 30.0, bool cortado = false, Object? data = '2026-01-10', Object? forma = 'credito'}) => {
      'supermercado': 'Mercado Teste', 'data_compra': data, 'valor_total': total, 'forma_pagamento': forma, 'cortado': cortado,
      'itens': [
        {'nome_original': 'ARROZ 5KG', 'nome_padronizado': 'Arroz', 'quantidade': 1, 'valor_total_item': 20},
        {'nome_original': 'FEIJAO', 'quantidade': 'x', 'valor_total_item': 10},
        {'quantidade': 1}, 'lixo',
      ],
    };

class _Camera extends AparelhoCuidar {
  const _Camera();
  @override
  Future<XFile?> fotografar({bool galeria = false, double largura = 1280}) async => XFile.fromData(_png, path: 'cupom.png', mimeType: 'image/png');
}

class _Leitor extends CupomFotoService {
  _Leitor(this.respostas);
  final List<CupomLido?> respostas;
  final partes = <int>[];
  @override
  Future<CupomLido?> ler(List<FotoCupom> fotos) async {
    partes.add(fotos.length);
    return respostas.removeAt(0);
  }
}

Future<void> _abrir(WidgetTester t, _Leitor leitor, {FotoCupomSheet tela = const FotoCupomSheet()}) async {
  t.view.physicalSize = const Size(320, 640);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 1.5;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.pumpWidget(ProviderScope(
    overrides: [aparelhoProvider.overrideWithValue(const _Camera()), cupomFotoProvider.overrideWithValue(leitor)],
    child: MaterialApp(theme: nossoBolsoTheme(), home: Scaffold(body: tela)),
  ));
}

Future<void> _tocar(WidgetTester t, String texto) async {
  await t.ensureVisible(find.text(texto));
  await t.pump();
  await t.tap(find.text(texto));
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
  expect(t.takeException(), isNull);
}

void main() {
  String rs(double v) => v.toStringAsFixed(2);

  test('Resposta torta da IA não quebra e linha vazia fica de fora', () {
    final c = CupomLido.de(_resposta(), _hoje);
    expect((c.itens.length, c.soma, c.total, c.forma, c.data), (2, 30.0, 30.0, 'credito', DateTime(2026, 1, 10)));
    final torto = CupomLido.de({'itens': 'nada', 'valor_total': 'x', 'supermercado': 3}, _hoje);
    expect((torto.itens.length, torto.total, torto.loja, torto.data), (0, 0.0, '', null));
    expect(CupomLido.de(_resposta(data: '2027-01-10', forma: 'dinheiro'), _hoje).data, isNull, reason: 'data no futuro');
    expect(CupomLido.de(_resposta(forma: 'dinheiro'), _hoje).forma, isNull);
  });

  test('Avisa quando falta total, falta papel ou a soma não bate', () {
    final c = CupomLido.de(_resposta(), _hoje);
    expect(c.aviso(30, rs), isNull);
    expect(c.aviso(0, rs), contains('Não achei o total'));
    expect(c.aviso(25, rs), contains('somam 30.00'));
    expect(CupomLido.de(_resposta(cortado: true), _hoje).aviso(30, rs), contains('falta um pedaço'));
  });

  test('Vai para o servidor o total conferido, não a soma', () {
    final m = CupomLido.de(_resposta(), _hoje).extraido(loja: ' ', data: DateTime(2026, 1, 9), total: 25);
    expect((m['valor_total'], m['data_compra'], m['supermercado']), (25.0, '2026-01-09', 'Compra'));
    final p = pedidoDoCupom([(tipo: 'image/jpeg', bytes: Uint8List(3)), (tipo: 'image/png', bytes: Uint8List(3))]);
    expect(((p['contents'] as List).single['parts'] as List).length, 3);
  });

  testWidgets('Foto em partes, falha sem perder as fotos e conferência', (t) async {
    final leitor = _Leitor([null, CupomLido.de(_resposta(total: 25), _hoje)]);
    await _abrir(t, leitor);
    await _tocar(t, 'Tirar foto');
    await _tocar(t, 'Tirar outra parte');
    expect(find.text('Parte 2'), findsOneWidget);
    await _tocar(t, 'Ler o cupom');
    expect(find.textContaining('Não consegui ler'), findsOneWidget);
    expect(find.text('Parte 2'), findsOneWidget);
    await _tocar(t, 'Ler o cupom');
    expect(leitor.partes, [2, 2]);
    expect(find.byType(ConferirCupom), findsOneWidget);
    expect(find.text('Mercado Teste'), findsOneWidget);
    expect(find.textContaining('Os itens que li somam'), findsOneWidget);
    expect(find.text('2 ITENS LIDOS'), findsOneWidget);
    await _tocar(t, 'Voltar para as fotos');
    expect(find.text('Parte 1'), findsOneWidget);
  });

  testWidgets('Quando a Receita não acha a nota, diz o motivo e deixa tentar de novo', (t) async {
    await _abrir(t, _Leitor([]), tela: const FotoCupomSheet(motivo: 'Não consegui buscar esta nota no site da Receita.', qrUrl: 'https://x.gov.br/a'));
    expect(find.textContaining('A foto do papel resolve'), findsOneWidget);
    expect(find.text('Tentar pelo código de novo'), findsOneWidget);
    expect(find.text('Digitar a compra'), findsOneWidget);
  });
}
