part of 'notificacoes_screen.dart';

class _SecaoLembretesState extends State<_SecaoLembretes> {
  Map<String, bool>? _ligado;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _ligado = {
            for (final (_, itens) in _grupos)
              for (final l in itens) l.chave: p.getBool(l.chave) ?? true,
          });
    });
  }

  Future<void> _alternar(_Lembrete l, bool valor) async {
    setState(() => _ligado![l.chave] = valor);
    await (await SharedPreferences.getInstance()).setBool(l.chave, valor);
    await l.aplicar(valor);
  }

  @override
  Widget build(BuildContext context) {
    final ligado = _ligado;
    if (ligado == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (titulo, itens) in _grupos) ...[
          const SizedBox(height: NBSpacing.xl),
          Text(titulo, style: NBText.eyebrow),
          const SizedBox(height: NBSpacing.s),
          CartaoNB(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < itens.length; i++) ...[
                  if (i > 0) const Divider(indent: 16),
                  SwitchListTile(
                    value: ligado[itens[i].chave] ?? true,
                    onChanged: (v) => _alternar(itens[i], v),
                    activeThumbColor: NBColors.verde,
                    title: Text(itens[i].titulo, style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
                    subtitle: Text(itens[i].quando, style: NBText.legenda),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LinhaCaptura extends StatelessWidget {
  const _LinhaCaptura({required this.nome, required this.texto, required this.ativo});
  final String nome;
  final String texto;
  final bool? ativo;

  @override
  Widget build(BuildContext context) {
    final (rotulo, cor, fundo) = switch (ativo) {
      true => ('Ativa', NBColors.verde, NBColors.verdeClaro),
      false => ('Sem permissão', NBColors.estouro, NBColors.estouroClaro),
      null => ('Verificando…', NBColors.tintaSuave, NBColors.afundado),
    };
    return Padding(
      padding: const EdgeInsets.all(NBSpacing.l),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nome, style: NBText.corpo.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(texto, style: NBText.legenda),
              ],
            ),
          ),
          const SizedBox(width: NBSpacing.s),
          SeloNB(rotulo, cor: cor, fundo: fundo),
        ],
      ),
    );
  }
}

/// Aviso âmbar com o botão que abre a tela de "Acesso a notificações" do Android.
class AvisoPermissaoCaptura extends StatelessWidget {
  const AvisoPermissaoCaptura({super.key, required this.onConceder});
  final VoidCallback onConceder;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(NBSpacing.l),
      decoration: BoxDecoration(
        color: NBColors.ambarClaro,
        borderRadius: BorderRadius.circular(NBRadius.cartao),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Captura do Nubank e iFood desligada', style: NBText.rotulo.copyWith(color: NBColors.ambarTexto)),
          const SizedBox(height: 4),
          Text(
            'Para lançar compras e Pix sozinho, o app precisa de "Acesso a notificações". '
            'Na tela que abrir, ative o Nosso Bolso v3 e volte para cá.',
            style: NBText.corpo.copyWith(fontSize: 14, color: NBColors.tinta),
          ),
          const SizedBox(height: NBSpacing.m),
          FilledButton(onPressed: onConceder, child: const Text('Conceder permissão')),
        ],
      ),
    );
  }
}
