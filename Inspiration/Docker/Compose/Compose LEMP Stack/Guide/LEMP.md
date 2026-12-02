# Intégrer une Stack LEMP avec Docker

## Introduction
Docker recommande de n'exécuter qu'un seul processus par conteneur, ce qui signifie approximativement que chaque conteneur doit exécuter un seul logiciel. Rappelons-nous quels sont les programmes sous-jacents de la stack LEMP :

L pour Linux;
E pour Nginx;
M pour MySQL;
P pour PHP.

Linux est le système d'exploitation sur lequel Docker s'exécute, il nous reste donc à ajouter Nginx, MySQL et PHP. Pour plus de commodité, nous allons également ajouter phpMyAdmin. Nous avons donc besoin des conteneurs suivants :

- un conteneur pour Nginx;
- un conteneur pour PHP (PHP-FPM);
- un conteneur pour MySQL;
- un conteneur pour phpMyAdmin.

C'est assez simple, mais comment passer de cette liste à la mise en place de ces conteneurs et comment vont-ils interagir entre eux ?

## Docker Compose

Docker Desktop est livré avec un outil appelé Docker Compose qui vous permet de définir et d'exécuter des applications multi-conteneurs Docker (si votre système fonctionne sous Linux, vous devrez l'installer séparément).

Docker Compose n'est pas absolument nécessaire pour gérer plusieurs conteneurs, car cela peut être fait avec Docker seul, mais en pratique, c'est très peu pratique (ce serait comme faire une division longue alors qu'il y a une calculatrice sur le bureau : bien que ce ne soit pas une mauvaise compétence à avoir, c'est aussi une énorme perte de temps).

Les conteneurs sont décrits dans un fichier de configuration YAML et Docker Compose se charge de construire les images et de démarrer les conteneurs, ainsi que d'autres choses utiles comme connecter automatiquement les conteneurs à un réseau interne.

Ne vous inquiétez pas si vous vous sentez un peu confus ; à la fin de ce post, tout sera clair.

## Nginx

Le fichier de configuration YAML sera en fait notre point de départ : ouvrez votre éditeur de texte préféré et ajoutez un nouveau fichier `docker-compose.yml` dans un répertoire de votre choix sur votre machine locale (votre ordinateur), avec le contenu suivant :

```yaml
# Services
services:

  # Service Nginx
  nginx:
    image: nginx:1.21
    ports:
      - 80:80
```

**Remarque**:
Docker Compose v2 (le plugin CLI) ne nécessite plus la version, en fait il l'ignore et utilise toujours le schéma le plus récent. Il privilégie également le nom de fichier compose.yml plutôt que docker-compose.yml. Cependant, vous pouvez utiliser les deux, et même avoir les deux dans le même dossier.


La clé `services`, qui est une liste des composants de l'application. Pour le moment, nous n'avons que le service `nginx`, avec quelques clés : `image` et `ports`. La première indique quelle image utiliser pour construire le conteneur de notre service ; dans notre cas, la version 1.21 de l'image Nginx. Ouvrez le lien dans un nouvel onglet : cela vous mènera à Docker Hub, qui est le plus grand registre d'images de conteneurs (pensez à Packagist ou PyPI pour Docker).

### Retour à docker-compose.yml

Sous `ports`, `80:80` indique que nous voulons mapper le port 80 de notre machine locale (utilisé par HTTP) à celui du conteneur. En d'autres termes, lorsque nous accéderons au port 80 sur notre machine locale (c'est-à-dire votre ordinateur), nous serons redirigés vers le port 80 du conteneur Nginx.

Testons cela. Enregistrez le fichier `docker-compose-nginx.yml`, ouvrez un terminal et changez le répertoire actuel pour celui de votre projet avant d'exécuter la commande suivante :

```sh
docker compose -f ./docker-compose-nginx.yml up -d
```

Cela peut prendre un certain temps car l'image Nginx sera d'abord téléchargée depuis Docker Hub. Une fois terminé, ouvrez `localhost` dans votre navigateur, qui devrait afficher la page d'accueil de Nginx.

