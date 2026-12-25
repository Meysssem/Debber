const days = [
  'Dimanche',
  'Lundi',
  'Mardi',
  'Mercredi',
  'Jeudi',
  'Vendredi',
  'Samedi',
];
const places = ['Frigo', 'Placard', 'Congélateur'];
const meals = ['Déjeuner', 'Dîner', 'Déjeuner et dîner'];
const groups = ['Famille', 'Couple', 'Colocataires', 'Seul(e)'];
const splits = ['Parts égales', 'Selon les repas pris', 'Chacun son budget'];
const equipment = [
  'Four',
  'Micro-ondes',
  'Plaques',
  'Air fryer',
  'Robot cuiseur',
  'Mixeur',
  'Blender',
  'Robot pâtissier',
  'Cocotte-minute',
  'Mijoteuse',
  'Plancha',
  'Cuiseur à riz',
  'Gaufrier',
  'Appareil à raclette',
  'Couscoussier',
];
const restrictions = [
  'Arachides',
  'Poisson',
  'Fruits de mer',
  'Œufs',
  'Noix',
  'Lactose',
  'Gluten',
  'Fructose',
  'Halal',
  'Végétarien',
  'Végétalien',
];
const durations = [30, 45, 60, 120];
const times = ['30 min', '45 min', '1 h', 'Plus d’une heure'];
const categories = [
  'Tout',
  'Légumes',
  'Viandes',
  'Épicerie',
  'Frais',
  'Épices',
  'Restes',
];
const markets = [
  'Supérette',
  'Souk · Fruits et légumes',
  'Boucherie',
  'Supérette',
  'Crèmerie',
  'Épicerie',
];
// Prix de démonstration par kg, litre ou pièce, quantités en g, ml ou unités.
const products = <String, (int, int)>{
  'Tomates': (1, 150),
  'Oignons': (1, 90),
  'Courgettes': (1, 170),
  'Pommes de terre': (1, 110),
  'Carottes': (1, 100),
  'Coriandre': (1, 1750),
  'Ail': (1, 1300),
  'Citron': (1, 180),
  'Agneau': (2, 2200),
  'Poulet': (2, 1200),
  'Frik': (3, 300),
  'Pois chiches': (3, 580),
  'Concentré': (3, 450),
  'Ras el-hanout': (5, 3000),
  'Haricots blancs': (3, 1000),
  'Cumin': (5, 2500),
  'Macaroni': (3, 200),
  'Œufs': (4, 20),
  'Huile': (3, 270),
  'Paprika': (5, 2400),
  'Olives vertes': (3, 700),
  'Rechta': (3, 900),
  'Cannelle': (5, 3500),
  'Semoule': (3, 230),
  'Lait': (4, 120),
  'Penne rigate': (3, 240),
};
String unit(String name) => switch (name) {
  'Œufs' => 'pièces',
  'Huile' || 'Lait' => 'ml',
  _ => 'g',
};
int price(String name, int q) =>
    ((products[name]?.$2 ?? 0) * q / (unit(name) == 'pièces' ? 1 : 1000))
        .round();
String qty(int q, String u) => q >= 1000 && (u == 'g' || u == 'ml')
    ? '${(q / 1000).toString().replaceAll(RegExp(r'\.0$'), '').replaceAll('.', ',')} ${u == 'g' ? 'kg' : 'L'}'
    : '$q $u';
String money(int v) =>
    '${v.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => "${m[1]} ")} DA';

typedef Amounts = Map<String, int>;

