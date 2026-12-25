import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/usuarios_provider.dart';
import '../../core/services/app_navigator.dart';
import '../../ui/components/aviso_topo.dart';
import '../../ui/theme/nb_theme.dart';

void avisar(String texto, {bool erro = false, VoidCallback? desfazer}) {
  // Erro aparece no topo, por cima do formulário aberto (o SnackBar ficaria atrás).
  if (erro && avisarNoTopo(texto, cor: NBColors.estouro)) return;
  scaffoldMessengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texto),
      backgroundColor: erro ? NBColors.estouro : NBColors.tinta,
      duration: Duration(seconds: desfazer == null ? 4 : 6),
      persist: false,
      action: desfazer == null ? null : SnackBarAction(label: 'Desfazer', textColor: NBColors.ambar, onPressed: desfazer),
    ));
}

/// Perfil logado obrigatório para gravar (id + familia_id).
Map<String, dynamic> perfilOuErro(WidgetRef ref) {
  final p = ref.read(perfilUsuarioLogadoProvider).valueOrNull;
  if (p == null || p['familia_id'] == null) {
    throw Exception('Sessão expirada. Entre de novo para continuar.');
  }
  return p;
}

String mensagemErro(Object e) {
  final s = e.toString();
  return s.startsWith('Exception: ') ? s.substring(11) : s;
}

/// Casca padrão dos sheets: rolagem + margens + botão principal fixo no fim.
class CascaSheet extends StatelessWidget {
  const CascaSheet({super.key, required this.filhos, required this.botao});
  final List<Widget> filhos;
  final Widget botao;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.92),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                  NBSpacing.margemTela, 0, NBSpacing.margemTela, NBSpacing.l),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: filhos),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                  NBSpacing.margemTela, 0, NBSpacing.margemTela, NBSpacing.l),
              child: botao,
            ),
          ),
        ],
      ),
    );
  }
}

class BotaoPrincipal extends StatelessWidget {
  const BotaoPrincipal(
      {super.key,
      required this.rotulo,
      required this.onPressed,
      this.carregando = false,
      this.cor});
  final String rotulo;
  final VoidCallback? onPressed;
  final bool carregando;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    // Largura total aqui (e não no tema): botões do tema dentro de Row precisam de largura finita.
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: carregando ? null : onPressed,
        style:
            cor == null ? null : FilledButton.styleFrom(backgroundColor: cor),
        child: carregando
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2.4, color: Colors.white))
            : Text(rotulo, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class BotaoSecundario extends StatelessWidget {
  const BotaoSecundario(
      {super.key, required this.rotulo, required this.onPressed});
  final String rotulo;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: NBColors.tinta,
        side: const BorderSide(color: NBColors.linha),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(NBRadius.campo)),
      ),
      child: Text(rotulo),
    );
  }
}

class Rotulo extends StatelessWidget {
  const Rotulo(this.texto, {super.key});
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: NBSpacing.s),
        child: Text(texto,
            style: NBText.rotulo.copyWith(color: NBColors.tintaSuave)),
      );
}

/// Documentos do MongoDB (contas, metas) chegam com `_id`, não `id`.
String idMongo(Map<String, dynamic> doc) =>
    (doc['_id'] ?? doc['id'] ?? '').toString();
