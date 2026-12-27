import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/cuidar/plano_alimentar/perguntas.dart';
import '../../../../core/cuidar/plano_alimentar/respostas.dart';
import '../../../../core/providers/plano_alimentar_provider.dart';
import '../navegacao.dart';

/// A pergunta aberta e, na correção, para qual tela voltar.
final perguntaPlanoProvider = StateProvider<({String chave, TelaComida? volta})>((_) => (chave: perguntasPlano.first.chave, volta: null));

extension IrPlano on WidgetRef {
  RespostasPlano get _agora => read(meuPlanoProvider)!.p;

  void abrirPergunta(String chave, {TelaComida? volta}) {
    read(perguntaPlanoProvider.notifier).state = (chave: chave, volta: volta);
    irComida(TelaComida.planoPergunta);
  }

  void continuarEntrevista() {
    final m = read(meuPlanoProvider)!, l = [for (final p in m.p.visiveis) p.chave];
    if (m.pronto || m.p.respondidas >= l.length) return irComida(TelaComida.plano);
    abrirPergunta(l.contains(m.parou) ? m.parou! : l.first);
  }

  /// Vai para a próxima, ou para o plano quando acabou.
  void proximaPergunta() {
    final p = read(perguntaPlanoProvider), l = [for (final x in _agora.visiveis) x.chave], i = l.indexOf(p.chave) + 1;
    if (p.volta case final volta?) return p.chave == 'rem' && _agora.faltaNome ? abrirPergunta('quais', volta: volta) : irComida(volta);
    if (i < l.length) {
      read(guardaPlanoProvider).guardar({'q': l[i]});
      return abrirPergunta(l[i]);
    }
    read(guardaPlanoProvider).guardar({'fim': true, 'q': null});
    irComida(TelaComida.plano);
  }

  void perguntaAnterior() {
    final p = read(perguntaPlanoProvider), l = [for (final x in _agora.visiveis) x.chave], i = l.indexOf(p.chave);
    if (p.volta != null) return irComida(p.volta!);
    i > 0 ? abrirPergunta(l[i - 1]) : irComida(TelaComida.planoSei);
  }
}
