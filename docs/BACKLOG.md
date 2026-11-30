# Backlog priorisé — Atlas Finance

Le périmètre cible conserve les treize modules métier, FR/EN/AR, deux thèmes, l’usage mobile, une validation humaine, Power BI et les simulations avancées. Ce backlog distingue les fonctionnalités intégrées en v0.4 et les travaux nécessaires au SaaS. Aucune fonctionnalité d’intelligence artificielle n’est prévue.

**Priorités :** P0 bloque l’utilisation réelle ou l’ouverture à des clients ; P1 complète le produit métier ; P2 améliore l’exploitation après un parcours fiable. Les critères ci-dessous doivent être vérifiés, pas simplement représentés par une page d’interface.

## Lot 1 — Socle SaaS et accès de production

| Issue | Priorité | Travail | Critère de sortie |
| --- | --- | --- | --- |
| AF-101 | P0 | Exécuter la migration et la recette PostgreSQL avec `atlas_app` | Isolation entre deux organisations et entre sociétés démontrée sur PostgreSQL ; rôle applicatif non propriétaire et sans BYPASSRLS |
| AF-102 | P0 | Implémenter une authentification de production avec le fournisseur retenu | Connexion, expiration, révocation et MFA selon politique testées ; endpoint de personas indisponible hors développement |
| AF-103 | P0 | Recetter les permissions intégrées avec les vrais comptes et intégrations | Matrice approuvée ; tests d’autorisation API, documents, exports et administration ; aucune confiance dans les seuls boutons masqués |
| AF-104 | P1 | Finaliser l’accessibilité et l’internationalisation de tous les écrans | FR/EN/AR, RTL, thèmes et clavier testés sur trois formats d’écran ; états vides/erreurs/chargement traduits |

**État actuel :** sessions de développement, permissions par société/module/action, RLS intégrée et écrans d’administration. La recette serveur et les comptes de production restent nécessaires. Aucun compte client externe, paiement ou OIDC de production fictif n’est créé.

## Lot 2 — Collecte et fiabilisation comptable

| Issue | Priorité | Travail | Critère de sortie |
| --- | --- | --- | --- |
| AF-201 | P0 | Fiabiliser les imports CSV et ajouter des lots idempotents, fichiers originaux et reprise | Un nouvel essai ne duplique pas un lot ; provenance, hash, erreurs par ligne et statut restent traçables |
| AF-202 | P1 | Construire un mapping comptable configurable et versionné | Exports anonymisés de logiciels identifiés rapprochés ; validation humaine du mapping et distinction manquant/zéro |
| AF-203 | P1 | Étendre les contrôles et la gestion des anomalies | Justificatifs, responsable, criticité, correction et décision documentés ; contrôle bloquant effectivement appliqué côté serveur |
| AF-204 | P1 | Ajouter XLSX et un premier connecteur comptable documenté | Connexion autorisée, permissions minimales, synchronisation incrémentale et gestion des doublons démontrées sur la version du logiciel concerné |

**État actuel :** CSV normalisé et fixture pédagogique. L’import de PDF arbitraires, l’extraction automatisée de tous les états et les connecteurs ERP ne sont pas réalisés.

## Lot 3 — Parcours financier, validation et livrables

| Issue | Priorité | Travail | Critère de sortie |
| --- | --- | --- | --- |
| AF-301 | P0 | Étendre le lignage intégré aux notifications de changement des sources | Une correction conserve la version publiée ; toutes les analyses dépendantes sont identifiées et revalidées |
| AF-302 | P1 | Étendre retraitements, analyse et diagnostic au référentiel approuvé | Formules, unités, signes, périodes et limites documentés ; rapprochement bilan/CPC et tests sur cas métier de référence |
| AF-303 | P1 | Produire PDF, XLSX et PPTX à partir de snapshots | Même version et mêmes montants sur site et fichiers ; modèles approuvés, langue/périmètre corrects, accès et téléchargement audités |
| AF-304 | P1 | Ajouter tâches de validation, commentaires et notifications contrôlées | Analyste, responsable et direction ont des décisions explicites ; révision obsolète refusée ; auteur distinct des validateurs |

**État actuel :** espaces par période/module/version, lignage explicite, copie de nouvelles éditions, contrôles périmés et résultats recalculés, chaîne de validation et export CSV publié. Pas de génération PDF/XLSX/PPTX fonctionnelle.

