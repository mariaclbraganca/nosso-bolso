import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/exercicio/corda.dart';
import '../../../../core/providers/treino_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../mural/foto_desafio.dart';
import '../../pecas/tela_simples.dart';
import '../acoes_treino.dart';
import '../navegacao.dart';
import '../pecas_treino.dart' show BarraProgresso;
import '../ultrax_fala.dart';
import 'cena_corda.dart';
import 'corda_tela.dart';
import 'mapa_corda.dart';

typedef ResultadoCorda = ({Corda antes, int ganhas, int segundos, bool semPulo});

/// As estrelas da vez, o lugar novo e como foi.
class FimCorda extends ConsumerStatefulWidget {
  const FimCorda(this.r, {super.key});
  final ResultadoCorda r;

  @override
  ConsumerState<FimCorda> createState() => _FimCordaState();
}

class _FimCordaState extends ConsumerState<FimCorda> {
  static const _como = {
    'leve': ('Foi leve', 'Na próxima, pulo um pouco mais longo.'),
    'medida': ('Na medida', 'Na próxima, fica igual.'),
    'pesado': ('Foi pesado', 'Na próxima, pulo mais curto e descanso maior.'),
  };
  var _foi = '';

  void _sair() {
    ref.irHoje();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r, m = ref.watch(meuTreinoProvider);
    if (r.segundos == 0 || m == null) {
      return TelaSimples('Ficou para depois', filhos: [
        const FalaUltrax('Tudo bem parar agora. A viagem espera por você.'),
        BotaoLargo('Voltar', tipo: TipoBotao.principal, onTap: _sair),
      ]);
    }
    final total = r.antes.estrelas + r.ganhas, lugar = lugarCom(total), novo = lugar > r.antes.lugar, l = lugaresDaCorda[lugar];
    return TelaSimples(novo ? 'Lugar novo: ${l.nome}' : 'Muito bem!', filhos: [
      FalaUltrax(novo ? l.frase : 'Cada pulo contou. Suas estrelas estão guardadas.', sozinho: m.voz),
      CenaCorda(lugar: lugar, gesto: GestoCorda.parado, cor: novo ? lugar : m.corda.cor, estrelas: r.ganhas, altura: 240),
      const SizedBox(height: 12),
      CartaoCuidar(meio: true, cor: NBColors.ambarClaro, filhos: [
        Text('+${r.ganhas} ${r.ganhas == 1 ? 'estrela' : 'estrelas'}', style: NBText.tituloTela.copyWith(fontSize: 32)),
        Text('${r.segundos} segundos ${r.semPulo ? 'de passo leve' : 'pulando'}', style: NBText.corpo),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: novo ? 0 : caminhoAte(r.antes.estrelas), end: caminhoAte(total)),
          duration: const Duration(milliseconds: 900),
          builder: (_, v, __) => BarraProgresso(v, NBColors.ambarBarra),
        ),
        const SizedBox(height: 6),
        Text(lugar == lugaresDaCorda.length - 1 ? 'O mapa inteiro é seu.' : 'Próximo lugar: ${lugaresDaCorda[lugar + 1].nome}', style: apoio),
      ]),
      if (novo)
        CartaoCuidar(titulo: 'Você ganhou a corda ${l.corda.toLowerCase()}', filhos: [
          Row(children: [BolaCorda(lugar), const SizedBox(width: 12), Expanded(child: Text(m.corda.cor == lugar ? 'Ela já é a sua corda.' : 'Quer usar na próxima vez?', style: NBText.corpo))]),
          if (m.corda.cor != lugar) BotaoLargo('Usar esta corda', onTap: () => ref.mudarCorda(m.corda, {'cor': lugar})),
          BotaoLargo('Contar no mural da família', onTap: () => abrirTela(context, const PostarTela('corda'))),
        ]),
      CartaoCuidar(titulo: 'Como foi?', filhos: [
        Fichas({for (final e in _como.entries) e.key: e.value.$1}, marcadas: [_foi], onTap: (k) {
          setState(() => _foi = k);
          ref.comoFoiCorda(m, k);
          // Conta sempre a partir do nível em que a pessoa pulou agora.
          if (!r.semPulo) ref.mudarCorda(m.corda, {'niv': proximoNivel(r.antes.nivel, k)});
        }),
        if (_foi.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(r.semPulo ? 'Anotado.' : _como[_foi]!.$2, style: apoio)),
      ]),
      CartaoCuidar(titulo: 'Minha meta', filhos: [MetaDaSemana(diasPulados(m.treinos, m.agora), m.corda.dias)]),
      BotaoLargo('Pronto', tipo: TipoBotao.principal, onTap: _sair),
      const Nota('As estrelas são só suas. O mural só mostra o que você mandar.'),
    ]);
  }
}
