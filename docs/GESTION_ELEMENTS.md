# Ajouter, modifier, désactiver et supprimer — Atlas Finance v0.2

## Ce que signifie chaque action

| Action | Effet |
| --- | --- |
| Ajouter | Crée un objet dans la société et le module sélectionnés |
| Modifier | Enregistre une nouvelle révision après validation des champs |
| Désactiver | Conserve l'objet et son historique, en le marquant inactif |
| Réactiver | Rend l'objet de nouveau actif si les règles du dossier l'autorisent |
| Supprimer | Place l'objet dans une corbeille après confirmation et saisie d'un motif |
| Restaurer | Sort l'objet de la corbeille en le laissant désactivé |
| Annuler | Abandonne les changements du formulaire avant leur enregistrement |

Les suppressions de sociétés et d'éléments sont réversibles. La suppression d'une ligne dans l'éditeur de balance reste une modification locale jusqu'à l'enregistrement du lot entier.

## Sociétés

La direction peut créer une société, renseigner ses informations et choisir les membres affectés. Le créateur conserve son accès. Les autres membres de l'organisation ne sont pas automatiquement ajoutés : les cases cochées dans le formulaire déterminent leurs affectations.

Le nom, le secteur et la ville sont modifiables avant soumission de l'analyse. Le code, l'exercice et la devise restent fixes après création pour conserver l'identité du dossier. Les opérations de désactivation, corbeille et restauration restent distinctes des écritures financières.

Une société désactivée reste consultable, mais les nouvelles écritures métier sont bloquées. Une société à la corbeille sort du portefeuille ordinaire ; ses analyses et son historique sont conservés. Une société restaurée doit être réactivée explicitement.

## Éléments des dossiers

Chaque module peut recevoir des **notes**, des **tâches** et des **hypothèses qualitatives**, avec titre, description, état d'avancement et statut actif ou inactif. Les listes permettent de filtrer les éléments et de consulter la corbeille.

Ces éléments aident à préparer les analyses ; ils ne modifient pas les calculs financiers. Ajouter une hypothèse dans le module FP&A ne lance pas une simulation. Les moteurs métier encore non réalisés conservent leur mention « À développer ».

L'analyste et la direction peuvent les gérer lorsque la société est active et que son analyse est absente ou en brouillon. Le responsable les lit sans les modifier. Les associés n'y accèdent pas, car ces notes internes ne constituent pas une publication approuvée.

## Lignes de balance

Dans la collecte, l'analyste peut ouvrir l'éditeur d'une balance en brouillon. Il peut corriger un compte ou un libellé, choisir une catégorie, modifier le débit/crédit, ajouter une ligne et retirer une ligne. Le commentaire de modification explique la correction.

Les neuf catégories du modèle doivent rester présentes, même lorsque le solde d'une catégorie vaut zéro. Les comptes doivent être uniques ; les montants sont explicites, positifs ou nuls, et un solde est débiteur ou créditeur. Les cas comptables hors de ce modèle nécessitent un retraitement prévu dans un autre lot.

À l'enregistrement, le serveur contrôle le lot, recalcule les indicateurs et conserve une nouvelle révision avec son empreinte. Un brouillon déséquilibré reste soumis à des contrôles bloquants et ne peut pas être soumis à la revue. Une erreur de structure ne remplace pas la balance précédente.

## Révisions et validations

Si une autre personne a changé un objet depuis son ouverture, l'enregistrement est refusé avec un conflit de révision. Recharger le dossier permet de repartir des données actuelles ; il ne faut pas forcer l'écrasement.

La soumission verrouille les modifications métier du premier parcours. Une demande de correction dans le circuit de validation peut rouvrir le brouillon selon le rôle habilité. Une analyse approuvée ou publiée n'est pas réécrite par les nouveaux boutons. La création d'une nouvelle version après publication reste un développement ultérieur.

Le journal retrace les créations, modifications, désactivations, suppressions et restaurations. Les opérations métier et leur trace sont validées dans la même transaction côté API.

## Démonstration et mode local

La démonstration hébergée sert à essayer le parcours avec des données fictives. Les changements y restent en mémoire et sont perdus à l'actualisation ou à la réinitialisation. Le sélecteur de profils sert uniquement à tester les droits des différents rôles.

Le mode local utilise l'API et une base persistante. La migration 0002 prolonge la migration 0001 ; les anciens scripts SQL de référence ne doivent pas être ajoutés à la chaîne de migrations du backend.

Pour récupérer les sources de la démonstration, utiliser **Télécharger le projet (.zip)** dans l'application. Les limites de recette et d'exploitation sont consignées dans `VERIFICATION.md`.
