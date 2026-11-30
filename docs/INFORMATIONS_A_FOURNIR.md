# Informations à fournir pour la prochaine étape

Le socle a commencé sans attendre de nouveaux accès. Les choix déjà acquis restent : frontend et backend séparés, futur SaaS, français/anglais/arabe, RTL, clair/sombre, ordinateur/tablette/mobile, validation humaine, permissions, audit, PostgreSQL, Power BI et absence d’intelligence artificielle.

## Les trois éléments utiles dès maintenant

### 1. Une société pilote et son logiciel comptable

Choisir une SARL représentative du portefeuille. Indiquer son secteur, la date de clôture, les exercices disponibles, le nom et la version précise du logiciel, et son installation locale ou hébergée. Une désignation anonyme suffit pour commencer.

Une capture des options d’export ou un lien vers la documentation du fournisseur aide à choisir entre fichier, API et connecteur. L’existence d’un logiciel ne garantit pas que son édition, sa licence et son hébergement autorisent une API.

### 2. Un export anonymisé représentatif

Fournir de préférence une balance en CSV ou XLSX avec ses colonnes originales, son encodage, sa période et ses conventions de signe. Conserver les intitulés et les types de colonnes utiles au mapping, et retirer ou remplacer les données identifiantes inutiles. Pour vérifier les rapprochements, ajouter si disponible le bilan et le CPC de la même période, également anonymisés.

Un grand livre, une balance âgée, un échéancier et l’ETIC permettront ensuite d’étendre les contrôles et le diagnostic. Ils ne sont pas nécessaires pour explorer la démonstration.

Le fichier `examples/balance_demo.csv` est uniquement un exemple fictif déjà classé selon le contrat du premier parcours. Il n’est pas un modèle universel de balance CGNC ni une demande de restructurer tous vos exports à la main.

### 3. La répartition des validations

Indiquer qui prépare, qui revoit et qui approuve. Pour chaque rôle, préciser les sociétés autorisées, les modules accessibles, les droits d’export et si les associés voient seulement les dossiers publiés. Des noms de fonction suffisent à ce stade ; les comptes et invitations viendront après le choix de l’authentification.

| Fonction | Prépare | Revoit | Approuve / publie | Sociétés | Modules | Exports |
| --- | --- | --- | --- | --- | --- | --- |
| Analyste | À compléter | À compléter | À compléter | À compléter | À compléter | À compléter |
| Responsable | À compléter | À compléter | À compléter | À compléter | À compléter | À compléter |
| Direction | À compléter | À compléter | À compléter | À compléter | À compléter | À compléter |
| Associé | À compléter | À compléter | À compléter | À compléter | À compléter | À compléter |

## Décisions nécessaires avant un hébergement avec données réelles

| Sujet | Réponse attendue | Décision technique rendue possible |
| --- | --- | --- |
| Hébergement | Prestataire existant ou préférence, région des données, budget mensuel indicatif | Environnements, services de données, sauvegardes et exploitation |
| Identité | Microsoft 365 / Entra ou autre fournisseur existant, administrateur habilité, politique MFA | Authentification de production et cycle de vie des comptes |
| Volumes | Nombre actuel et cible de sociétés, utilisateurs simultanés, exercices, lignes de grand livre, taille des pièces | Dimensionnement, limites d’import et traitements asynchrones |
| Microsoft / Power BI | Tenant, licences d’auteurs, capacité disponible, rapports existants, personne habilitée | Mode d’intégration, droits, architecture BI et estimation du coût |
| Fiabilité attendue | Plages d’usage, perte de données et interruption acceptables, responsable de support | Objectifs de sauvegarde, restauration et surveillance |
| Première recette métier | Liste prioritaire d’indicateurs, définitions et un dossier de référence validé | Tests métier et validation des formules |
| Livrables | Un rapport PDF, Excel ou PowerPoint anonymisé que vous souhaitez reproduire | Modèles d’export et charte de présentation |
| Commercialisation | Usage interne d’abord ou premiers clients externes, périmètre de leurs données | Gestion des organisations clientes, offres et administration |

Le premier périmètre conseillé reste une société, un format d’export comptable, un exercice et un circuit de validation complet. Les autres sociétés pourront ensuite réutiliser ce parcours avec leur propre mapping et leurs autorisations.

## Réponse courte à copier et compléter

```text
Société pilote (nom anonyme possible) :
Secteur / date de clôture :
Logiciel comptable / version / local ou cloud :
Formats d’export disponibles :
Exercices disponibles :
Qui prépare / qui revoit / qui approuve :
Accès souhaité pour les associés :
Nombre actuel et cible de sociétés / utilisateurs :
Hébergement existant ou budget indicatif :
Microsoft 365 / Power BI déjà disponibles :
Premier résultat métier que je souhaite obtenir :
Fichiers anonymisés joints :
```

Il est possible d’écrire « à décider » lorsque l’information manque. Aucun mot de passe, jeton, clé API ou code bancaire ne doit être envoyé dans le chat. Les futurs accès seront configurés par l’administrateur autorisé dans le gestionnaire de secrets de l’environnement retenu.
