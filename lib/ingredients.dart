part of 'catalog.dart';

String normalized(String text) {
  var s = text.trim().toLowerCase().replaceAll('œ', 'oe').replaceAll('æ', 'ae');
  for (final e in const {
    'àâäáã': 'a',
    'éèêë': 'e',
    'îïí': 'i',
    'ôöó': 'o',
    'ùûüú': 'u',
    'ç': 'c',
  }.entries) {
    for (final letter in e.key.split('')) {
      s = s.replaceAll(letter, e.value);
    }
  }
  return s
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r"[\s’'_-]+"), ' ')
      .trim();
}

class Ingredient {
  final String id, name;
  final List<String> aliases;
  final Set<String> flags;
  const Ingredient(
    this.id,
    this.name, [
    this.aliases = const [],
    this.flags = const {},
  ]);
  String get measure => unit(name);
  int get category => products[name]!.$1;
  Set<String> get tags => {name, ...flags};
}

const ingredients = [
  Ingredient(
    'tomato',
    'Tomates',
    ['tomate', 'tomate fraîche', 'tomates fraîches', 'tomates fraiches'],
    {'Fructose'},
  ),
  Ingredient('onion', 'Oignons', ['oignon', 'ognon', 'ognons'], {'Fructose'}),
  Ingredient('zucchini', 'Courgettes', ['courgette']),
  Ingredient('potato', 'Pommes de terre', [
    'pomme de terre',
    'patate',
    'patates',
    'batata',
  ]),
  Ingredient('carrot', 'Carottes', ['carotte'], {'Fructose'}),
  Ingredient('coriander', 'Coriandre', ['coriandre fraîche']),
  Ingredient('garlic', 'Ail', ['ail frais']),
  Ingredient('lemon', 'Citron', ['citrons']),
  Ingredient(
    'lamb',
    'Agneau',
    ['viande d’agneau'],
    {'Végétalien', 'Végétarien'},
  ),
  Ingredient('chicken', 'Poulet', ['poulets'], {'Végétalien', 'Végétarien'}),
  Ingredient('frik', 'Frik', ['frick', 'freekeh'], {'Gluten'}),
  Ingredient('chickpea', 'Pois chiches', ['pois chiche']),
  Ingredient(
    'tomato-paste',
    'Concentré',
    [
      'concentré de tomate',
      'concentré de tomates',
      'tomate concentrée',
      'double concentré de tomates',
    ],
    {'Fructose', 'Tomates'},
  ),
  Ingredient('ras-el-hanout', 'Ras el-hanout', ['ras el hanout']),
  Ingredient('white-bean', 'Haricots blancs', ['haricot blanc', 'loubia']),
  Ingredient('cumin', 'Cumin'),
  Ingredient('macaroni', 'Macaroni', ['macaronis'], {'Gluten'}),
  Ingredient('egg', 'Œufs', ['œuf'], {'Végétalien'}),
  Ingredient('oil', 'Huile', ['huile végétale']),
  Ingredient('paprika', 'Paprika'),
  Ingredient('green-olive', 'Olives vertes', ['olive verte']),
  Ingredient('rechta', 'Rechta', [], {'Gluten', 'Œufs', 'Végétalien'}),
  Ingredient('cinnamon', 'Cannelle', ['canelle']),
  Ingredient('semolina', 'Semoule', ['semoule de blé'], {'Gluten'}),
  Ingredient('milk', 'Lait', ['lait de vache'], {'Lactose', 'Végétalien'}),
  Ingredient('penne', 'Penne rigate', ['penne', 'pennes'], {'Gluten'}),
];
final byId = {for (final ingredient in ingredients) ingredient.id: ingredient};
final _aliases = {
  for (final ingredient in ingredients)
    for (final word in [ingredient.name, ...ingredient.aliases])
      normalized(word): ingredient,
};
final _canonical = {
  for (final ingredient in ingredients) ingredient.name: ingredient,
};
Ingredient? ingredientFor(String name) =>
    _canonical[name] ?? _aliases[normalized(name)];
final _fixedTags = {...restrictions, for (final i in ingredients) ...i.flags};
final _restrictionAliases = {
  for (final tag in _fixedTags) normalized(tag): tag,
};
String nameFor(String input) => _fixedTags.contains(input)
    ? input
    : ingredientFor(input)?.name ??
          _restrictionAliases[normalized(input)] ??
          input.trim().replaceAll(RegExp(r'\s+'), ' ');
String ingredientId(String name) =>
    ingredientFor(name)?.id ?? 'custom:${normalized(name)}';
Iterable<Ingredient> suggest(String input) {
  final q = normalized(input);
  final hits = _aliases.entries
      .where((e) => e.key.contains(q))
      .map((e) => e.value)
      .toSet();
  return {if (_aliases[q] != null) _aliases[q]!, ...hits};
}

Amounts displayAmounts(Amounts keyed) => {
  for (final e in keyed.entries) byId[e.key]!.name: e.value,
};
