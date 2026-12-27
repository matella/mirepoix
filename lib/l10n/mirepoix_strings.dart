enum AppLocale {
  en('EN'),
  fr('FR'),
  nl('NL');

  const AppLocale(this.code);
  final String code;

  static AppLocale fromCode(String? raw) {
    return switch (raw?.toLowerCase()) {
      'fr' => AppLocale.fr,
      'nl' => AppLocale.nl,
      _ => AppLocale.en,
    };
  }
}

/// Complete trilingual UI strings (EN / FR / NL) for Mirepoix.
class MirepoixStrings {
  const MirepoixStrings(this.locale);

  final AppLocale locale;

  String _t({required String en, required String fr, required String nl}) =>
      switch (locale) {
        AppLocale.en => en,
        AppLocale.fr => fr,
        AppLocale.nl => nl,
      };

  // Bottom Navigation
  String get tabRecipes => _t(en: 'Recipes', fr: 'Recettes', nl: 'Recepten');
  String get tabPlan => _t(en: 'Plan', fr: 'Menu', nl: 'Planning');
  String get tabGroceries => _t(en: 'Groceries', fr: 'Courses', nl: 'Boodschappen');
  String get tabPantry => _t(en: 'Pantry', fr: 'Garde-manger', nl: 'Voorraad');

  // Library
  String get searchHint => _t(
        en: 'Search recipes, ingredients...',
        fr: 'Chercher une recette, un ingrédient...',
        nl: 'Zoek recepten, ingrediënten...',
      );
  String get tonightLabel => _t(en: 'TONIGHT', fr: 'CE SOIR', nl: 'VANAVOND');
  String get cookAction => _t(en: 'Cook', fr: 'Cuisiner', nl: 'Koken');
  String get noRecipesMatch => _t(
        en: 'No recipes match your search.',
        fr: 'Aucune recette ne correspond.',
        nl: 'Geen recepten gevonden.',
      );
  String get addRecipeTitle => _t(
        en: 'Add Recipe',
        fr: 'Ajouter une recette',
        nl: 'Recept toevoegen',
      );
  String get writeManually => _t(
        en: 'Write Manually (Photo & AI Visuals)',
        fr: 'Créer manuellement (Photo & IA)',
        nl: 'Handmatig maken (Foto & AI)',
      );
  String get writeManuallySub => _t(
        en: 'Custom title, tags, ingredients, steps, camera or AI photos',
        fr: 'Titre, tags, ingrédients, étapes, photo appareil ou IA',
        nl: 'Titel, tags, ingrediënten, stappen, eigen of AI-foto',
      );
  String get searchOnlineOption => _t(
        en: 'Search Online or Paste URL',
        fr: 'Chercher en ligne ou coller un lien',
        nl: 'Online zoeken of URL plakken',
      );
  String get searchOnlineSub => _t(
        en: 'Discover recipes or scrape any blog URL offline',
        fr: 'Trouver des recettes ou importer n’importe quelle page web',
        nl: 'Ontdek recepten of importeer elke receptpagina offline',
      );
  String get pasteJsonOption => _t(
        en: 'Paste Mealie JSON or Plain Text',
        fr: 'Coller un JSON Mealie ou du texte',
        nl: 'Mealie JSON of platte tekst plakken',
      );
  String get pasteJsonSub => _t(
        en: 'Instant offline import from Mealie or notes',
        fr: 'Import hors ligne instantané depuis Mealie ou vos notes',
        nl: 'Directe offline import vanuit Mealie of notities',
      );

