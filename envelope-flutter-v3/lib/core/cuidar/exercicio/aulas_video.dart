/// Aulas de yoga com professora, no YouTube. Uma aula não troca de postura por
/// causa de dor; por isso ela some se usar uma parte que dói.
library;

class AulaVideo {
  const AulaVideo(this.id, this.titulo, this.professora, this.minutos, this.tema, this.forca, {this.calma = false, this.nota});
  final String id, titulo, professora, tema;
  final int minutos;
  final List<String> forca;

  /// Sem apoio de braços nem posturas de força.
  final bool calma;
  final String? nota;
}

const aulasVideo = [
  AulaVideo('m_NPw5cr6iY', 'Alongar o corpo inteiro de manhã', 'Cheila Yoga', 10, 'acordar', ['punhos', 'joelhos', 'lombar', 'quadril']),
  AulaVideo('OuCvUDVoX3M', 'Yoga para quem nunca praticou', 'Pri Leite', 13, 'acordar', ['punhos', 'joelhos', 'quadril', 'ombros']),
  AulaVideo('eiNvHd2HdO8', 'Nunca praticou: força', 'Pri Leite', 10, 'acordar', ['punhos', 'ombros', 'joelhos']),
  AulaVideo('t7P-dJkRUG8', 'Yoga fácil para iniciantes', 'Pri Leite', 21, 'acordar', ['punhos', 'joelhos', 'quadril', 'ombros']),
  AulaVideo('kxfQD9Q56xE', 'Tchau, tensão nos ombros e pescoço', 'Pri Leite', 12, 'costas', ['joelhos', 'ombros', 'pescoco'], calma: true, nota: 'A professora faz de joelhos. Você pode fazer na cadeira.'),
  AulaVideo('BGBoh1RIyRo', 'Ombros e pescoço', 'Babi Rezende', 9, 'costas', ['punhos', 'joelhos', 'ombros', 'pescoco']),
  AulaVideo('A8OCKvcwGGc', 'Costas, para iniciantes', 'Raissa Zoccal', 19, 'costas', ['lombar', 'costas', 'punhos', 'joelhos', 'quadril']),
  AulaVideo('ga-kkqASYBQ', 'Nunca praticou: flexibilidade', 'Pri Leite', 17, 'quadril', ['quadril', 'lombar', 'joelhos']),
  AulaVideo('UKZHsOhzOG4', 'Soltar quadril e lombar', 'Fernanda Yoga', 26, 'quadril', ['quadril', 'lombar', 'costas', 'joelhos'], calma: true),
  AulaVideo('mCL4zLYeu3k', 'Yoga simples para um bom sono', 'Pri Leite', 17, 'noite', ['quadril', 'joelhos', 'lombar'], calma: true),
  AulaVideo('OvY0XFQUS4U', 'Yoga para dormir melhor', 'Pri Leite', 18, 'noite', ['quadril', 'joelhos', 'lombar'], calma: true),];
const temasAula = {'acordar': 'Acordar o corpo', 'costas': 'Costas e ombros', 'quadril': 'Soltar o quadril', 'noite': 'Relaxar à noite'};