Félicitations ! Vous venez de créer votre premier conteneur Docker.
![img.png](images/img.png)
---

Analysons cette commande : en exécutant `docker compose -f docker-compose-nginx.yml up -d`, nous avons essentiellement demandé à Docker Compose de construire et de démarrer les conteneurs décrits dans `docker-compose-nginx.yml`. L'option `-f` permet de spécifier un fichier de configuration différent (`docker-compose-nginx.yml` dans ce cas), alors que si aucun fichier n'est mentionné, Docker Compose utilisera par défaut `docker-compose.yml`. L'option `-d` indique que nous voulons exécuter les conteneurs en arrière-plan et récupérer notre terminal.


Pour voir quels conteneurs sont actuellement en cours d'exécution, exécutez la commande suivante :

```sh
docker compose -f ./docker-compose-nginx.yml ps 
```

Cela devrait afficher quelque chose de similaire à ceci :

![img_1.png](images/img_1.png)


Pour arrêter les conteneurs, il suffit d'exécuter :

```sh
docker compose -f ./docker-compose-nginx.yml stop
```

À ce stade, vous pourriez vous demander quelle est la différence entre un service, une image et un conteneur. Un service est simplement l'un des composants de votre application, comme indiqué dans `docker-compose.yml`. Chaque service fait référence à une image, qui est utilisée pour démarrer et arrêter des conteneurs basés sur cette image.

Pour vous aider à saisir la nuance, pensez à une image comme une classe et à un conteneur comme une instance de cette classe.

En parlant de programmation orientée objet, que diriez-vous de configurer PHP ?

---
**PHP**

À la fin de cette section, Nginx servira un simple fichier `index.php` via PHP-FPM, qui est le gestionnaire de processus le plus largement utilisé pour PHP.

Créez le fichier `docker-compose-php.yml` :

```yaml
# Services
services:

  # Service Nginx
  nginx:
    image: nginx:1.21
    ports:
      - 80:80
    volumes:
      - ./src:/var/www/php
      - ./.docker/nginx/conf.d:/etc/nginx/conf.d
    depends_on:
      - php

  # Service PHP
  php:
    image: php:8.1-fpm
    working_dir: /var/www/php
    volumes:
      - ./src:/var/www/php
```

Quelques éléments à noter ici : oublions le service Nginx un moment et concentrons-nous sur le nouveau service PHP. Nous partons de l'image `php:8.1-fpm`, correspondant à la balise `8.1-fpm` de l'image officielle de PHP, avec la version 8.1 et PHP-FPM. Pour l'instant, passons sur `working_dir` et concentrons-nous sur `volumes`. Cette section nous permet de définir des volumes (essentiellement des répertoires ou des fichiers uniques) que nous voulons monter dans le conteneur. Cela signifie essentiellement que nous pouvons mapper des répertoires et des fichiers locaux vers des répertoires et des fichiers dans le conteneur ; dans notre cas, nous voulons que Docker Compose monte le dossier `src` sous le répertoire `/var/www/php` du conteneur.

Qu'y a-t-il dans le dossier `src/` ? Rien pour l'instant, mais c'est là que nous allons placer notre code d'application. Une fois monté dans le conteneur, chaque modification apportée à notre code sera immédiatement disponible, sans nécessité de redémarrer le conteneur.

Créez le dossier `src` (au même niveau que `docker-compose-nginx-php.yml`) et ajoutez-y le fichier `index.php` suivant :

```php
<!DOCTYPE html>
<html>
    <head>
        <meta charset="UTF-8">
        <title>Hello from Docker-PHP</title>
        <style>
            .center {
                display: block;
                margin-left: auto;
                margin-right: auto;
                width: 50%;
            }
        </style>
    </head>
    <body>
<div class="center" style="width:480px"><iframe allow="fullscreen" frameBorder="0" height="320" src="https://giphy.com/embed/b5NHN5qM39wCznLiHl/video" width="480"></iframe></div>    </body>
</html>
```

Il contient uniquement un peu de HTML et de CSS, mais pour l'instant, l'important est de s'assurer que les fichiers PHP sont correctement servis.

