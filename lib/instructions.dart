// Textes des étapes de Page 1, dans l’ordre du catalogue.
const instructions = [
  [
    [
      "Préparer les ingrédients",
      "Émincez l’oignon, râpez les tomates et ciselez la coriandre. Coupez l’agneau en petits dés.",
    ],
    [
      "Dorer la viande",
      "Feu moyen · env. 5 min",
      "Dans la cocotte, faites revenir l’agneau et l’oignon avec un filet d’huile. Remuez jusqu’à ce que la viande colore.",
    ],
    [
      "Ajouter les tomates",
      "Feu moyen · env. 5 min",
      "Incorporez les tomates râpées, le concentré et le ras el-hanout. Remuez jusqu’à ce que la sauce épaississe légèrement.",
    ],
    [
      "Couvrir d’eau",
      "Feu vif · env. 5 min",
      "Ajoutez les pois chiches trempés la veille. Couvrez d’eau et portez à frémissement.",
    ],
    [
      "Cuire sous pression",
      "Sous pression · env. 25 min",
      "Fermez la cocotte. Comptez le temps à partir de la mise sous pression. Laissez la pression retomber selon la notice avant d’ouvrir. La viande doit être tendre.",
    ],
    [
      "Incorporer le frik",
      "Feu doux · env. 12 min",
      "Rincez le frik et versez-le en pluie dans la soupe. Remuez souvent à découvert jusqu’à ce que les grains soient tendres.",
    ],
    [
      "Parfumer la chorba",
      "Feu doux · env. 3 min",
      "Incorporez la coriandre ciselée, laissez mijoter et rectifiez l’assaisonnement.",
    ],
    [
      "Servir",
      "Répartissez la chorba dans les bols et ajoutez quelques feuilles de coriandre fraîche.",
    ],
  ],
  [
    [
      "Préparer les légumes",
      "Hachez l’oignon et l’ail. Râpez les tomates et égouttez les haricots.",
    ],
    [
      "Faire revenir",
      "Feu moyen · env. 5 min",
      "Faites blondir l’oignon et l’ail dans un filet d’huile.",
    ],
    [
      "Réduire la sauce",
      "Feu moyen · env. 10 min",
      "Ajoutez les tomates et le cumin. Mélangez jusqu’à ce que la sauce épaississe.",
    ],
    [
      "Laisser mijoter",
      "Feu doux · env. 25 min",
      "Ajoutez les haricots et un verre d’eau. Remuez de temps en temps. Servez quand la sauce nappe les haricots.",
    ],
  ],
  [
    [
      "Découper",
      "Émincez l’oignon et coupez les pommes de terre et les tomates en petits dés.",
    ],
    [
      "Préparer la sauce",
      "Feu moyen · env. 5 min",
      "Faites revenir l’oignon et la tomate dans une marmite avec un filet d’huile.",
    ],
    [
      "Cuire les pommes de terre",
      "Feu moyen · env. 15 min",
      "Ajoutez les dés de pommes de terre et couvrez d’eau. Laissez frémir jusqu’à ce qu’ils commencent à s’attendrir.",
    ],
    [
      "Ajouter les pâtes",
      "Feu moyen · env. 10 min",
      "Incorporez les macaroni et remuez. Ajustez la cuisson selon le paquet et servez quand les pâtes sont tendres.",
    ],
  ],
  [
    [
      "Préparer",
      "Coupez les pommes de terre en petits dés, émincez l’oignon et battez les œufs.",
    ],
    [
      "Dorer les pommes de terre",
      "Feu moyen · env. 10 min",
      "Faites dorer les dés dans l’huile. Ajoutez l’oignon à mi-cuisson. Vérifiez que les dés sont tendres.",
    ],
    [
      "Cuire les œufs",
      "Feu doux · env. 5 min",
      "Versez les œufs battus. Retournez l’omelette à mi-cuisson et faites cuire jusqu’à ce que les œufs soient pris.",
    ],
  ],
  [
    [
      "Découper",
      "Coupez les pommes de terre en morceaux réguliers. Hachez l’oignon et écrasez l’ail.",
    ],
    [
      "Préparer la sauce",
      "Feu moyen · env. 8 min",
      "Faites revenir l’ail et l’oignon. Ajoutez la tomate et le paprika.",
    ],
    [
      "Laisser mijoter",
      "Feu doux · env. 25 min",
      "Ajoutez les pommes de terre et couvrez d’eau à hauteur. Laissez mijoter jusqu’à ce que la sauce épaississe et que la fourchette entre facilement.",
    ],
  ],
  [
    [
      "Préparer les légumes",
      "Rincez les olives. Coupez les carottes en rondelles, râpez les tomates et émincez l’oignon.",
    ],
    [
      "Dorer le poulet",
      "Feu moyen · env. 8 min",
      "Faites dorer le poulet avec l’oignon en retournant les morceaux.",
    ],
    [
      "Cuire à couvert",
      "Feu doux · env. 30 min",
      "Ajoutez les carottes et les tomates, puis un verre d’eau. Couvrez et laissez mijoter.",
    ],
    [
      "Ajouter les olives",
      "Feu moyen · env. 7 min",
      "Ajoutez les olives et faites réduire la sauce. Vérifiez la cuisson du poulet à cœur et terminez avec un filet de citron.",
    ],
  ],
  [
    [
      "Préparer",
      "Émincez l’oignon et taillez les courgettes en bâtonnets. Démêlez la rechta.",
    ],
    [
      "Dorer le poulet",
      "Feu moyen · env. 8 min",
      "Faites revenir l’oignon, le poulet et la cannelle dans la partie basse du couscoussier.",
    ],
    [
      "Préparer le bouillon",
      "Feu moyen · env. 40 min",
      "Ajoutez l’eau et les pois chiches. Laissez mijoter, puis ajoutez les courgettes pour les 15 dernières minutes.",
    ],
    [
      "Cuire la rechta en parallèle",
      "Vapeur · env. 2 × 10 min",
      "Pendant la cuisson du bouillon, faites cuire la rechta à la vapeur en deux passages. Aérez les pâtes entre les passages.",
    ],
    [
      "Dresser",
      "Vérifiez la cuisson du poulet à cœur. Arrosez la rechta de bouillon et disposez les légumes et le poulet.",
    ],
  ],
  [
    [
      "Préparer les ingrédients",
      "Coupez les légumes. Humidifiez la semoule et égrainez-la entre les mains.",
    ],
    [
      "Dorer la viande",
      "Feu moyen · env. 8 min",
      "Faites revenir les morceaux d’agneau et l’oignon dans un filet d’huile.",
    ],
    [
      "Préparer le bouillon",
      "Feu doux · env. 1 h",
      "Couvrez d’eau et laissez mijoter. Ajoutez les carottes après 25 minutes, puis la courgette et les pois chiches pour les 15 dernières minutes. La viande doit être tendre.",
    ],
    [
      "Cuire les grains en parallèle",
      "Vapeur · env. 2 × 15 min",
      "Pendant que le bouillon mijote, faites cuire la semoule à la vapeur. Aérez et humidifiez les grains entre les deux passages.",
    ],
    [
      "Dresser",
      "Disposez les grains dans le plat. Garnissez de viande et de légumes et servez le bouillon à part.",
    ],
  ],
];
