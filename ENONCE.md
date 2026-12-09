# Séance 05 : Symfony, Atelier Solidaire. De l'installation aux données

Toute la séance se fait dans ce dépôt : le projet Symfony de l'atelier est déjà créé, et ses paquets sont installés.
Vous refaites chaque démonstration des diapositives, puis l'exercice. Chaque notion est comparée avec ce que vous avez
écrit en Laravel aux séances 3 et 4.

Avant de commencer, remettez le dépôt à l'état de la séance 5 (voir le `README.md`) : vos modifications
précédentes dans ce dossier sont effacées, c'est voulu.

## Les parties de la séance

1. **Installer et ranger** : les paquets et leurs recettes, les dossiers (`src/`, `templates/`, `config/`),
   `php bin/console` à la place de `php artisan`.
2. **Requête, route, contrôleur** : `php bin/console make:controller AtelierController`, la page `/atelier`,
   `debug:router`, la barre de débogage et le profiler.
3. **Du diagramme aux classes** : Active Record (Laravel) et Data Mapper (Doctrine) ; `persist()` puis `flush()`.
4. **Entités et migrations** : `make:entity Personne`, puis `Machine` (série unique) ; `make:migration`, puis
   `doctrine:migrations:migrate`.
5. **Relations** : `Machine` appartient à une `Personne` (`ManyToOne`), une personne a plusieurs machines (`OneToMany`).
6. **Fixtures et factories** : `AppFixtures` (Nadia : A12 et C19 ; Karim : B07), `doctrine:fixtures:load`,
   `make:factory`.
7. **Exercice** : les entités `Piece` et `Intervention`, leurs relations (`ManyToOne` vers `Machine`, `ManyToMany`
   vers `Piece`), la migration, puis les quatre pièces et les cinq interventions de la séance 4 dans `AppFixtures`.

## Vérifier l'exercice

Dans la machine :

```bash
php bin/console doctrine:schema:validate                                 # deux fois [OK]
php bin/console doctrine:fixtures:load -n
php bin/console dbal:run-sql "SELECT COUNT(*) FROM intervention_piece"   # 5
```

À la fin de la séance, la base contient 2 personnes, 3 machines, 4 pièces et 5 interventions. La séance 6 repart de
cet état : branche `seance-06`.