Revenons au service Nginx : nous avons ajouté une section `volumes` également, où nous montons le répertoire contenant notre code, tout comme nous l'avons fait pour le service PHP (afin que Nginx obtienne une copie de `index.php`, sans quoi il retournerait une erreur `404 Not Found` en essayant d'accéder au fichier), et cette fois, nous voulons également importer la configuration du serveur Nginx qui pointera vers notre code d'application :

```yaml
volumes:
  - ./.docker/nginx/conf.d:/etc/nginx/conf.d
```

Créez le dossier `.docker/nginx/conf.d` et ajoutez-y le fichier `php.conf` suivant :

```nginx
server {
    listen 80 default_server;
    listen [::]:80 default_server;
    root   /var/www/php;
    index  index.php;

    location ~* \.php$ {
        fastcgi_pass   php:9000;
        include        fastcgi_params;
        fastcgi_param  SCRIPT_FILENAME $document_root$fastcgi_script_name;
        fastcgi_param  SCRIPT_NAME     $fastcgi_script_name;
    }
}
```

C'est une configuration minimale du serveur PHP-FPM. ; notez simplement que nous définissons `root` sur `/var/www/php`, qui est le répertoire sur lequel nous montons notre code d'application à la fois dans nos conteneurs Nginx et PHP, et que nous définissons `index` sur `index.php`.

La ligne suivante est également intéressante :

```nginx
fastcgi_pass php:9000;
```

Elle indique à Nginx de transférer les requêtes pour les fichiers PHP vers le port 9000 du conteneur PHP, qui est le port par défaut sur lequel PHP-FPM écoute. En interne, Docker Compose résoudra automatiquement le mot-clé `php` vers l'adresse IP privée attribuée au conteneur PHP.

C'est une autre excellente fonctionnalité de Docker Compose : au démarrage, il configurera automatiquement un réseau interne sur lequel chaque conteneur est découvrable via le nom de service.

Enfin, jetons un coup d'œil à la dernière section de configuration du service Nginx :

```yaml
depends_on:
  - php
```

Parfois, l'ordre dans lequel Docker Compose démarre les conteneurs est important. Comme nous voulons que Nginx transfère les requêtes PHP vers le port 9000 du conteneur PHP, une erreur suivante pourrait survenir si Nginx est prêt avant PHP :

```
[emerg] 1#1: host not found in upstream "php" in /etc/nginx/conf.d/php.conf:7
nginx_1  | nginx: [emerg] host not found in upstream "php" in /etc/nginx/conf.d/php.conf:7
nginx_1 exited with code 1
```

Cela entraîne l'arrêt du processus Nginx, et comme le conteneur Nginx ne fonctionnera que tant que le processus Nginx sera actif, le conteneur s'arrêtera également. La configuration `depends_on` garantit que le conteneur PHP démarrera avant celui de Nginx, ce qui nous évite une situation embarrassante.

Votre structure de répertoire et de fichiers devrait maintenant ressembler à ceci :

```
docker-tutorial/
├── .docker/
│   └── nginx/
│       └── conf.d/
│           └── php.conf
├── src/
│   └── index.php
└── docker-compose.yml
```

