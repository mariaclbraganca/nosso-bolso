import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

/// Imagens do registro com IA, para comparar com a prévia. Só com FOTOS definido.
void main() {
  const biscoito = {
    'nome': 'biscoito de queijo', 'plural': 'biscoitos de queijo', 'quantidade': 5, 'conta': true, 'cada': 30, 'varia': true, 'tamanhos': [20, 30, 45],
    'chave': '', 'kcal': 363, 'estimada': true, 'parecido': 'Pão, de queijo, assado', 'grupo': 'graos', 'contem': ['leite', 'ovo'],
  };
  testWidgets('fotos do registro com IA', (t) async {
    await t.runAsync(carregarLetras);
    final api = ApiFalsa(p: respondido(comida: {'kcal': true}), d: [{'data': diaTexto(), 'refeicoes': <dynamic>[]}])
      ..casaTem = casaCheia()
      ..texto = {'leu': true, 'itens': [biscoito]};
    final c = await abrirComida(t, api);
    t.view.physicalSize = const Size(390, 1500);
    Future<void> escrever(String x) async {
      c.read(telaComidaProvider.notifier).state = TelaComida.hoje;
      c.read(pratoProvider.notifier).state = null;
      await assentar(t);
      await tocar(t, find.text('Registrar').last);
      await tocar(t, find.text('Escrever'));
      await t.enterText(find.byType(TextField), x);
      if (x.startsWith('5')) await foto(t, '1-escrever');
      await tocar(t, find.text('Continuar'));
      await assentar(t);
    }

    await escrever('5 biscoitos de queijo, tamanho padrão');
    await foto(t, '2-tamanho');
    await tocar(t, find.text('Médio: perto de 30 g'));
    await assentar(t);
    await foto(t, '3-conferir');
    await tocar(t, find.text('Guardar'));
    await assentar(t);
    await foto(t, '4-hoje');
    api.texto = {'leu': true, 'itens': [{'nome': 'xilofone', 'plural': 'xilofones', 'quantidade': 3, 'conta': true}]};
    await escrever('3 xilofones');
    await foto(t, '5-nao-conheco');
    api.texto = {'leu': false, 'itens': []};
    await escrever('arroz e 5 biscoitos de queijo');
    await foto(t, '6-sem-ia');
  }, skip: pastaFotos.isEmpty);
}
