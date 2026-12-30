import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/screens/cuidar/alimentacao/navegacao.dart';
import 'apoio_comida.dart';
import 'apoio_fotos.dart';

/// Imagens do cupom, para comparar com a prévia. Só com FOTOS definido.
void main() {
  testWidgets('fotos do cupom', (t) async {
    await t.runAsync(carregarLetras);
    final api = ApiFalsa(p: respondido(comida: {'kcal': true}), d: [{'data': diaTexto(), 'refeicoes': <dynamic>[]}])..casaTem = casaCheia();
    final c = await abrirComida(t, api);
    Future<void> fotografar(List itens, {List fora = const []}) async {
      api.foto = {'leu': true, 'itens': {}, 'gramas': {}, 'outros': [], 'cupom': {'data': diaTexto(), 'hora': '08:10', 'itens': itens, 'fora': fora}};
      c.read(telaComidaProvider.notifier).state = TelaComida.registrar;
      await assentar(t);
      await tocar(t, find.text('Fotografar o prato ou o cupom'));
      await tocar(t, find.text('Abrir a câmera'));
      await assentar(t);
      t.view.physicalSize = const Size(390, 1000);
      await assentar(t);
    }

    const biscoito = {'nome': 'biscoito de queijo', 'gramas': 140, 'quantidade': 1};
    c.read(telaComidaProvider.notifier).state = TelaComida.registrar;
    await assentar(t);
    await foto(t, 'app-1-registrar');
    await fotografar(const [biscoito]);
    await foto(t, 'app-2-comeu-tudo');
    await fotografar(const [biscoito, {'nome': 'banana', 'gramas': 180}, {'nome': 'coxinha'}, {'nome': 'arroz', 'gramas': 5000}], fora: const ['detergente']);
    await tocar(t, find.text('Banana'));
    await foto(t, 'app-4-varios');
    await fotografar(const []);
    await foto(t, 'app-5-caiu');
  }, skip: pastaFotos.isEmpty);
}
