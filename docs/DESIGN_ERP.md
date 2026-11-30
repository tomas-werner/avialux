# Atlas Finance v0.3 — écrans et préférences ERP

Cette version adapte l’interface existante aux habitudes des applications de gestion. Elle s’inspire des principes d’organisation de SAP Fiori et d’Odoo, tout en conservant les composants React d’Atlas Finance. Elle n’installe ni SAP ni Odoo et ne crée pas de connexion à ces produits.

## Organisation des écrans

La barre supérieure rassemble la marque Atlas Finance, le lanceur **Applications**, la recherche de sociétés/modules, la langue, le thème et le bouton **Personnaliser**. Dans la démonstration, le choix de profil reste clairement identifié comme un outil de démonstration.

Le menu latéral donne accès au portefeuille et aux modules du dossier. Le fil d’Ariane identifie l’écran courant ; le sélecteur de société permet de changer de dossier en conservant le module lorsque le rôle le permet. L’exercice apparaît dans le contexte du dossier. Le menu peut être réduit aux icônes sur ordinateur ; les libellés restent accessibles au survol et aux lecteurs d’écran.

Le lanceur permet de chercher les sociétés du périmètre et les modules autorisés. Les modules encore incomplets conservent leur mention « À développer ». L’associé conserve son accès au reporting publié ; ce nouvel habillage n’élargit pas ses autorisations.

## Portefeuille

| Commande | Comportement |
| --- | --- |
| Recherche | Filtre les sociétés affichées à partir du texte saisi |
| État de la société | Sépare les sociétés actives, désactivées et, pour la direction, la corbeille |
| Exercice | Filtre les exercices disponibles dans les sociétés du périmètre |
| Tri | Permet de choisir l’ordre de la liste |
| Liste / cartes | Change la présentation des mêmes résultats |
| Colonnes | Affiche ou masque le secteur, la ville, l’exercice, l’état du dossier et sa source ; la société et les actions restent accessibles |
| Nouvelle société | Ouvre le formulaire existant pour la direction |
| Indicateurs | Peut masquer les cartes de synthèse depuis les préférences |

La recherche, les filtres et le tri restent temporaires. Le choix liste/cartes et les colonnes sont mémorisés. Aucun filtre n’accorde l’accès à une société supplémentaire. Les erreurs d’accès ou de chargement des analyses sont distinguées de l’absence d’une source comptable.

## Fenêtres et saisie

Dans **Personnaliser → Présentation des formulaires**, choisir :

- **Panneau latéral** : la fenêtre s’ouvre au bord de l’écran ; le contexte du dossier reste visible en arrière-plan.
- **Fenêtre centrée** : la saisie s’effectue dans une fenêtre au centre de l’écran.

Le bouton **Agrandir la fenêtre**, dans l’en-tête, passe temporairement en plein écran. **Rétablir la fenêtre** revient à la présentation choisie. Le formulaire reste monté : les valeurs saisies sont conservées pendant cette bascule. Le panneau de préférences utilise volontairement une présentation latérale et le lanceur d’applications une fenêtre centrée.

Ces fenêtres utilisent le dialogue natif du navigateur : le focus reste dans la fenêtre ouverte, Échap la ferme lorsqu’aucune opération n’est en cours et le focus retourne au contrôle d’origine après fermeture. Pendant une sauvegarde, la fermeture et la commande d’agrandissement sont désactivées. Un échec d’enregistrement est affiché dans la fenêtre elle-même, y compris en plein écran ; la saisie reste disponible pour correction. Fermer ou annuler un formulaire abandonne sa saisie non enregistrée ; le bouton d’enregistrement reste nécessaire pour modifier un objet métier.

Il ne s’agit pas d’un bureau à fenêtres flottantes : le déplacement libre, le redimensionnement manuel et l’ouverture de plusieurs dossiers éditables simultanément ne font pas partie de cette version.

## Préférences disponibles

| Réglage | Options | Valeur initiale |
| --- | --- | --- |
| Densité | Confortable, compacte | Confortable |
| Couleur d’accent | Bleu, prune, sarcelle | Bleu |
| Formulaires | Panneau latéral, fenêtre centrée | Panneau latéral |
| Navigation sur ordinateur | Menu déployé ou réduit | Déployé |
| Indicateurs du portefeuille | Affichés ou masqués | Affichés |
| Vue du portefeuille | Liste, cartes | Liste |
| Colonnes du portefeuille | Cinq colonnes facultatives | Toutes affichées |
| Thème | Clair, sombre | Réglage existant du navigateur, clair par défaut |
| Langue | Français, anglais, arabe | Réglage existant du navigateur, français par défaut |

**Réinitialiser la mise en page** rétablit les nouvelles préférences visuelles pour le profil actif. Cette action conserve le thème et la langue choisis. Elle ne supprime ni société, ni saisie comptable, ni élément de dossier.

Le mode compact réduit les espacements ; il ne réduit pas la taille des textes des tableaux. Les règles tactiles maintiennent des commandes suffisamment espacées. L’arabe utilise une disposition de droite à gauche, y compris le côté d’ouverture des panneaux et la navigation.

## Mémorisation et limites

Les nouvelles préférences sont enregistrées sous une clé versionnée, propre à l’organisation et à l’utilisateur, dans le navigateur courant. La lecture initiale ne réécrit pas le stockage. Seules les propriétés visuelles explicitement autorisées sont conservées ; les valeurs inconnues ou invalides sont filtrées. La réinitialisation efface uniquement la clé du profil actif.

Le thème et la langue utilisent leurs réglages de navigateur existants ; ils ne changent pas à chaque sélection de profil de démonstration. Si le stockage est bloqué, les préférences restent utilisables pendant la session et le panneau indique que leur mémorisation est indisponible. Effacer les données du site dans le navigateur supprime les préférences locales.

Aucune société, balance, note interne, recherche ou règle de permission n’est enregistrée dans les préférences. Dans la démonstration hébergée, les objets métier restent fictifs et en mémoire ; une actualisation les réinitialise. Les choix visuels, eux, peuvent être retrouvés après actualisation. La persistance des données métier appartient au backend local.

La synchronisation des préférences entre appareils, les réglages d’organisation imposés par un administrateur, les favoris de recherche nommés, les champs personnalisés, les formules financières configurables et la personnalisation des workflows restent des évolutions distinctes. Les futurs réglages métier devront être validés et journalisés côté backend.

## Références de conception

- [SAP Fiori — Flexible Column Layout](https://www.sap.com/design-system/fiori-design-web/v1-154/page-types/page-layouts/flexible-column-layout) : contexte de travail, navigation entre objets et adaptation de la présentation.
- [SAP Fiori — Table Personalization](https://www.sap.com/design-system/fiori-design-web/v1-154/foundations/best-practices/ui-elements/tables/overview-table-personalization) : personnalisation des colonnes et outils de tableau.
- [Odoo 19 — Views](https://www.odoo.com/documentation/19.0/applications/studio/views.html) : vues liste, cartes et formulaires d’un même objet métier.

Les détails effectivement livrés et vérifiés dans Atlas Finance sont décrits dans ce document et dans `VERIFICATION.md` ; les fonctions des produits de référence ne sont pas toutes reproduites.
