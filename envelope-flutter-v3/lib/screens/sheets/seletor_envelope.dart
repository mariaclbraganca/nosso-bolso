import 'package:flutter/material.dart';
import '../../ui/components/nb_components.dart';
import '../../ui/theme/nb_theme.dart';

/// Lista horizontal de envelopes com o disponível do mês, para escolher um.
class SeletorEnvelope extends StatelessWidget {
  const SeletorEnvelope({
    super.key,
    required this.envelopes,
    required this.selecionadoId,
    required this.onSelect,
    required this.disponivel,
    this.excluirId,
  });

  final List<Map<String, dynamic>> envelopes;
  final String? selecionadoId;
  final ValueChanged<String> onSelect;
  final String? excluirId;

  /// Quanto o envelope ainda tem no mês (orçado − gasto). Negativo = estourou.
  final double Function(Map<String, dynamic>) disponivel;

  @override
  Widget build(BuildContext context) {
    final lista = envelopes
        .where((e) => e['id'] != excluirId && e['deleted_at'] == null)
        .toList();
    if (lista.isEmpty) {
      return Text('Nenhuma categoria ainda. Crie uma em Planos.',
          style: NBText.legenda);
    }
    return SizedBox(
      height: 76,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: lista.length,
        separatorBuilder: (_, __) => const SizedBox(width: NBSpacing.s),
        itemBuilder: (_, i) {
          final e = EstadoEnvelope(lista[i]);
          final id = lista[i]['id'] as String;
          final disp = disponivel(lista[i]);
          final sel = id == selecionadoId;
          return SizedBox(
            width: 128,
            child: CartaoNB(
              onTap: () => onSelect(id),
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              borda: sel ? NBColors.tinta : NBColors.linha,
              larguraBorda: sel ? 2 : 1,
              cor: sel ? NBColors.papel : NBColors.cartao,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: e.natureza.forte, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                        child: Text(e.nome,
                            style: NBText.rotulo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis)),
                  ]),
                  const SizedBox(height: 4),
                  Text(brl(disp),
                      style: NBText.corpo.copyWith(
                          fontWeight: FontWeight.w700,
                          color: disp < 0
                              ? NBColors.estouro
                              : NBColors.tintaSuave)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

