# Atelier 01 : Padel365 au crible des 12 facteurs et de l'élasticité

### Objectifs Pédagogiques :
* **Évaluer** si une application est prête à être conteneurisée, en confrontant l'existant aux **12 facteurs**.
* **Retrouver** dans le code de Padel365 comment la version cloud native répond à chaque facteur.
* **Distinguer** les serveurs « pets » et « cattle », et **relier** l'élasticité à l'absence d'état.
* **Associer** chaque composant de Padel365 à un modèle de service cloud (IaaS, PaaS, CaaS, SaaS) et à une brique managée.

> Programme MG918 : chapitre 1 « Concepts introductifs » (besoins métiers, applications en 12 facteurs, applications cloud natives, IaaS / PaaS / SaaS et briques cloud, architecture élastique : « pets » et « cattle ») · Objectifs « Comprendre les principes fondamentaux de la conteneurisation » et « Évaluer les bénéfices et les impacts des architectures microservices »

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) : AWS CloudShell, `ssh bootstrap`.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab.
* **Format :** en binôme. Une partie se fait **sans clavier** (discussion sur papier), l'autre dans le dépôt.
* **Branche :** `main` (lecture seule : vous ne modifiez rien dans cet atelier).
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**.

</div>

---

## Contexte Métier

Padel365 tourne aujourd'hui sur **la VM de son fondateur** : Java, PostgreSQL et Nginx installés à la main sur le même serveur. Le mot de passe de la base est écrit dans `/opt/padel/config.properties`, les sessions des joueurs sont gardées en mémoire, les journaux s'écrivent dans `/var/log/padel`, et un redémarrage prend trois minutes. Chaque mise en production prend une journée, et le pic du samedi soir fait tomber le site.

L'équipe veut passer aux conteneurs. Mais **conteneuriser une application qui ne respecte pas les 12 facteurs, c'est déplacer les problèmes** : avant d'écrire le moindre Dockerfile, l'architecte vérifie que l'application s'y prête.