class Recipe {
  final String key, name, tool, description;
  final int minutes, cost;
  final Amounts base;
  const Recipe(
    this.key,
    this.name,
    this.minutes,
    this.cost,
    this.tool,
    this.base,
    this.description,
  );
  String get time => minutes == 80
      ? '1 h 20'
      : minutes == 60
      ? '1 h'
      : '$minutes min';
  Amounts ingredients(int portions) =>
      base.map((k, v) => MapEntry(k, (v * portions / 2).ceil()));
  int total(int portions) => (cost * portions / 2).round();
  Set<String> get tags => {
    ...base.keys,
    if (base.containsKey('Agneau') || base.containsKey('Poulet')) ...[
      'Végétarien',
      'Végétalien',
    ],
    if (base.containsKey('Œufs') || base.containsKey('Rechta')) ...[
      'Végétalien',
      'Œufs',
    ],
    if (base.keys.any(['Frik', 'Macaroni', 'Semoule', 'Rechta'].contains))
      'Gluten',
    if (base.keys.any(['Tomates', 'Oignons', 'Carottes'].contains)) 'Fructose',
  };
}

const recipes = [
  Recipe(
    'chorba-frik',
    'Chorba frik',
    60,
    400,
    'Cocotte-minute',
    {
      'Agneau': 150,
      'Frik': 50,
      'Pois chiches': 40,
      'Tomates': 200,
      'Oignons': 80,
      'Coriandre': 10,
      'Concentré': 10,
      'Ras el-hanout': 2,
    },
    'Une soupe algérienne au blé vert, à l’agneau et à la coriandre, idéale les soirs de Ramadan.',
  ),
  Recipe('loubia', 'Loubia', 45, 650, 'Plaques', {
    'Haricots blancs': 400,
    'Tomates': 200,
    'Oignons': 80,
    'Ail': 10,
    'Cumin': 4,
  }, 'Des haricots blancs mijotés à la tomate et au cumin.'),
  Recipe('makaroun-batata', 'Makaroun bel batata', 35, 480, 'Plaques', {
    'Macaroni': 180,
    'Pommes de terre': 300,
    'Tomates': 200,
    'Oignons': 80,
  }, 'Des pâtes et des pommes de terre en sauce rouge.'),
  Recipe('omelette-batata', 'Omelette batata', 20, 420, 'Plaques', {
    'Pommes de terre': 300,
    'Œufs': 4,
    'Oignons': 60,
    'Huile': 30,
  }, 'Une omelette dorée aux pommes de terre.'),
  Recipe('chtitha-batata', 'Chtitha batata', 40, 390, 'Plaques', {
    'Pommes de terre': 400,
    'Tomates': 200,
    'Ail': 10,
    'Oignons': 80,
    'Paprika': 4,
  }, 'Des pommes de terre mijotées à l’ail et au paprika.'),
  Recipe('tajine-zitoune', 'Tajine zitoune', 50, 1200, 'Plaques', {
    'Poulet': 400,
    'Olives vertes': 100,
    'Carottes': 160,
    'Tomates': 200,
    'Oignons': 80,
    'Citron': 50,
  }, 'Poulet mijoté aux olives vertes et au citron.'),
  Recipe(
    'rechta',
    'Rechta',
    55,
    1150,
    'Couscoussier',
    {
      'Rechta': 250,
      'Poulet': 400,
      'Pois chiches': 100,
      'Courgettes': 300,
      'Oignons': 80,
      'Cannelle': 2,
    },
    'Des nouilles fines à la vapeur, accompagnées de poulet et de courgettes.',
  ),
  Recipe('couscous', 'Couscous du vendredi', 80, 1350, 'Couscoussier', {
    'Semoule': 200,
    'Agneau': 250,
    'Pois chiches': 100,
    'Carottes': 160,
    'Courgettes': 150,
    'Oignons': 80,
  }, 'Semoule légère, légumes et agneau en bouillon.'),
];
const extraTastes = [
  'Chakhchoukha',
  'Trida',
  'Tlitli',
  'Harira',
  'Lentilles',
  'Berkoukes',
  'Mtewem',
  'Dolma',
  'Chtitha djaj',
  'Chakchouka',
];
String tasteName(int i) =>
    i < recipes.length ? recipes[i].name : extraTastes[i - recipes.length];
const tasteGroups = [
  [7, 6, 8, 9, 10],
  [0, 1, 11, 12, 13],
  [5, 14, 15, 16],
  [3, 4, 2, 17],
];
