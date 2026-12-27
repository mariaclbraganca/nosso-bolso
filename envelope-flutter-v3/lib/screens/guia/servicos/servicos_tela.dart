import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/guia/trabalho.dart' show passosDeBusca;
import '../../../core/providers/guia_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../../ui/unicorn/unicorn.dart';
import '../../cuidar/pecas/tela_simples.dart';
import '../../mente/ajuda_mente.dart';
import '../../mente/calma.dart';
import 'acordar_tela.dart';
import 'cliente_tela.dart';
import 'familia_ve.dart';
import 'fotos_tela.dart';
import 'metas_tela.dart';

/// Tudo que não é "agora": trabalho, metas e o que a família vê.
class ServicosTela extends ConsumerWidget {
  const ServicosTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foto = ref.watch(guiaProvider.select((e) => e?.r.trabalhos.contains('foto') ?? false));
    return TelaSimples('Trabalho, metas e família', filhos: [
      if (foto) Atalho('camera', 'Fotos para entregar', 'Quantas por dia até o prazo', onTap: () => abrirTela(context, const FotosTela())),
      Atalho('lista', 'Falar com cliente', 'Mensagens prontas', onTap: () => abrirTela(context, const ClienteTela())),
      Atalho('casa', 'Dia sem serviço', 'Procurar, sair e descansar', onTap: () => abrirTela(context, const DiaSemServico())),
      Atalho('sol', 'Acordar às ${horaDita(metaDeAcordar)}', '15 minutos por semana', onTap: () => abrirTela(context, const AcordarTela())),
      Atalho('estrela', 'Metas do ano', 'Até $maximoDeMetas por vez', onTap: () => abrirTela(context, const MetasTela())),
      Atalho('gente', 'O que a família vê', 'Trabalhando, descansando ou ajuda', onTap: () => abrirTela(context, const FamiliaVe())),
    ]);
  }
}

class DiaSemServico extends StatefulWidget {
  const DiaSemServico({super.key});

  @override
  State<DiaSemServico> createState() => _DiaSemServicoState();
}

class _DiaSemServicoState extends State<DiaSemServico> {
  var _dias = '';
  static const _saidas = ['Fotografar no parque, com autorização das pessoas', 'Pedalar até um lugar novo', 'Visitar alguém ou andar no bairro'];

  @override
  Widget build(BuildContext context) => TelaSimples('Dia sem serviço', filhos: [
        const GuiaFala(UnicornType.sweet, 'Dia sem serviço também tem começo, meio e fim.', humor: UnicornMood.love, mais: 'Procurar trabalho o dia inteiro cansa. Por isso a busca tem hora para começar e para terminar.'),
        CartaoCuidar(titulo: '30 minutos procurando. E acabou.', filhos: [
          for (final (i, t) in passosDeBusca.indexed) Linha('${i + 1}. $t', traco: i > 0),
          Text('Fez os três? A sua parte de hoje está feita. A resposta não depende de você.', style: NBText.corpo),
          BotaoLargo('Mensagens prontas', onTap: () => abrirTela(context, const ClienteTela())),
        ]),
        CartaoCuidar(titulo: 'Há quantos dias você está em casa?', cor: NBColors.ambarClaro, filhos: [
          Fichas(const {'1': '1', '2': '2', '3': '3 ou mais'}, marcadas: [_dias], onTap: (k) => setState(() => _dias = k)),
          if (_dias.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(switch (_dias) { '1' => 'Hoje é dia de casa, estudo e organizar o que falta.', '2' => 'Escolha hoje uma saída para amanhã.', _ => 'Hoje tem saída. Escolha uma:' }, style: NBText.corpo),
            if (_dias != '1') for (final (i, t) in _saidas.indexed) Linha(t, traco: i > 0),
          ],
        ]),
        BotaoLargo('Estou com muita ansiedade agora', onTap: () => abrirTela(context, const RespirarTela())),
        LinkCuidar('Quero conversar com alguém', onTap: () => abrirTela(context, const FalarComAlguem())),
      ]);
}