## Lot 4 — Analyses complémentaires

| Issue | Priorité | Travail | Critère de sortie |
| --- | --- | --- | --- |
| AF-401 | P1 | Business model, business plan et stratégie | Questionnaires versionnés, pièces, hypothèses, conclusions et actions reliés au dossier et à sa période |
| AF-402 | P1 | Risques financiers, opérationnels et gouvernance | Registre, cotations, contrôles et plans d’action justifiés ; aucune probabilité monétaire déduite automatiquement d’un score ordinal |
| AF-403 | P1 | Juridique et fiscal | Applicabilité, règles datées, sources, échéances et validations métier ; aucune certification de conformité générée par simple calcul |
| AF-404 | P1 | Ingénierie financière | Besoin, sources/emplois, CCA, dette et valorisation fondés sur hypothèses explicites ; scénarios rapprochés de la trésorerie |

**État actuel :** formulaires et API intégrés pour sections, risques, obligations et financements, avec versions et validations. Les moteurs d’analyse avancée et les référentiels métier validés restent à développer.

## Lot 5 — FP&A et simulations avancées

| Issue | Priorité | Travail | Critère de sortie |
| --- | --- | --- | --- |
| AF-501 | P1 | Modèle mensuel intégré résultat, bilan et trésorerie | États réconciliés ; hypothèses et données réelles séparées ; clôture, rolling forecast et écarts versionnés |
| AF-502 | P1 | Stress tests et scénarios dynamiques | Chocs, sensibilités, contraintes et interprétation conservés ; modification d’un driver met à jour les états de façon cohérente |
| AF-503 | P1 | Moteur Monte Carlo et workers dédiés | Distributions/corrélations justifiées, seed et versions conservées ; reproductibilité dans l’environnement défini et contrôles de convergence |
| AF-504 | P0 avant ouverture des simulations | Quotas, suivi, annulation et reprise des calculs | Aucun calcul lourd ne bloque les routes courantes ; séparation entre clients, limites et coût d’exécution contrôlés |

**État actuel :** scénarios et valeurs datées saisis dans l’application, sans moteur de simulation. Aucun broker, worker de simulation ou Monte Carlo en production ; ne pas assimiler une liste de scénarios pondérés à un moteur Monte Carlo.

## Lot 6 — BI, exploitation et commercialisation

| Issue | Priorité | Travail | Critère de sortie |
| --- | --- | --- | --- |
| AF-601 | P1 | Power BI Embedded et provisioning par organisation | Capacité et identité configurées ; source BI bornée au client ; modèles, RLS société et permissions module/export vérifiés avec de vrais tokens |
| AF-602 | P0 avant commercialisation | Déployer avec secrets, TLS, supervision et sauvegardes | Restauration réellement exécutée ; objectifs mesurés ; logs sans secrets ; données de recette séparées de la production |
| AF-603 | P0 avant commercialisation | Cycle de vie des clients et réversibilité | Création, suspension, quotas, export de sortie et suppression selon conservation testés sans affecter les autres clients |
| AF-604 | P1 | Offres et suivi d’usage | Droits d’offre combinés aux permissions ; métriques d’usage contrôlables ; facturation choisie et spécifiée avant toute intégration de paiement |
| AF-605 | P0 avant ouverture externe | Recette complète, exploitation et support | Contrôles interclients, réponse incident, périmètre de support et documentation utilisateur validés ; aucun accès permanent implicite aux dossiers clients |

**État actuel :** le déploiement hébergé est une démonstration frontend fictive. La connexion PostgreSQL/Power BI, les comptes SaaS externes et les abonnements ne sont pas activés.

## Informations attendues pour prioriser les premières intégrations

- Logiciels comptables : nom, version, hébergement, documentation API et droits d’accès disponibles.
- Exports anonymisés : exemples représentatifs de balance et grand livre, conventions de signe, périodes et secteurs.
- Organisation : rôles, validation finale, sociétés autorisées et modules confidentiels.
- Hébergement : budget, région, contraintes contractuelles et périmètre des traitements de données.
- Microsoft : tenant Entra, auteurs Power BI, capacité envisagée et administrateur habilité.
- Volumes : utilisateurs simultanés, lignes comptables, taille des pièces, exercices historiques et simulations attendues.

Les réponses peuvent être fournies sans secrets. Les mots de passe, jetons, clés API et codes de connexion bancaire ne doivent pas être envoyés dans le chat.