```text
VM du fondateur                                 Padel365 cloud native (dépôt GitLab)
┌──────────────────────────────────────┐        ┌───────────┐   ┌────────────────┐   ┌──────────────┐
│ Nginx + Java + PostgreSQL            │  ───►  │ web       │──►│ api            │──►│ PostgreSQL   │
│ config.properties, /var/log/padel    │        │ (Nginx)   │   │ (Spring Boot)  │   │ (service     │
│ sessions en mémoire                  │        └───────────┘   └────────────────┘   │  externe)    │
└──────────────────────────────────────┘                                             └──────────────┘
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Pas besoin de savoir programmer : on lit des fichiers de configuration, pas du code Java.
* Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez le terminal `bootstrap`, puis récupérez Padel365.

**AWS CloudShell**

```bash
# Ouvre un terminal sur la machine bootstrap (sortie : exit)
ssh bootstrap
```

**Terminal `bootstrap`**

```bash
# Clone Padel365, sauf si c'est déjà fait (identifiant GitLab, puis jeton comme mot de passe)
[ -d ~/padel365 ] || git clone "$GITLAB_URL/padel365/padel365.git" ~/padel365
# Se place dans le dépôt
cd ~/padel365
# Revient sur la branche principale, à jour
git stash -u -q; git switch main && git pull -q
# Liste le contenu du dépôt
ls
```

Git demande votre identifiant GitLab, puis votre **jeton d'accès** comme mot de passe.

---

## Exercice 1 : L'audit des 12 facteurs

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Docker et Kubernetes **supposent** certains facteurs : configuration dans l'environnement (3), processus sans état (6), démarrage rapide et arrêt propre (9), journaux sur la sortie standard (11).
* Un facteur non respecté ne se voit pas avec une instance : il casse dès qu'on en lance trois.

</div>

### Étape 1 : Diagnostiquer la VM (sans clavier)

**À faire :** en binôme, recopiez le tableau ci-dessous sur une feuille. Pour chaque facteur, remplissez la colonne « Situation sur la VM » à partir du contexte métier, et notez si elle est conforme.

| Facteur | Situation sur la VM du fondateur | Conforme ? | Réponse dans le dépôt Padel365 (fichier) |
| :--- | :--- | :---: | :--- |
| 3 · Configuration | | | |
| 4 · Services externes | | | |
| 6 · Processus sans état | | | |
| 9 · Jetable | | | |
| 10 · Parité dev/prod | | | |
| 11 · Logs | | | |
| 12 · Processus d'administration | | | |

<details class="tip" markdown>
<summary><strong>Indice : relire les 12 facteurs</strong></summary>

Reprenez la slide « L'application en 12 facteurs » du module 1 : chaque facteur tient en une phrase. Pour chaque ligne, demandez-vous : « que se passe-t-il si je lance **trois** copies de cette application sur trois machines ? »

</details>

### Étape 2 : Chercher les réponses dans le dépôt

**À faire :** pour chaque facteur, retrouvez dans le dépôt le fichier qui y répond et notez-le dans la dernière colonne.

**Terminal `bootstrap`**

```bash
# La configuration de l'API : valeurs par défaut, surchargées par l'environnement
cat api/src/main/resources/application.yaml
# Où la configuration est-elle fournie en conteneur (Compose) et sur Kubernetes ?
grep -n "SPRING_DATASOURCE" compose.yaml k8s/api.yaml
# Le mot de passe est-il versionné ? Où est le modèle du fichier de secrets ?
cat .gitignore | grep -n "env"; cat .env.example
# Les migrations de schéma, jouées au démarrage de l'API
ls api/src/main/resources/db/migration
# L'arrêt propre des requêtes en cours
grep -n "shutdown" api/src/main/resources/application.yaml
```

<details class="tip" markdown>
<summary><strong>Indice : l'état (facteur 6) et les journaux (facteur 11)</strong></summary>

* Cherchez une session ou un cookie dans l'API : `grep -rn -i "session" api/src/main/java | head`. Ne rien trouver est une réponse.
* Cherchez un fichier de journaux : `grep -rn "logging.file\|/var/log" api/src/main/resources`. Sans fichier, où vont les journaux d'une application Spring Boot ?

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Lequel des facteurs non conformes sur la VM empêcherait de lancer **trois** instances de l'API derrière un répartiteur de charge ? Que verraient les joueurs ?
2. `application.yaml` contient `password: formation`. Est-ce une faille ? Qu'est-ce qui la remplace en conteneur et sur Kubernetes ?
3. Les migrations Flyway (`V1__schema.sql`, `V2__donnees_demo.sql`) sont jouées par l'API à son démarrage. À quel facteur cela répond-il, et quel problème de la VM cela supprime-t-il ?
4. La base PostgreSQL est désignée par une URL (`SPRING_DATASOURCE_URL`). Qu'est-ce que cela permet de changer **sans toucher au code** entre le développement et la production ?

</div>

---

## Exercice 2 : « Pets » ou « cattle » ? Concevoir élastique

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un serveur **« pet »** a un nom, on le soigne à la main, il est irremplaçable. Le **« cattle »** est numéroté et remplacé sans état d'âme.
* L'**élasticité** (ajouter des instances le samedi soir, les retirer le dimanche) suppose du *cattle* : ce qui garde un état part vers un **service managé** (base, stockage objet, file d'attente).

</div>

**À faire :** en binôme, sans clavier, recopiez et remplissez le tableau : pour chaque élément de Padel365, est-il aujourd'hui un *pet* ou du *cattle* ? Où le placeriez-vous dans le cloud, et avec quel modèle de service ?

| Élément de Padel365 | Pet ou cattle aujourd'hui ? | Demain, dans le cloud | Modèle (IaaS, PaaS, CaaS, SaaS) |
| :--- | :---: | :--- | :---: |
| La VM du fondateur | | | |
| L'API Spring Boot | | | |
| Le frontend Nginx | | | |
| La base PostgreSQL | | | |
| Les photos téléversées par les joueurs | | | |
| L'envoi des courriels de résultats | | | |
| Les journaux de l'application | | | |

<details class="tip" markdown>
<summary><strong>Indice : les briques du cloud</strong></summary>

Reprenez les diapositives « IaaS, CaaS, PaaS, FaaS, SaaS : qui gère quoi ? » et « Les briques cloud » : machine virtuelle (IaaS), base de données managée (PaaS), stockage objet (S3, Blob Storage), file d'attente (SQS, Service Bus), service de courriel (SaaS), plateforme de conteneurs (CaaS).

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quels éléments pourrait-on multiplier le samedi soir et supprimer le dimanche ? Lesquels non, et pourquoi ?
2. Quel facteur de l'exercice 1 rend l'API « cattle » ? Que faudrait-il changer si elle gardait les photos sur son disque ?
3. Plus on monte vers le SaaS, que gagne-t-on ? Que perd-on ?

</div>

---

## À retenir

* **Conteneuriser n'est pas moderniser** : on vérifie d'abord les 12 facteurs, surtout la configuration (3), l'absence d'état (6), le démarrage rapide (9) et les journaux sur la sortie standard (11).
* Dans Padel365, la configuration vient de l'**environnement** (`SPRING_DATASOURCE_*`), la base est un **service externe** désigné par une URL, et le schéma est créé par l'application au démarrage (Flyway).
* Un composant **sans état** est du *cattle* : on le multiplie et on le remplace à volonté, c'est la condition de l'**élasticité**.
* Ce qui garde un état (base, fichiers, files de messages) part vers des **services managés** : on choisit son niveau de service, de l'IaaS au SaaS.

Padel365 est prête pour le cloud. Encore faut-il des **machines reproductibles** pour la faire tourner : l'Atelier 02 crée et détruit un environnement complet **depuis du code**, puis compare ces VM à un conteneur.

---

## Critères de Validation (Checklist)

- [ ] Votre tableau des 12 facteurs est rempli pour les 7 facteurs, avec un fichier du dépôt pour chacun.
- [ ] Vous savez expliquer pourquoi des sessions en mémoire empêchent de lancer trois instances de l'API.
- [ ] Le tableau « pets ou cattle » est rempli pour les 7 éléments, avec un modèle de service pour chacun.
- [ ] Vous savez dire ce qui, dans Padel365, peut être multiplié pour absorber le pic du samedi soir.

---

👉 Rendez-vous à l'[Atelier 02 : Infrastructure as Code, puis conteneur contre VM](../02-IaC-OpenTofu-Ansible/README.md).
