/// Como se paga e como se recebe. Dinheiro vivo conta no mês e na categoria,
/// mas não mexe no saldo do banco (a regra do saldo é do gatilho, não daqui).
library;

const formasDeCompra = {'credito': 'Crédito', 'pix': 'Pix/Débito', 'va': 'Vale-alimentação', 'dinheiro': 'Dinheiro'};

/// A pergunta "Como você pagou?", da mais usada para a menos usada.
const formasPasso = {'pix': 'Pix ou débito', 'credito': 'Crédito', 'va': 'Vale-alimentação', 'dinheiro': 'Dinheiro'};

/// Receita: qualquer forma que não seja dinheiro caiu na conta.
const formasDeReceita = {'pix': 'Na conta', 'dinheiro': 'Em dinheiro'};

const avisoDinheiro = 'Conta no mês e não mexe no saldo do banco.';
