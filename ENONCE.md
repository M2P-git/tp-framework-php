# Séance 06 : Symfony, Atelier Solidaire. Des données à la page protégée

Toute la séance se fait dans ce dépôt, qui repart de la fin de la séance 5 : les entités `Personne`, `Machine`,
`Intervention` et `Piece`, leurs migrations, `AppFixtures` et les factories. Vous refaites chaque démonstration des
diapositives, puis l'exercice. On refait avec Symfony les pages et les protections écrites avec Laravel à la séance 4.

Avant de commencer, remettez le dépôt à l'état de la séance 6 (voir le `README.md`) : vos modifications
précédentes dans ce dossier sont effacées, c'est voulu.

## Les parties de la séance

1. **Lire les données** : le repository (`find()`, `findOneBy()`, `findBy()`), une méthode écrite avec le
   QueryBuilder.
2. **Afficher** : `MachineController`, les gabarits Twig `templates/machines/`, les pages `/machines` et
   `/machines/{id}` ; le nombre de requêtes dans le profiler, puis une jointure.
3. **Exercice 1** : les pages des personnes (`PersonneController`, `/personnes` et `/personnes/{id}`).
4. **Services** : `StatistiquesAtelier`, l'interface `Notificateur` et `#[AsAlias]`, `ClotureIntervention` et le
   bouton « Clôturer ».
5. **Écouteurs** : `JournalDesVisites`, l'équivalent du middleware de la séance 4.
6. **Guards** : `make:user`, des utilisateurs dans les fixtures, la page de connexion
   (`make:security:form-login`), `/atelier` réservé aux personnes connectées.
7. **Autorisation** : le rôle `ROLE_TECHNICIEN`, l'attribut `#[IsGranted]`, puis un voter.

## Vérifier l'exercice 1

- `/personnes` affiche Karim (1 machine), puis Nadia (2 machines), chacun avec un lien vers sa fiche.
- `/personnes/1` affiche les machines de Nadia et leurs interventions ; `/personnes/99` répond 404.
- La barre de débogage indique le nombre de requêtes de chaque page.

## Après les fixtures des utilisateurs (partie Guards)

Relancez `php scripts/prepare.php` : la base est recréée, et les numéros repartent de 1. Comptes de démonstration :
`test@example.com` (bénévole) et `technicien@example.com`, mot de passe `password` pour les deux.