  // Recipe Detail & Cook Mode
  String get prepLabel => _t(en: 'PREP', fr: 'PRÉP', nl: 'VOORB.');
  String get cookLabel => _t(en: 'COOK', fr: 'CUISSON', nl: 'KOOKTIJD');
  String get servesLabel => _t(en: 'SERVES', fr: 'PORTIONS', nl: 'PORTIES');
  String get ingredientsTitle => _t(en: 'Ingredients', fr: 'Ingrédients', nl: 'Ingrediënten');
  String get methodTitle => _t(en: 'Method', fr: 'Étapes', nl: 'Bereiding');
  String get startCookMode => _t(
        en: 'Start Cook Mode',
        fr: 'Lancer le mode cuisine',
        nl: 'Start kookmodus',
      );
  String get cooksNote => _t(en: 'COOK\'S NOTE', fr: 'NOTE DU CHEF', nl: 'KEUKENTIP');
  String get prevStep => _t(en: 'Prev', fr: 'Préc.', nl: 'Vorige');
  String get nextStep => _t(en: 'Next Step', fr: 'Étape suiv.', nl: 'Volgende');
  String get doneLabel => _t(en: 'Done', fr: 'Terminé', nl: 'Klaar');

  // Plan & Groceries
  String get mealPlanTitle => _t(en: 'Meal Plan', fr: 'Menu de la semaine', nl: 'Weekmenu');
  String get syncList => _t(en: 'Sync List', fr: 'Fusionner', nl: 'Synchroniseer');
  String get assignDinner => _t(en: 'Assign dinner...', fr: 'Choisir un plat...', nl: 'Kies een gerecht...');
  String get groceriesTitle => _t(en: 'Groceries', fr: 'Courses', nl: 'Boodschappen');
  String get moveToPantry => _t(en: '→ Pantry', fr: '→ Garde-manger', nl: '→ Voorraad');
  String get clearLabel => _t(en: 'Clear', fr: 'Effacer', nl: 'Wissen');

  // Pantry
  String get pantryTitle => _t(en: 'Pantry', fr: 'Garde-manger', nl: 'Voorraad');
  String get staplesBtn => _t(en: 'Staples', fr: 'Basiques', nl: 'Basis');
  String get addStockHint => _t(
        en: 'Add ingredient on hand (e.g. chicken, sage)...',
        fr: 'Ajouter un ingrédient (ex. poulet, sauge)...',
        nl: 'Ingrediënt toevoegen (bv. kip, salie)...',
      );
  String get readyToCookHeader => _t(
        en: 'READY TO COOK NOW',
        fr: 'PRÊT À CUISINER MAINTENANT',
        nl: 'DIRECT KLAAR OM TE KOKEN',
      );
  String get almostThereHeader => _t(
        en: 'ALMOST THERE · COMPLETE THE LIST',
        fr: 'PRESQUE PRÊT · COMPLÉTER LA LISTE',
        nl: 'BIJNA KLAAR · VUL DE LIJST AAN',
      );

  // Editor & AI Visuals
  String get newRecipe => _t(en: 'New Recipe', fr: 'Nouvelle recette', nl: 'Nieuw recept');
  String get editRecipe => _t(en: 'Edit Recipe', fr: 'Modifier la recette', nl: 'Recept bewerken');
  String get saveLabel => _t(en: 'Save', fr: 'Enregistrer', nl: 'Opslaan');
  String get pickPhoto => _t(en: 'Pick Photo', fr: 'Photo', nl: 'Kies foto');
  String get aiDishVisual => _t(en: 'AI Dish Photo', fr: 'Photo IA', nl: 'AI-foto');
  String get generating => _t(en: 'Generating...', fr: 'Génération...', nl: 'Genereren...');

  // Settings
  String get settingsTitle => _t(en: 'Mirepoix Settings', fr: 'Paramètres Mirepoix', nl: 'Mirepoix Instellingen');
  String get languageHeader => _t(en: 'LANGUAGE', fr: 'LANGUE', nl: 'TAAL');
  String get appearanceHeader => _t(en: 'APPEARANCE', fr: 'APPARENCE', nl: 'WEERGAVE');
  String get offlineFooter => _t(
        en: '100% offline-first · Stored locally on device',
        fr: '100 % hors ligne · Stocké localement sur l’appareil',
        nl: '100% offline-first · Lokaal opgeslagen op toestel',
      );
}
