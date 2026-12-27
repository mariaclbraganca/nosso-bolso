import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/extra_provider.dart';
import 'package:nosso_bolso_v3/core/services/paginas_celular.dart';
import 'apoio_treino.dart';

class _Celular extends PaginasCelular {
  _Celular([Iterable<String> tem = const []]) : tem = {...tem};
  final Set<String> tem;
  Map<String, dynamic>? pagina;
  @override
  Future<String> pasta(String dono) async => '/$dono';
  @override
  Future<Map<String, dynamic>> guardada(String dono) async => {...?pagina};
  @override
  Future<void> guardar(String dono, Map<String, dynamic> c) async => pagina = c;
  @override
  Future<List<String>> faltam(String dono, List<String> nomes) async => [for (final n in nomes) if (!tem.contains(n)) n];
  @override
  Future<void> guardarArquivo(String dono, String nome, List<int> dados) async => tem.add(nome);
}

const _pagina = {'titulo': 'Página X', 'sub': 'Teste', 'pagina': '<p>x</p>', 'arquivos': ['a.mp4', 'b.ogg', '../fora.mp4', 'c.webp']};

class _SemRede extends ApiFalsa {
  _SemRede() : super(p: treinando());
  @override
  Future<Map<String, dynamic>> extra() async => throw Exception('sem internet');
}

void main() {
  test('Baixa só o que falta e recusa nome de arquivo estranho', () async {
    final p = const PaginaExtra('x', _pagina), c = _Celular(['a.mp4']), passos = <(int, int)>[];
    expect(p.arquivos, ['a.mp4', 'b.ogg', 'c.webp']);
    await prepararPagina(ApiFalsa(), c, p, (a, b) => passos.add((a, b)));
    expect(c.tem, {'a.mp4', 'b.ogg', 'c.webp'});
    expect((passos.first, passos.last), ((1, 3), (3, 3)));
  });

  testWidgets('Sem página liberada não aparece nada; com ela, um botão', (t) async {
    await abrirTreino(t, ApiFalsa(p: treinando()), mais: [paginasCelularProvider.overrideWithValue(_Celular())]);
    expect(find.text('Página X'), findsNothing);
    await fechar(t);
    final api = ApiFalsa(p: treinando())..extraTem = _pagina;
    await abrirTreino(t, api, mais: [paginasCelularProvider.overrideWithValue(_Celular())]);
    expect(find.text('Página X'), findsOneWidget);
    await tocar(t, find.text('Página X'));
    await assentar(t);
    expect(find.text('Preparando os vídeos e a voz'), findsNothing);
    expect(api.nomes, isNot(contains('dia'))); // nada vai para o dia, que conta para a casa
    await fechar(t);
  });

  testWidgets('Sem internet abre a que já estava no celular', (t) async {
    await abrirTreino(t, _SemRede(), mais: [paginasCelularProvider.overrideWithValue(_Celular()..pagina = {..._pagina})]);
    expect(find.text('Página X'), findsOneWidget);
    await fechar(t);
  });
}
