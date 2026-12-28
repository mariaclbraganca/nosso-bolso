import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/fotos_passeio_provider.dart';
import '../../sheets/comum.dart' show avisar;
import '../exercicios/folhas_treino.dart' show abrirEndereco;
import '../exercicios/ultrax_fala.dart';
import '../pecas/tela_simples.dart';
import 'foto_desafio.dart' show tirarFotoDoPasseio;

/// Onde as fotos dos passeios estão: neste celular e, se quiser, no Drive.
class FotosPasseioTela extends ConsumerStatefulWidget {
  const FotosPasseioTela({super.key});

  @override
  ConsumerState<FotosPasseioTela> createState() => _FotosPasseioTelaState();
}

class _FotosPasseioTelaState extends ConsumerState<FotosPasseioTela> {
  var _indo = false;

  Future<void> _fazer(Future<String?> Function() f, String certo) async {
    setState(() => _indo = true);
    final erro = await f();
    if (mounted) setState(() => _indo = false);
    avisar(erro ?? certo, erro: erro != null);
  }

  @override
  Widget build(BuildContext context) {
    final e = ref.watch(fotosPasseioProvider).valueOrNull, n = ref.read(fotosPasseioProvider.notifier);
    if (e == null) return const TelaSimples('Fotos dos passeios', filhos: [Center(child: CircularProgressIndicator())]);
    final faltam = e.fotos.where((f) => !f.noDrive).length;
    return TelaSimples('Fotos dos passeios', filhos: [
      FalaUltrax(e.fotos.isEmpty ? 'Nenhuma foto ainda. Tire uma no próximo passeio.' : 'As suas fotos estão aqui. Só você vê esta tela.'),
      CartaoCuidar(filhos: [
        Chave('Guardar no meu Google Drive', e.drive ? 'Vão para a pasta Nosso Bolso, separadas por mês e por exercício.' : 'Desligado: as fotos ficam só neste celular.',
            ligada: e.drive, onMudou: _indo ? (_) {} : (v) => _fazer(() => n.ligar(v), v ? 'Ligado. As fotos estão no Google Drive.' : 'Desligado. O que já foi continua no Google Drive.')),
        if (_indo) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
        if (e.drive && faltam > 0 && !_indo) BotaoLargo(faltam == 1 ? 'Mandar 1 foto que falta' : 'Mandar $faltam fotos que faltam', onTap: () => _fazer(n.mandarPendentes, 'Tudo no Google Drive.')),
        if (e.drive && e.pasta.isNotEmpty) BotaoLargo('Abrir a pasta no Google Drive', onTap: () => abrirEndereco('https://drive.google.com/drive/folders/${e.pasta}')),
        Text('O aplicativo só mexe nas fotos que ele mesmo guardou lá. Ninguém da casa abre a sua pasta.', style: apoio),
      ]),
      BotaoLargo('Tirar uma foto agora', onTap: () => tirarFotoDoPasseio(ref)),
      const SizedBox(height: 14),
      for (final f in e.fotos)
        CartaoCuidar(filhos: [
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(f.caminho), semanticLabel: 'Foto de passeio', width: double.infinity, fit: BoxFit.fitWidth, cacheWidth: 900, errorBuilder: (_, __, ___) => Text('A foto não abriu', style: apoio))),
          const SizedBox(height: 8),
          Text(f.noDrive ? 'Neste celular e no Google Drive' : 'Só neste celular', style: forte),
          LinkCuidar('Apagar deste celular', onTap: () async {
            final volta = await n.apagar(f.caminho);
            avisar(f.noDrive ? 'Apagada deste celular. A do Google Drive continua lá.' : 'Foto apagada.', desfazer: volta);
          }),
        ]),
    ]);
  }
}
