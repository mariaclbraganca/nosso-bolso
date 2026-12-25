import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/plano/falas.dart' show nomeDoMes;
import '../../core/providers/envelopes_provider.dart';
import '../../core/services/api_service.dart';
import '../../ui/theme/nb_theme.dart';
import '../sheets/comum.dart';

/// Mês de hoje ('2026-12'): a categoria temporária vale no mês da compra.
String mesDeHoje() {
  final h = DateTime.now();
  return '${h.year}-${h.month.toString().padLeft(2, '0')}';
}

/// Campo de descrição do gasto com a chave "Nova categoria": ligada, o texto
/// escrito vira o nome de uma categoria só deste mês.
class CampoDescricaoCompra extends StatelessWidget {
  const CampoDescricaoCompra({
    super.key,
    required this.controller,
    required this.temporaria,
    required this.onTemporaria,
    this.readOnly = false,
    this.mostrarChave = true,
  });
  final TextEditingController controller;
  final bool temporaria;
  final ValueChanged<bool> onTemporaria;
  final bool readOnly;
  final bool mostrarChave;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: controller,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: 'DESCRIÇÃO',
          hintText: 'Ex.: Supermercado Tático',
          suffixIcon: mostrarChave
              ? Tooltip(
                  message: 'Criar categoria com este nome (só este mês)',
                  child: FilterChip(
                    label: const Text('Nova categoria'),
                    selected: temporaria,
                    onSelected: onTemporaria,
                    visualDensity: VisualDensity.compact,
                  ),
                )
              : null,
        ),
      ),
      if (temporaria && mostrarChave)
        ListenableBuilder(
          listenable: controller,
          builder: (_, __) {
            final nome = controller.text.trim();
            return Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                nome.isEmpty
                    ? 'Escreva a descrição: ela vira o nome da categoria.'
                    : 'Vai criar a categoria "$nome" só para ${nomeDoMes(mesDeHoje())}. O gasto aparece como fora do orçamento.',
                style: NBText.legenda,
              ),
            );
          },
        ),
    ]);
  }
}

/// Devolve o id da categoria temporária com esse nome no mês (cria se não
/// existir). Nasce com orçado zero: o gasto aparece como fora do planejado.
Future<String> categoriaTemporaria(WidgetRef ref, String nome) async {
  final mes = mesDeHoje();
  final existente = (ref.read(envelopesProvider).valueOrNull ?? const <Map<String, dynamic>>[])
      .where((e) =>
          e['deleted_at'] == null &&
          e['temporaria_mes'] == mes &&
          (e['nome_envelope'] as String? ?? '').trim().toLowerCase() == nome.toLowerCase())
      .firstOrNull;
  if (existente != null) return existente['id'] as String;
  final p = perfilOuErro(ref);
  final criada = await ApiService.post('/envelopes/', {
    'nome_envelope': nome,
    'valor_planejado': 0,
    'natureza': 'consumo',
    'emoji': '🏷️',
    'familia_id': p['familia_id'],
    'temporaria_mes': mes,
  });
  ref.invalidate(envelopesProvider);
  return criada['id'] as String;
}
