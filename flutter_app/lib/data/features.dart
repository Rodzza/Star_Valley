import '../ui/pixel_icon.dart';

/// Catálogo de funções do app. Tudo é gratuito: o Stardew Notes não tem anúncios nem compras
/// (condição da ConcernedApe para usar os recursos do jogo).
/// Os `name` são os mesmos ids da versão web, porque ficam gravados nos favoritos e no backup.
enum Feature {
  calendar(PixelIconName.calendar, 'Calendário', 'Aniversários, festivais e prazos de colheita.'),
  villagers(PixelIconName.heart, 'Moradores', 'Perfis, locais e rotinas.'),
  recipes(PixelIconName.note, 'Receitas', 'Os 81 pratos, ingredientes e como aprender: TV, cartas dos moradores, habilidade ou loja.'),
  skills(PixelIconName.chest, 'Habilidades', 'O que cada nível libera, as profissões dos níveis 5 e 10 e a Caverna da Maestria.'),
  buildings(PixelIconName.house, 'Projetos e construções', 'Construções da Robin e do Mago, reformas da casa e da vila: custo, materiais e o que fazem.'),
  animals(PixelIconName.heart, 'Animais', 'Animais da fazenda, o que dão, quanto rendem por dia e as melhores estratégias de lucro.'),
  pets(PixelIconName.heart, 'Pets', 'Amizade do seu pet, como adotar mais e os presentes que eles trazem.'),
  cropPlanner(PixelIconName.sprout, 'Planejador de plantio', 'Quais culturas ainda dão tempo de colher e quanto rendem por dia.'),
  giftFinder(PixelIconName.gift, 'Presente certo', 'Escolha até 3 moradores e veja os itens que todos eles amam.'),
  saveProgress(
    PixelIconName.chest,
    'Perfeição pelo save',
    'Importe o arquivo do save e veja seu progresso até 100% por categoria. Não atualiza sozinho: importe de novo após salvar.',
  ),
  floatingQuests(
    PixelIconName.scroll,
    'Assistente flutuante',
    'Botão translúcido sobre o jogo: festival, Carrinho de Viagem, aniversariantes do dia e o que plantar.',
  ),
  notes(PixelIconName.note, 'Minhas notas', 'Seus planos, metas e lembretes da fazenda, salvos no celular.'),
  backup(PixelIconName.chest, 'Backup e restauração', 'Salve tudo num arquivo e recupere em outro celular.');

  const Feature(this.icon, this.title, this.description);

  final PixelIconName icon;
  final String title;
  final String description;

  static Feature? byId(Object? id) => values.where((f) => f.name == id).firstOrNull;
}

/// As 8 categorias da tela inicial: rótulo, ilustração e função que abrem.
const homeTiles = <(String, String, Feature)>[
  ('Fazenda', 'casa', Feature.cropPlanner),
  ('Pets', 'pets', Feature.pets),
  ('Animais', 'animais', Feature.animals),
  ('Estações', 'estacoes', Feature.calendar),
  ('Moradores', 'moradores', Feature.villagers),
  ('Receitas', 'receitas', Feature.recipes),
  ('Projetos', 'ferramentas', Feature.buildings),
  ('Habilidades', 'habilidades', Feature.skills),
];

/// Temas que a pessoa escolhe nas boas-vindas; viram atalhos no Início.
enum Interest {
  gifts('moradores', 'Presentes e amizades', [Feature.giftFinder, Feature.villagers]),
  crops('casa', 'Plantar e ganhar dinheiro', [Feature.cropPlanner, Feature.animals]),
  calendar('estacoes', 'Festivais e aniversários', [Feature.calendar]),
  recipes('receitas', 'Receitas', [Feature.recipes]),
  building('ferramentas', 'Construções e reformas', [Feature.buildings]),
  perfection('habilidades', 'Perfeição e habilidades', [Feature.skills, Feature.saveProgress]);

  const Interest(this.art, this.label, this.features);

  /// Ilustração em assets/icons.
  final String art;
  final String label;
  final List<Feature> features;

  static Interest? byId(Object? id) => values.where((i) => i.name == id).firstOrNull;
}

/// Atalhos do Início a partir dos interesses, sem repetir e na ordem escolhida.
List<Feature> shortcutsFor(Iterable<Interest> interests) => {for (final i in interests) ...i.features}.toList();

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'é': 'e', 'è': 'e', 'ê': 'e', 'í': 'i', 'ì': 'i', 'î': 'i',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', 'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ç': 'c', 'ñ': 'n',
};

String normalize(String s) => s.toLowerCase().split('').map((c) => _accents[c] ?? c).join();

/// Busca do Início: ignora acentos e maiúsculas, no título e na descrição.
List<Feature> searchFeatures(String query) {
  final q = normalize(query.trim());
  if (q.isEmpty) return const [];
  return Feature.values.where((f) => normalize('${f.title} ${f.description}').contains(q)).toList();
}
