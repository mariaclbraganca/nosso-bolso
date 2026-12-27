import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/cuidar/exames.dart';
import '../../../../core/cuidar/plano_alimentar/perguntas.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../../../../ui/theme/nb_theme.dart';
import '../../../sheets/comum.dart' show avisar;
import '../../pecas/linhas.dart';
import '../../pecas/pecas.dart';
import '../despensa/guia.dart';
import '../navegacao.dart';

const _blocos = {
  'Saúde e remédios': ['cond', 'rem', 'quais', 'horarem', 'alerg', 'intest', 'mudou'],
  'Como come hoje': ['refs', 'bom', 'ultra', 'comum', 'marroz', 'mfeijao', 'mcarne'],
  'Hábitos': ['cafe', 'alcool', 'sono', 'treino', 'livre'],
};
const _fontes = {
  'Ministério da Saúde: protocolo do Guia Alimentar': 'https://sedes.df.gov.br/documents/d/sedes/protocolos_guia_alimentar_fasciculo1-pdf',
  'Governo do Canadá: equação de energia': 'https://www.canada.ca/en/health-canada/services/food-nutrition/healthy-eating/dietary-reference-intakes/tables/equations-estimate-energy-requirement.html',
  'Alimentação em adultos autistas: textura e cheiro': 'https://journals.sagepub.com/doi/10.1177/13623613251314223',
  'Serviço de saúde inglês: lítio': 'https://www.nhs.uk/medicines/lithium/',
  'Serviço de saúde inglês: zolpidem': 'https://www.nhs.uk/medicines/zolpidem/',
  'MedlinePlus: zolpidem e comida': 'https://medlineplus.gov/druginfo/meds/a693025.html',
  'Manual MSD: remédios e nutrientes': 'https://www.msdmanuals.com/professional/nutritional-disorders/nutrition-general-considerations/nutrient-drug-interactions',
};

/// O resumo que a pessoa mostra ao médico ou nutricionista.
class FolhaDaConsulta extends ConsumerStatefulWidget {
  const FolhaDaConsulta(this.m, {super.key});
  final MeuPlano m;

  @override
  ConsumerState<FolhaDaConsulta> createState() => _FolhaDaConsultaState();
}

class _FolhaDaConsultaState extends ConsumerState<FolhaDaConsulta> {
  var _numeros = false;

  static String _kcal(num v) => '$v'.replaceFirstMapped(RegExp(r'^(\d+)(\d{3})$'), (x) => '${x[1]}.${x[2]}');
  static String _faixa((int, int) f) => f.$1 == f.$2 ? 'perto de ${_kcal(f.$1)} kcal' : '${_kcal(f.$1)} a ${_kcal(f.$2)} kcal';

  List<Widget> _conta() {
    final m = widget.m, e = m.energia;
    return [
      Linha(_faixa(e.eer), texto: 'Equação de 2023 dos EUA e Canadá', traco: false),
      Linha(_faixa(e.mifflin), texto: 'Equação de Mifflin-St Jeor'),
      if (m.podeMontar && !m.rascunho) ...[
        Linha('perto de ${_kcal((m.dia.kcal / 50).round() * 50)} kcal', texto: 'Soma do plano montado'),
        Linha('perto de ${(m.dia.proteina / 5).round() * 5} g', texto: 'Proteína do plano'),
      ],
      Text(
          'As equações: por dia, para manter o peso, com ${e.movimento}${const ['h', 'm'].contains(m.p.um('sexo')) ? '' : ', sem definir o sexo da conta'}. As fórmulas discordam entre si. Por isso é uma faixa, que o profissional ajusta pelo que acontece em 3 ou 4 semanas.',
          style: apoio),
      if (m.rascunho) Text('Neste caso, não usar sem o profissional.', style: forte),
    ];
  }

  Future<void> _abrir(String url) async {
    try {
      if (await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    avisar('Não consegui abrir a página.', erro: true);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.m, p = m.p, exame = m.m.exames.ultimo, peso = '${p.peso}'.replaceAll('.', ',');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const TopoComida('Folha para a consulta', para: TelaComida.plano),
      const GuiaRaposa('Esta folha é para o médico ou nutricionista. Ele confere, muda o que precisar e devolve para você.'),
      if (p.temCorpo) CartaoCuidar(titulo: 'Quem vai à consulta', filhos: [Text(p.semNumeros ? '${p.idade} anos' : '${p.idade} anos, ${p.altura} cm, $peso kg', style: grande)]),
      for (final MapEntry(key: nome, value: chaves) in _blocos.entries)
        CartaoCuidar(titulo: nome, filhos: [
          for (final (i, q) in [for (final q in p.visiveis) if (chaves.contains(q.chave)) q].indexed)
            if (q.tipo != TipoPergunta.texto || p.respondeu(q.chave)) Linha(p.dita(q), texto: q.titulo, traco: i > 0),
        ]),
      if (exame != null)
        CartaoCuidar(titulo: 'Último exame, ${mesLongo(exame.data)}', filhos: [
          for (final (i, e) in exame.itens.entries.indexed)
            Linha('${marcadores[e.key]!.nome}: ${numero(e.value.valor)} ${e.value.unidade}', texto: e.value.estado == Estado.ok ? 'Dentro da referência' : 'Fora da referência', traco: i > 0),
        ]),
      if (m.cuidados.isNotEmpty)
        CartaoCuidar(titulo: 'Perguntas para fazer na consulta', filhos: [
          Pontos([for (final (t, x) in m.cuidados) '$t. $x'], numerados: true),
        ]),
      CartaoCuidar(titulo: 'Conta de energia', filhos: [
        if (!p.temCorpo || p.idade < 19)
          Text(p.temCorpo ? 'Estas fórmulas são para adultos. Para menores de 19 anos, só o profissional calcula.' : 'Faltam idade, altura e peso.', style: NBText.corpo)
        else ...[
          Text(p.semNumeros ? 'Os números ficam escondidos porque você contou que o assunto faz sofrer.' : 'Números para o profissional. Seu plano usa medidas de casa.', style: NBText.corpo),
          if (_numeros) ..._conta(),
          LinkCuidar(_numeros ? 'Esconder os números' : 'Mostrar os números', onTap: () => setState(() => _numeros = !_numeros)),
        ],
      ]),
      CartaoCuidar(filhos: [
        ExpansionTile(tilePadding: EdgeInsets.zero, shape: const Border(), title: Text('De onde vieram as perguntas e as contas', style: forte), children: [
          for (final e in _fontes.entries) Linha(e.key, onTap: () => _abrir(e.value)),
        ]),
      ]),
      Text('Proposta para avaliação. Não é prescrição.', style: apoio),
      BotaoLargo('Voltar ao plano', tipo: TipoBotao.principal, onTap: () => ref.irComida(TelaComida.plano)),
    ]);
  }
}
