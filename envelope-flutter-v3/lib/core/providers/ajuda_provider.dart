import 'comida_provider.dart';

/// As escolhas de cada pessoa sobre como a raposa ajuda, na seção Alimentação.
const ajudas = {
  'voz': ('Falar em voz alta', 'Leio cada tela quando ela abre'),
  'som': ('Tocar um som', 'Quando o tempo do fogão acabar'),
  'figura': ('Mostrar a figura da comida', 'Um desenho em cada sugestão'),
  'aviso': ('Avisar na hora de comer', 'Já com a comida escolhida'),
};
const horasDeAviso = ['07:00', '11:30', '18:30', '20:00'];

extension AjudaDaRaposa on MinhaComida {
  Map get _a => (cuidar.secao('alimentacao')['ajuda'] as Map?) ?? const {};

  /// A voz começa desligada; o resto, ligado.
  bool ajuda(String k) => _a[k] is bool ? _a[k] as bool : k != 'voz';
  String get horaDoAviso => horasDeAviso.contains(_a['hora']) ? '${_a['hora']}' : '18:30';
  Map<String, dynamic> comAjuda(Map<String, Object> muda) => {'ajuda': {..._a.cast<String, dynamic>(), ...muda}};

  /// As comidas de sempre, pelo nome da receita.
  List<String> get deSempre => [for (final x in (cuidar.secao('alimentacao')['de_sempre'] as List?) ?? const []) '$x'];
  int get diasDaCompra => ((cuidar.secao('alimentacao')['dias_compra'] as num?)?.round() ?? 15).clamp(1, 60);
}