Nous sommes prêts pour un autre test. Retournez dans votre terminal et exécutez à nouveau la même commande (cette fois, l'image PHP sera téléchargée) :

```sh
docker compose -f ./docker-compose-nginx-php.yml up -d
```

Actualisez `localhost` : si tout s'est bien passé, vous devriez être accueilli par l'homme qui peut disparaître dans un peignoir de bain.

Modifiez `index.php` (modifiez le contenu de la balise `<title>`, par exemple) et rechargez la page : le changement devrait apparaître immédiatement.

Si vous exécutez `docker compose -f ./docker-compose-nginx-php.yml ps`, vous remarquerez que vous avez maintenant deux conteneurs en cours d'exécution : `workshop1-nginx-1 ` et `workshop1-php_1`.

![img_2.png](images/img_2.png)

Inspectons maintenant le conteneur PHP :

```sh
docker compose -f ./docker-compose-nginx-php.yml exec -ti php bash
```

En exécutant cette commande, nous demandons à Docker Compose d'exécuter Bash sur le conteneur PHP. Vous devriez obtenir un nouveau prompt indiquant que vous êtes actuellement sous `/var/www/php` : c'est ce que la configuration `working_directory` que nous avons précisé précédemment.

Exécutez simplement `ls` pour lister le contenu du répertoire : vous devriez voir `index.php`, ce qui est attendu car nous avons monté notre dossier local `src` sur le dossier `/var/www/php` du conteneur.

![img_4.png](images/img_4.png)

Exécutez `exit` pour quitter le conteneur.

Avant de passer à la prochaine section, On va voir un dernier truc. Retournez dans votre terminal et exécutez la commande suivante :

```sh
docker compose -f ./docker-compose-nginx-php.yml logs -f
```

Attendez que quelques logs s'affichent. Actualisez à nouveau `localhost` et regardez à nouveau votre terminal, qui devrait avoir imprimé de nouvelles lignes :

```
docker compose -f ./docker-compose-nginx-php.yml logs
```

Cette commande agrège les logs de chaque conteneur, ce qui est extrêmement utile pour le débogage : si quelque chose ne fonctionne pas, votre premier réflexe devrait toujours être de consulter les logs. Il est également possible d'afficher les informations d'un conteneur spécifique en ajoutant simplement le nom du service (par exemple `docker compose -f ./docker-compose-nginx-php.yml logs php`


**MYSQL**

Créer le fichier .env avec le contenu suivant :

```plaintext
MYSQL_ROOT_PASSWORD=root
MYSQL_ROOT_HOST=%
MYSQL_DATABASE=demo
```

Pour ajouter MySQL à votre configuration Docker Compose et compléter votre pile LEMP, Créez le fichier `docker-compose-nginx-php-mysql.yml` comme suit :

```yaml
# Services
services:

  # Service Nginx
  nginx:
    image: nginx:1.21
    ports:
      - 80:80
    volumes:
      - ./src:/var/www/php
      - ./.docker/nginx/conf.d:/etc/nginx/conf.d
    depends_on:
      - php

  # Service PHP
  php:
    build: ./.docker/php
    working_dir: /var/www/php
    volumes:
      - ./src:/var/www/php
    depends_on:
      mysql:
        condition: service_healthy

  # Service MySQL
  mysql:
    image: mysql/mysql-server:8.0
    environment:
       MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
       MYSQL_ROOT_HOST: ${MYSQL_ROOT_HOST}
       MYSQL_DATABASE: ${MYSQL_DATABASE}
    volumes:
      - ./.docker/mysql/my.cnf:/etc/mysql/my.cnf
      - mysqldata:/var/lib/mysql
    healthcheck:
      test: mysqladmin ping -h 127.0.0.1 -u root --password=$$MYSQL_ROOT_PASSWORD
      interval: 5s
      retries: 10

# Volumes
volumes:
  mysqldata:
```

### Créer les Répertoires et Fichiers Nécessaires

1. **Dockerfile pour le service PHP :**

   Créez le répertoire `.docker/php` et ajoutez un fichier `Dockerfile` avec le contenu suivant :

   ```Dockerfile
   FROM php:8.1-fpm

   RUN docker-php-ext-install pdo_mysql
   ```

PHP a besoin de l'extension pdo_mysql pour lire à partir d'une base de données MySQL. Bien qu'elle ne soit pas incluse dans l'image officielle, la description sur Docker Hub fournit des instructions pour installer facilement des extensions PHP. En haut de notre Dockerfile, nous indiquons que nous partons de l'image officielle, et nous procédons à l'installation de pdo_mysql avec une commande RUN. Et c'est tout ! La prochaine fois que nous démarrerons nos conteneurs, Docker Compose prendra en compte les changements et construira une nouvelle image basée sur la recette que nous avons donnée.

Beaucoup plus de choses peuvent être faites avec un Dockerfile, et bien que ce soit un exemple très basique, des cas d'utilisation plus avancés seront couverts dans des articles ultérieurs.

Pour l'instant, mettons à jour **index.php** pour tirer parti de la nouvelle extension


### Mettez à Jour Votre Fichier `index.php`

1. Mettez à jour votre fichier `src/index.php` pour se connecter à la base de données MySQL et afficher quelques informations de base :

```php
<!DOCTYPE html>
<html>
    <head>
        <meta charset="UTF-8">
        <title>Hello there</title>
        <style>
            body {
                font-family: "Arial", sans-serif;
                font-size: larger;
            }

            .center {
                display: block;
                margin-left: auto;
                margin-right: auto;
                width: 50%;
            }
        </style>
    </head>
    <body>
      <div class="center" style="width:480px"><iframe allow="fullscreen" frameBorder="0" height="320" src="https://giphy.com/embed/b5NHN5qM39wCznLiHl/video" width="480"></iframe></div>    </body>
        <?php
        $connection = new PDO('mysql:host=mysql;dbname=demo;charset=utf8', 'root', 'root');
        $query      = $connection->query("SELECT TABLE_NAME FROM information_schema.TABLES WHERE TABLE_SCHEMA = 'demo'");
        $tables     = $query->fetchAll(PDO::FETCH_COLUMN);

        if (empty($tables)) {
            echo '<p class="center">Aucune table dans la Base <code>demo</code>.</p>';
        } else {
            echo '<p class="center">Base de données <code>demo</code> contient les tables suivantes:</p>';
            echo '<ul class="center">';
            foreach ($tables as $table) {
                echo "<li>{$table}</li>";
            }
            echo '</ul>';
        }
        ?>
    </body>
</html>
```
Le principal changement est l'ajout de quelques lignes de code PHP pour se connecter à une base de données qui n'existe pas encore.

Jetons maintenant un coup d'œil au service MySQL dans docker-compose.yml :

   ```php
# MySQL Service
mysql:
  image: mysql/mysql-server:8.0
  environment:
    MYSQL_ROOT_PASSWORD: root
    MYSQL_ROOT_HOST: "%"
    MYSQL_DATABASE: demo
  volumes:
    - ./.docker/mysql/my.cnf:/etc/mysql/my.cnf
    - mysqldata:/var/lib/mysql
  healthcheck:
    test: mysqladmin ping -h 127.0.0.1 -u root --password=$$MYSQL_ROOT_PASSWORD
    interval: 5s
    retries: 10
   ```

La section **image** pointe vers l'image de MySQL Server pour la version 8.0, et elle est suivie d'une section que nous n'avons pas encore abordée : environment. Elle contient trois clés – MYSQL_ROOT_PASSWORD, MYSQL_ROOT_HOST et MYSQL_DATABASE – qui sont des variables d'environnement définies sur le conteneur lors de sa création. Elles nous permettent de définir le mot de passe root, d'autoriser les connexions depuis n'importe quelle adresse IP et de créer une base de données par défaut respectivement.

En d'autres termes, une base de données de démonstration sera automatiquement créée lorsque le conteneur démarrera.

Après la clé environment, on retrouve maintenant la section volumes qui nous est familière. Le premier volume est un fichier de configuration que nous utiliserons pour définir l'ensemble de caractères par défaut à utf8mb4_unicode_ci, ce qui est assez courant de nos jours.

2. **Configuration MySQL :**
Créez le dossier `.docker/mysql`  et ajoutez-y le fichier my.cnf suivant :

   ```ini
   [mysqld]
   collation-server     = utf8mb4_unicode_ci
   character-set-server = utf8mb4
   ```

Le deuxième volume a une apparence un peu différente de ce que nous avons vu jusqu'à présent : au lieu de pointer vers un dossier local, il fait référence à un volume nommé défini dans une nouvelle section volumes qui se trouve au même niveau que services :

```php
# Volumes
volumes:
  mysqldata:
```

Nous avons besoin d'un tel volume parce que sans lui, chaque fois que le conteneur du service MySQL est détruit, la base de données est détruite avec lui. Pour la rendre persistante, nous indiquons au conteneur MySQL d'utiliser le volume mysqldata pour stocker les données localement, local étant le pilote par défaut (comme les réseaux, les volumes viennent avec divers pilotes et options que vous pouvez découvrir ici). En conséquence, un répertoire local est monté sur le conteneur, la différence étant que, au lieu de spécifier lequel, nous laissons Docker Compose choisir un emplacement.

La dernière section est une nouveauté : healthcheck. Elle nous permet de spécifier à quelles conditions un conteneur est prêt, par opposition à simplement démarré. Dans ce cas, il ne suffit pas de démarrer le conteneur MySQL - nous voulons également créer la base de données avant que le conteneur PHP n'essaie d'y accéder. En d'autres termes, sans ce contrôle de santé, le conteneur PHP pourrait essayer d'accéder à la base de données même si elle n'existe pas encore, ce qui provoquerait des erreurs de connexion.

C'est ce que ces lignes dans la description du service PHP signifiaient :

```yaml
depends_on:
  mysql:
    condition: service_healthy
```

Par défaut, depends_on attendra simplement que les conteneurs référencés soient démarrés, sauf si nous spécifions autrement. Ce contrôle de santé pourrait ne pas fonctionner du premier coup ; c'est pourquoi nous le configurons pour réessayer toutes les 5 secondes jusqu'à 10 fois, en utilisant les clés interval et retries respectivement.

Le contrôle de santé lui-même utilise mysqladmin, un programme d'administration de serveur MySQL, pour pinguer le serveur jusqu'à obtenir une réponse. Il le fait en utilisant l'utilisateur root et la valeur définie dans la variable d'environnement MYSQL_ROOT_PASSWORD comme mot de passe (qui est également root dans notre cas).

Retournez à votre terminal et exécutez à nouveau la commande `docker compose -f ./docker-compose-nginx-php-mysql.yml up -d`. Une fois le téléchargement de l'image MySQL terminé et tous les conteneurs en cours d'exécution, actualisez localhost. Vous devriez voir ceci :

![img_6.png](images/img_6.png)


### Démarrer les Conteneurs

Pour démarrer les conteneurs, exécutez les commandes suivantes dans votre terminal :

```sh
docker compose -f ./docker-compose-nginx-php.yml down -v

docker compose -f ./docker-compose-nginx-php-mysql.yml up -d
```
**Remarque**
-v ou --volumes : Cette option supplémentaire indique à Docker Compose de supprimer également tous les volumes associés aux services définis dans le fichier docker-compose.yml. Cela signifie que les données stockées dans ces volumes seront perdues.

### Vérifier les Logs

Vous pouvez surveiller les logs pour vous assurer que tout fonctionne correctement :

```sh
docker compose -f ./docker-compose-nginx-php-mysql.yml logs -f

```

### Inspecter le Conteneur PHP

Pour accéder au conteneur PHP et vérifier le contenu du répertoire :

```sh
docker compose -f ./docker-compose-nginx-php-mysql.yml php exec -ti bash
ls
exit
```

En suivant ces étapes, vous devriez maintenant avoir une pile LEMP entièrement fonctionnelle avec Nginx servant des fichiers PHP et se connectant à une base de données MySQL.


Maintenant, Nginx sert des fichiers PHP qui peuvent se connecter à une base de données MySQL. Les prochaines étapes consistent à améliorer notre configuration, en commençant par voir comment interagir avec la base de données de manière conviviale.

**phpMyAdmin**

Lorsqu'il s'agit de travailler avec une base de données MySQL, phpMyAdmin reste un choix populaire ; heureusement, ils fournissent une image Docker qui est assez simple à configurer.

Ouvrez le fichier `docker-compose-nginx-php-mysql.yml` et ajoutez la configuration de service suivante après celle de MySQL :

```yaml
# Service PhpMyAdmin
phpmyadmin:
  image: phpmyadmin/phpmyadmin:5
  ports:
    - 8080:80
  environment:
    PMA_HOST: mysql
  depends_on:
    mysql:
      condition: service_healthy
```

**NB.** Pour rester dans la même démarche, nous allons créer un nouveau fichier `docker-compose-nginx-php-mysql.yml`.
Comme d'habitude, executer la commande suivante pour faire un Clean:

```bash
docker compose -f ./docker-compose-nginx-php-mysql.yml down -v
```

Nous démarrons avec la version 5 de l'image et nous mappions le port 8080 de la machine locale sur le port 80 du conteneur. Nous indiquons que le conteneur MySQL doit être démarré et prêt en premier avec `depends_on`, et nous définissons l'hôte auquel phpMyAdmin doit se connecter en utilisant la variable d'environnement `PMA_HOST` (rappelez-vous que Docker Compose résoudra automatiquement `mysql` vers l'adresse IP privée qui lui est attribuée).

Sauvegardez les modifications et exécutez `docker compose -f ./docker-compose-nginx-php-mysql-phpmyadmin.yml up -d`. L'image sera téléchargée, puis, une fois que tout est prêt, visitez `localhost:8080` :

![img_5.png](images/img_5.png)

Connectez-vous avec `root` / `root` comme nom d'utilisateur et mot de passe, créez quelques tables dans la base de données `demo` et actualisez `localhost` pour confirmer qu'elles sont correctement répertoriées.

![img_7.png](images/img_7.png)


Et voilà ! C'était facile, n'est-ce pas ?

![img_8.png](images/img_8.png)

Passons maintenant à la configuration d'un nom de domaine approprié pour notre application.

---
Voici la traduction en français :

# Nom de domaine

Bien que l'accès à localhost fonctionne, ce n'est pas particulièrement convivial.

Remplacez le contenu de .docker/nginx/conf.d/php.conf par ceci :

```nginx
server {
    listen      80;
    listen      [::]:80;
    server_name mylempworkshop.domain;
    root        /var/www/php;
    index       index.php;

    location ~* \.php$ {
        fastcgi_pass   php:9000;
        include        fastcgi_params;
        fastcgi_param  SCRIPT_FILENAME $document_root$fastcgi_script_name;
        fastcgi_param  SCRIPT_NAME     $fastcgi_script_name;
    }
}
```

Nous avons essentiellement supprimé `default_server` (puisque le serveur sera désormais identifié par un nom de domaine) et ajouté la configuration `server_name`, en lui donnant la valeur `mylempworkshop.domain`, qui sera l'adresse de notre application.

Il reste une étape supplémentaire à faire pour que cela fonctionne : comme `mylempworkshop.domain` n'est pas un véritable nom de domaine (il n'est pas enregistré nulle part), vous devez modifier le fichier hosts de votre machine locale pour le reconnaître.

