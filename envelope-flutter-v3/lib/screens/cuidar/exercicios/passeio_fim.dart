import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/caminhada.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../sheets/comum.dart' show avisar;
import '../mural/foto_desafio.dart';
import '../mural/oferta_drive.dart';
import '../pecas/tela_simples.dart';
import 'acoes_treino.dart';
import 'navegacao.dart' show IrTreino;
import 'passeio_caminho.dart';
import 'passeio_mes.dart';
import 'ultrax_fala.dart';

/// Terminou: já está guardado. Daqui em diante tudo é opcional.
class PasseioFim extends ConsumerStatefulWidget {
  const PasseioFim(this.m, this.minutos, this.c, {super.key});
  final MeuTreino m;
  final int minutos;
  final Caminhada c;

  @override
  ConsumerState<PasseioFim> createState() => _PasseioFimState();
}

class _PasseioFimState extends ConsumerState<PasseioFim> {
  static const _como = {'leve': ('Foi leve', 'Na próxima, ofereço 5 minutos a mais.'), 'medida': ('Na medida', 'Na próxima, fica igual.'), 'pesado': ('Foi pesado', 'Na próxima, ofereço menos tempo.')};
  var _foi = '', _fotografou = false;

  void _sair() {
    ref.irHoje();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c, min = widget.minutos;
    if (min == 0) {
      return TelaSimples('Ficou para depois', filhos: [
        const FalaUltrax('Tudo bem parar agora. Quando quiser, a gente sai de novo.'),
        BotaoLargo('Voltar', tipo: TipoBotao.principal, onTap: _sair),
      ]);
    }
    return TelaSimples(c.bike ? 'Pedalada terminada' : 'Caminhada terminada', filhos: [
      FalaCuidar.sweet('Você ${c.bike ? 'pedalou' : 'andou'} $min ${min == 1 ? 'minuto' : 'minutos'}. ${c.emCasa ? 'Mexer o corpo já valeu.' : 'Sair de casa já valeu.'}', humor: UnicornMood.celebrate),
      CartaoCuidar(titulo: 'Como foi?', filhos: [
        Fichas({for (final e in _como.entries) e.key: e.value.$1}, marcadas: [_foi], onTap: (k) {
          setState(() => _foi = k);
          ref.comoFoiCaminhada(ref.read(meuTreinoProvider) ?? widget.m, k, c.emCasa ? null : proximoTempo(c.minutos, k, bike: c.bike), bike: c.bike);
        }),
        if (_foi.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(c.emCasa ? 'Anotado.' : _como[_foi]!.$2, style: apoio)),
      ]),
      if (c.quem.isNotEmpty) const CartaoCuidar(titulo: 'Passeio em família', filhos: [Text('Quem foi junto recebe este passeio no próprio dia. Se alguém não foi, a pessoa mesma tira.', style: TextStyle(fontSize: 16))]),
      if (c.marca) CartaoCaminho(bike: c.bike),
      if (!c.emCasa) ...[
        BotaoLargo('Guardar uma foto do passeio', onTap: () async {
          if (await tirarFotoDoPasseio(ref) == null) return;
          if (mounted) setState(() => _fotografou = true);
          avisar('Foto guardada. Ela está em Exercícios, Fotos dos passeios.');
        }),
        if (_fotografou) const OfertaDrive(),
        BotaoLargo('Foto de onde cheguei, para o mural', onTap: () => abrirTela(context, const FotoDesafio('chegada'))),
      ],
      if (!c.emCasa) BotaoLargo('Ver meus passeios do mês', onTap: () => abrirTela(context, const PasseiosDoMes())),
      BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: _sair),
      const Nota('Não mostro calorias nem comparo com ninguém da casa.'),
    ]);
  }
}
