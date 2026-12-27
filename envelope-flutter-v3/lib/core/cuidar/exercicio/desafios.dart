/// Desafio é convite: sem prazo, sem cobrança e sem ninguém saber de quem não fez.
library;

import '../horarios.dart';
import 'semana_treino.dart';

typedef Desafio = ({String nome, String texto, String icone, bool foto});

const desafios = <String, Desafio>{
  'chegada': (nome: 'Foto de onde cheguei', texto: 'Saia, chegue e fotografe o lugar', icone: 'passo', foto: true),
  'novo': (nome: 'Um lugar novo', texto: 'Vá aonde você ainda não foi', icone: 'sol', foto: true),
  'verde': (nome: 'Achar algo bonito', texto: 'Uma flor, um passarinho ou o céu', icone: 'coracao', foto: true),
  'junto': (nome: 'Com alguém de casa', texto: 'Um passeio ou treino a dois', icone: 'gente', foto: false),
  'tres': (nome: '5 minutos por 3 dias', texto: 'Força, yoga ou o que quiser', icone: 'dias', foto: false),
  'primeira': (nome: 'Uma aula que nunca fiz', texto: 'Escolha uma do Ultrax', icone: 'estrela', foto: false),
  'corda': (nome: 'Pular corda', texto: '3 rodadas, no seu ritmo', icone: 'corda', foto: false),
};

/// Quem marcou um cuidado de saúde recebe só o que dá para fazer respirando.
Map<String, Desafio> desafiosPara({required bool alerta}) => !alerta
    ? desafios
    : const {'tres': (nome: 'Respirar por 3 dias', texto: '3 minutos por dia, sem esforço', icone: 'coracao', foto: false)};

/// O nome que vai para o mural: não conta nada sobre a saúde de ninguém.
String nomeNoMural(String chave) => desafios[chave]?.nome ?? 'Passeio';

/// Dias diferentes com movimento (ou respiração) desde que o desafio começou.
int diasDoDesafio(List<TreinoFeito> treinos, DateTime? desde, {required bool alerta}) => desde == null
    ? 0
    : {for (final t in treinos) if (!t.dia.isBefore(soDia(desde)) && (alerta || (t.treino && t.minutos >= 5))) chaveDia(t.dia)}.length;

const frasesDoMural = ['Cheguei!', 'Foi difícil, mas fui.', 'Que dia bonito!', 'Quem vem comigo na próxima?'];
const carinhos = ['Que lindo!', 'Orgulho de você', 'Me leva junto'];

/// "Hoje, 7h40", "Ontem", "Há 5 dias".
String quandoFoi(DateTime em, DateTime agora) {
  final d = diasEntre(em, agora);
  return d <= 0 ? 'Hoje, ${em.hour}h${em.minute.toString().padLeft(2, '0')}' : d == 1 ? 'Ontem' : 'Há $d dias';
}