**Où trouver le fichier hosts ?**

Sur les systèmes basés sur UNIX (essentiellement les distributions Linux et macOS), il se trouve dans /etc/hosts. Sur Windows, il devrait être situé dans c:\windows\system32\drivers\etc\hosts. Vous devrez l'éditer en tant qu'administrateur (ce tutoriel devrait vous aider si vous n'êtes pas sûr de la manière de procéder).

Ajoutez la ligne suivante à votre fichier hosts et enregistrez-le :

```
127.0.0.1 mylempworkshop.domain
```

Étant donné que nous n'avons pas mis à jour docker-compose.yml ni aucun Dockerfile cette fois-ci, un simple `docker compose up -d` ne suffira pas pour que Docker Compose prenne en compte les modifications. Nous devons lui indiquer explicitement de redémarrer les conteneurs afin que le processus Nginx soit relancé et que la nouvelle configuration soit prise en compte :

```
docker compose -f ./docker-compose-nginx-php-mysql-phpmyadmin.yml restart
```

Votre application est maintenant disponible à l'adresse `http://mylempworkshop.domain`, ainsi qu'à localhost.

![img_9.png](images/img_9.png)

# Variables d'environnement :


Nous y sommes presque ! La dernière chose que je veux vous montrer aujourd'hui est comment définir des variables d'environnement pour l'ensemble du projet Docker Compose, plutôt que pour un service spécifique comme nous l'avons fait jusqu'à présent (en utilisant la section environment dans docker-compose.yml).

Avant de procéder, j'aimerais que vous listiez les conteneurs actuels :

```
docker compose  -f ./docker-compose-nginx-php-mysql-phpmyadmin.yml ps
```
![img_10.png](images/img_10.png)

Remarquez comment chaque conteneur est préfixé par le nom de votre répertoire de projet (qui serait workshop1 dans mon cas).

Maintenant, avant de continuer, détruisons nos conteneurs et volumes actuels pour repartir à zéro :

```bash
docker compose  -f ./docker-compose-nginx-php-mysql-phpmyadmin.yml down -v
```

Ajouter dans le fichier .env avec le contenu suivant :

```plaintext
COMPOSE_PROJECT_NAME=demo
```

Enregistrez le fichier, puis exécutez à nouveau `docker compose up -d`, suivi de `docker compose ps` : chaque conteneur est maintenant préfixé par demo_.

![img_11.png](images/img_11.png)

Pourquoi est-ce important ? En attribuant un nom unique à votre projet, vous vous assurez qu'il n'y aura pas de collision de noms avec d'autres projets. Si plusieurs projets Docker sur votre système partagent le même nom ou le même nom de répertoire, et que plus d'un utilise un service appelé nginx, Docker pourrait signaler qu'un autre conteneur nommé xxx_nginx existe déjà lorsque vous démarrez un environnement Docker.

Bien que cela puisse ne pas sembler essentiel, c'est un moyen simple d'éviter des problèmes potentiels à l'avenir et d'assurer une certaine cohérence au sein de l'équipe.

Voici à quoi devrait ressembler la structure finale du répertoire et des fichiers :

```plaintext
workshop1/
├── .docker/
│   ├── mysql/
│   │   └── my.cnf
│   ├── nginx/
│   │   └── conf.d/
│   │       └── php.conf
│   └── php/
│       └── Dockerfile
├── src/
│   └── index.php
├── .env
└── docker-compose-nginx-php-mysql-phpmyadmin.yml
```

Cela conclut ce que nous avons besoin de voir concernant les variables d'environnement pour cet article, mais vous pouvez en apprendre davantage à leur sujet [ici](https://example.com).

**Récapitulatif des commandes et nettoyage de votre environnement**

Voici un résumé toutes les commandes que nous avons utilisées jusqu'à présent, et ajouter quelques commandes supplémentaires pour nettoyer votre environnement si vous le souhaitez. Ceci peut servir de référence à laquelle vous pouvez facilement revenir, surtout au début.

Rappelez-vous de les exécuter depuis le répertoire de votre projet.

Démarrer et exécuter les conteneurs en arrière-plan :

```bash
docker compose up -d
```

Si vous modifiez docker-compose.yml, une image ou un Dockerfile, exécuter à nouveau cette commande prendra en compte les modifications automatiquement.

Redémarrer les conteneurs :

```bash
docker compose restart
```

Utile lorsque des changements nécessitent un redémarrage d'un processus, par exemple redémarrer Nginx pour prendre en compte des changements de configuration serveur.

Lister les conteneurs :

```bash
docker compose ps
```

Surveiller les journaux des conteneurs :

```bash
docker compose logs [service]
```

Remplacez [service] par le nom d'un service (par exemple nginx) pour afficher les journaux de ce service uniquement.

Arrêter les conteneurs :

```bash
docker compose stop
```

Arrêter et/ou détruire les conteneurs :

```bash
docker compose down
```

Arrêter et/ou détruire les conteneurs et leurs volumes (y compris les volumes nommés) :

```bash
docker compose down -v
```

Supprimer tout, y compris les images et les conteneurs orphelins :

```bash
docker compose down -v --rmi all --remove-orphans
```

Les conteneurs orphelins sont des conteneurs laissés derrière eux qui correspondaient autrefois à un service Docker Compose mais qui ne sont plus connectés à rien, ce qui arrive parfois lors de la construction de votre configuration Docker.



