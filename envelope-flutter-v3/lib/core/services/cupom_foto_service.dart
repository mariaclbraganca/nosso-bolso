import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../plano/cupom_foto.dart';
import 'decisao_captura.dart';
import 'gemini_key_service.dart';

typedef FotoCupom = ({String tipo, List<int> bytes});

/// Lê as fotos do cupom. null = não deu (sem internet, cota, foto ruim): a tela
/// oferece tirar de novo ou digitar.
class CupomFotoService {
  const CupomFotoService();

  Future<CupomLido?> ler(List<FotoCupom> fotos) async {
    try {
      final r = await GeminiKeyService.post(pedidoDoCupom(fotos));
      if (r.statusCode != 200) return null;
      final texto = (jsonDecode(r.body) as Map)['candidates'][0]['content']['parts'][0]['text'] as String;
      final m = jsonDecode(geminiExtrairJson(texto)) as Map<String, dynamic>;
      final lido = CupomLido.de(m, DateTime.now());
      if (lido.itens.isEmpty) return null;
      await DecisaoCaptura.corrigirCategorias({'itens': lido.itens});
      return lido;
    } catch (_) {
      return null;
    }
  }
}

final cupomFotoProvider = Provider<CupomFotoService>((_) => const CupomFotoService());
