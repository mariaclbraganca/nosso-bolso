import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/cuidar/exercicio/desafios.dart';
import '../../../core/cuidar/horarios.dart';
import '../../../core/providers/recados_provider.dart';
import '../../../core/providers/treino_provider.dart';
import '../../../ui/theme/nb_theme.dart';
import '../../sheets/comum.dart' show avisar;
import '../exercicios/acoes_treino.dart';
import '../exercicios/pecas_treino.dart' show BarraProgresso;
import '../exercicios/ultrax_fala.dart';
import '../pecas/tela_simples.dart';
import 'foto_desafio.dart';
import 'mural_tela.dart';

/// Desafios: um por vez, sem prazo. Não fez, nada acontece.
class DesafiosTela extends ConsumerWidget {
  const DesafiosTela({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(meuTreinoProvider);
    if (m == null) return const TelaSimples('Desafios', filhos: []);
    final alerta = m.perfil.alerta, todos = desafiosPara(alerta: alerta), atual = todos[m.desafio], casa = ref.watch(familiaCuidandoProvider).valueOrNull;
    final dias = m.desafio == 'tres' ? diasDoDesafio(m.treinos, m.desafioDesde, alerta: alerta) : 0;
    return TelaSimples('Desafios', filhos: [
      FalaUltrax(atual == null ? 'Escolha um. Um só já está ótimo.' : 'Seu desafio: ${atual.nome.toLowerCase()}. Bora?'),
      if (atual != null)
        CartaoCuidar(titulo: atual.nome, cor: NBColors.ambarClaro, filhos: [
          Text('${atual.texto}. Não tem prazo.', style: NBText.corpo),
          if (m.desafio == 'tres') ...[
            const SizedBox(height: 10),
            Text('${dias.clamp(0, 3)} de 3 dias', style: forte),
            const SizedBox(height: 6),
            BarraProgresso((dias / 3).clamp(0, 1).toDouble(), NBColors.verde),
          ],
          BotaoLargo(atual.foto ? 'Cheguei! Tirar a foto' : 'Consegui', tipo: TipoBotao.principal, onTap: () => abrirTela(context, atual.foto ? FotoDesafio(m.desafio) : PostarTela(m.desafio))),
          LinkCuidar('Trocar de desafio', onTap: () => ref.mudarTreino({'desafio': ''})),
        ]),
      for (final e in todos.entries)
        if (e.key != m.desafio)
          Atalho(e.value.icone, e.value.nome, m.desafiosFeitos.contains(e.key) ? 'Já fez. Pode repetir' : e.value.texto, onTap: () => ref.escolherDesafio(e.key)),
      if (casa != null && casa.participo && casa.meta > 0)
        CartaoCuidar(titulo: 'Desafio da casa', cor: CorCuidar.aguaClara, filhos: [
          Text('Juntos, ${casa.meta} cuidados nesta semana. Já são ${casa.somados}.', style: NBText.corpo),
          const SizedBox(height: 8),
          BarraProgresso((casa.somados / casa.meta).clamp(0, 1).toDouble(), NBColors.verde),
          const SizedBox(height: 8),
          Text('Vale a soma, sem mostrar quem fez mais ou menos.', style: apoio),
        ]),
      if (!alerta) BotaoLargo('Convidar alguém', onTap: () => abrirTela(context, const ConvidarTela())),
      BotaoLargo('Ver o mural da família', onTap: () => abrirTela(context, const MuralTela())),
      const Nota('Desafio aqui é um convite. Não fez? Nada acontece e ninguém fica sabendo.'),
    ]);
  }
}

extension AcoesDesafio on WidgetRef {
  Future<void> escolherDesafio(String k) => mudarTreino({'desafio': k, 'desafio_em': chaveDia(DateTime.now())});

  void concluirDesafio(String k) {
    final m = read(meuTreinoProvider);
    if (m == null || m.desafio != k) return;
    mudarTreino({'desafio': '', 'desafios_ok': {...m.desafiosFeitos, k}.toList()});
  }
}

class ConvidarTela extends ConsumerStatefulWidget {
  const ConvidarTela({super.key});

  @override
  ConsumerState<ConvidarTela> createState() => _ConvidarTelaState();
}

class _ConvidarTelaState extends ConsumerState<ConvidarTela> {
  String? _d;
  final _para = <String>{};

  Future<void> _enviar() async {
    if (_para.isEmpty) return avisar('Escolha para quem é.');
    if (!await tentar(() => ref.mandarRecado('desafio', para: [..._para], dados: {'d': _d}))) return;
    avisar('Convite enviado.');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final casa = ref.watch(recadosProvider).valueOrNull?.moradores ?? const {};
    if (_d == null) {
      return TelaSimples('Convidar alguém', filhos: [
        const FalaUltrax('Escolha o desafio. A pessoa pode dizer "agora não", e está tudo bem.'),
        for (final e in desafios.entries) Resposta(e.value.nome, texto: e.value.texto, onTap: () => setState(() => _d = e.key)),
      ]);
    }
    return TelaSimples('Convidar alguém', onVoltar: () => setState(() => _d = null), filhos: [
      const FalaUltrax('Para quem é o convite?'),
      if (casa.isEmpty) const Nota('Não consegui ver quem é da casa agora. Tente de novo com internet.'),
      Fichas(casa, marcadas: _para, onTap: (k) => setState(() => _para.contains(k) ? _para.remove(k) : _para.add(k))),
      const SizedBox(height: 14),
      CartaoCuidar(titulo: 'O que chega para a pessoa', cor: NBColors.ambarClaro, filhos: [
        Text('Topa este desafio comigo? ${desafios[_d]!.nome}.', style: NBText.corpo),
        BotaoLargo('Enviar o convite', tipo: TipoBotao.principal, onTap: _enviar),
      ]),
    ]);
  }
}
