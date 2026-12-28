import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nosso_bolso_v3/core/providers/fotos_passeio_provider.dart';
import 'package:nosso_bolso_v3/core/providers/usuarios_provider.dart';
import 'package:nosso_bolso_v3/core/services/drive_fotos.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Perfil extends PerfilUsuarioNotifier {
  @override
  Future<Map<String, dynamic>?> build() async => {'id': 'u'};
}

class _Drive extends Fake implements DriveFotos {
  var recusa = false;
  final foram = <String>[], criadas = <String>[], mudadas = <String, String>{};
  @override
  Future<String> chave({bool perguntar = false}) async => recusa ? throw const ErroDrive('não') : 'k';
  @override
  Future<String> acharPasta(String chave, {String nome = 'Nosso Bolso', String? dentro}) async {
    criadas.add(dentro == null ? nome : '$dentro/$nome');
    return criadas.last;
  }

  @override
  Future<Map<String, String>> soltas(String chave, String pasta) async => {'velha': 'passeio-2026-05-03-10-00-00-001.jpg'};
  @override
  Future<void> mudarDePasta(String chave, String foto, {required String de, required String para}) async => mudadas[foto] = para;
  @override
  Future<String> mandar(String chave, String pasta, String nome, Uint8List foto) async {
    foram.add('$pasta/$nome');
    return 'x';
  }
}

void main() {
  test('a pasta sai do nome da foto', () {
    expect(pastasDaFoto('passeio-2026-12-27-22-58-58-687.jpg'), ('2026-12 Dezembro', 'Outras fotos'));
    expect(pastasDaFoto('passeio-2027-01-02-08-00-00-001-bicicleta.jpg'), ('2027-01 Janeiro', 'Bicicleta'));
    expect(pastasDaFoto('passeio-2027-03-02-08-00-00-001-corda.jpg'), ('2027-03 Março', 'Pular corda'));
    expect(pastasDaFoto('outra.jpg'), ('Sem data', 'Outras fotos'));
  });

  test('oferece o Drive só com foto e sem resposta; ligar manda a que já existe', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    final pasta = await Directory.systemTemp.createTemp('fotos'), drive = _Drive();
    final c = ProviderContainer(overrides: [
      pastaDasFotosProvider.overrideWithValue(() async => pasta),
      driveProvider.overrideWithValue(drive),
      perfilUsuarioLogadoProvider.overrideWith(_Perfil.new),
    ]);
    addTearDown(() async {
      c.dispose();
      await pasta.delete(recursive: true);
    });
    await c.read(perfilUsuarioLogadoProvider.future);
    c.listen(fotosPasseioProvider, (_, __) {});
    bool oferta() => c.read(fotosPasseioProvider).value!.ofertar;
    final n = c.read(fotosPasseioProvider.notifier);
    await c.read(fotosPasseioProvider.future);
    expect(oferta(), false);
    await n.guardar(Uint8List.fromList([1]));
    expect(oferta(), true);
    drive.recusa = true;
    expect(await n.ligar(true), 'não');
    expect(oferta(), true); // não deu: a pergunta continua
    await n.agoraNao();
    expect(oferta(), false);
    await n.guardar(Uint8List.fromList([2]), tipo: 'bicicleta');
    expect(oferta(), false); // não insiste
    drive.recusa = false;
    expect(await n.ligar(true), null);
    expect(drive.foram.length, 2);
    expect(drive.foram.map((f) => f.split('/')[2]).toSet(), {'Bicicleta', 'Outras fotos'});
    expect(drive.criadas.toSet().length, drive.criadas.length - 1); // só a principal é procurada duas vezes
    expect(drive.mudadas, {'velha': 'Nosso Bolso/2026-05 Maio/Outras fotos'});
    await n.ligar(false);
    expect(oferta(), false); // desligou por querer
  });
}
