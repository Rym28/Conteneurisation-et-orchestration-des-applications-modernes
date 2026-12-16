# Atelier 01 : Workflow collaboratif avec Git

### Objectifs Pédagogiques :
* **Cloner** le dépôt du projet fil rouge Padel365 et **explorer** son historique, ses branches et son arborescence.
* **Créer** une branche de fonctionnalité, **committer** une évolution avec un message explicite et la **pousser** sur le serveur GitLab.
* **Ouvrir** une Merge Request, **relire** celle d'un collègue et **intégrer** une demande de correction issue de la revue.
* **Distinguer** le workflow par branches de fonctionnalité du trunk-based development, et **expliquer** le rôle de la Merge Request dans l'intégration continue.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). **Créé à l'Atelier 00 :** votre jeton d'accès GitLab. Les commandes se tapent dans le **Terminal `bootstrap`** (ouvert depuis AWS CloudShell avec `ssh bootstrap`), où Git est installé ; GitLab s'ouvre dans votre navigateur. Rien ne s'installe sur votre poste.
* **Fournis par le formateur :** votre identifiant GitLab, le nom de votre **relecteur** (il relira votre Merge Request) et celui de la personne dont vous relirez la Merge Request. À deux, c'est la même personne ; à trois, les relectures tournent (A relit B, B relit C, C relit A) et, si le serveur utilise un certificat interne, le fichier de ce certificat.
* Les adresses de l'usine (`$GITLAB_URL`, `$REGISTRE`) ont été enregistrées à l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) ; si `echo $GITLAB_URL` n'affiche rien, fermez puis rouvrez le terminal `bootstrap`.
* **Branches :** vous partez de `pratique-2.1-depart`, protégée (personne n'y pousse ni n'y fusionne). Vous en tirez **votre branche d'intégration**, `integration-<prenom>` : c'est elle que votre Merge Request visera, et votre relecteur la fusionnera.

</div>

---

## Contexte Métier

L'équipe Padel365 grandit : plusieurs développeurs modifient maintenant l'API en même temps. Jusqu'ici, chacun poussait directement sur la branche principale. Résultat : la semaine dernière, une modification non relue a cassé le classement en production, et personne n'a su dire **quelle version tournait** au moment de l'incident.

Deux décisions ont été prises :

1. **Plus aucun commit direct sur la branche principale** : toute évolution passe par une branche de fonctionnalité et une **Merge Request** relue par un collègue.
2. **L'API doit dire quelle version elle exécute** : un point d'entrée `GET /api/version` renverra le nom de l'application, sa version et le commit Git d'origine. Il servira dans tous les ateliers suivants à vérifier qu'un déploiement a bien eu lieu.

Votre mission : livrer ce point d'entrée en respectant le nouveau workflow.

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Les encadrés **« Résultat attendu »** montrent ce que votre terminal doit afficher : ouvrez-les **après** avoir lancé les commandes et répondu aux questions, pour vérifier.
* **C'est vous qui écrivez.** Un tableau vous dit ce qu'il faut obtenir ; les encadrés **« Indice »** vous aident par paliers. Toutes les commandes sont données, dans le texte ou dans un encadré replié.
* Remplacez partout `<prenom>` par votre prénom en minuscules, sans accent (exemple : `lea`).
* Pour recommencer l'atelier à tout moment : `atelier 01`, puis reprenez à l'étape 2. Votre ancien dossier est mis de côté, rien n'est perdu.
* Les captures suivent **Léa**, qui travaille à deux avec **Hugo** (ils se relisent mutuellement), sur un serveur de démonstration en HTTP (`http://gitlab.local`). Vos numéros de commit et l'adresse de votre serveur seront différents.
* Dans les captures de GitLab, la Merge Request vise encore `pratique-2.1-depart` : chez vous, elle vise **votre** branche `integration-<prenom>`.

</div>

---

## Exercice 1 : Cloner le dépôt du projet fil rouge

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un `git clone` rapatrie **tout l'historique** et toutes les branches du dépôt, pas seulement les fichiers.
* La différence entre une branche **locale** et une branche **distante** (`origin/...`).

</div>

### Étape 1 : Configurer votre identité Git

Chaque commit porte le nom et l'adresse de son auteur. Configurez-les une fois pour toutes sur `bootstrap` :

**À faire :** déclarez votre nom et votre adresse, remplacés par les vôtres, puis vérifiez la configuration.

**Terminal `bootstrap`**

```bash
# Nom qui signera vos commits
git config --global user.name "Prénom Nom"
# Adresse associée à vos commits
git config --global user.email "prenom.nom@exemple.fr"
# Nom de la branche créée par défaut dans un nouveau dépôt
git config --global init.defaultBranch main
# Affiche toute votre configuration globale
git config --global --list
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Configuration de l'identité Git de Léa, affichée par git config --global --list](img/atelier01-01-git-config.png)

</details>

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Authentification HTTPS sur GitLab</strong></p>

Lors du premier `git clone` ou `git push`, Git demande un identifiant et un mot de passe. Saisissez votre identifiant GitLab et, comme mot de passe, le **jeton d'accès personnel** créé à l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md) (portées `read_repository`, `write_repository`, `read_registry`, `write_registry`).

Le jeton est la bonne pratique : il est limité en portée, il expire, et il se révoque sans changer de mot de passe. Un jeton ne s'écrit jamais dans un fichier du dépôt.

</div>

**À faire :** demandez à Git de **retenir** votre identifiant et votre jeton, pour ne les saisir qu'une seule fois, au premier `git clone`.

**Terminal `bootstrap`**

```bash
# Enregistre l'identifiant et le jeton au premier usage, puis les réutilise pour tous les dépôts
git config --global credential.helper store
```

Au premier `git clone` (étape 2), Git demande encore l'identifiant et le jeton, puis les range dans le fichier `~/.git-credentials` : les `git pull`, `git push` et `git clone` suivants, dans tous les ateliers, ne les demandent plus.

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Le jeton est enregistré en clair</strong></p>

`~/.git-credentials` contient votre jeton lisible par qui accède à votre compte sur `bootstrap`. C'est acceptable ici : la machine est à vous seul et le jeton est limité à la formation. Ce fichier ne se copie jamais dans un dépôt. Si vous vous trompez de jeton, ou s'il change : supprimez ce fichier (`rm ~/.git-credentials`) et Git vous le redemandera.

</div>

### Étape 2 : Cloner le dépôt

**À faire :** clonez le dépôt Padel365 depuis le GitLab de l'usine, puis entrez dans le dossier créé.

**Terminal `bootstrap`**

```bash
# Revient dans votre dossier personnel
cd ~
# Copie tout le dépôt (fichiers, historique, branches) dans le dossier padel365
git clone "$GITLAB_URL/padel365/padel365.git"
# Entre dans le dépôt cloné
cd padel365
```

<details class="tip" markdown>
<summary><strong>Le clone échoue : <code>destination path 'padel365' already exists</code></strong></summary>

Le dossier existe déjà (essai précédent ou autre atelier). Lancez `atelier 01` : il le met de côté, sans rien supprimer. Puis relancez le bloc de clone.

</details>

<details class="warning" markdown>
<summary><strong>Le clone échoue : <code>certificate subject name (...) does not match target host name</code></strong></summary>

`$GITLAB_URL` contient une ancienne adresse de l'usine : votre `bootstrap` n'a pas récupéré la dernière version de `usine.env`. Mettez à jour le dépôt de la formation, rechargez les adresses, vérifiez, puis relancez le bloc de clone.

**Terminal `bootstrap`**

```bash
# Met à jour le dépôt de la formation (il contient usine.env, les adresses de l'usine)
git -C ~/formation pull
# Recharge les adresses dans ce terminal
source ~/formation/labs/00-Installation-Cluster-CloudShell/usine.env
# Doit afficher l'adresse donnée dans l'onglet « Usine : adresses et comptes » du site
echo $GITLAB_URL
```

</details>

<details class="warning" markdown>
<summary><strong>Le clone échoue sur une erreur de certificat</strong></summary>

Message affiché : `SSL certificate problem: self-signed certificate` (ou `unable to get local issuer certificate`).

Le serveur de formation utilise un certificat interne, que `bootstrap` ne connaît pas. Déclarez à Git le certificat fourni par le formateur, **pour ce serveur uniquement** :

**À faire :** déclarez le certificat du formateur pour le seul serveur GitLab, puis relancez le clone.

**Terminal `bootstrap`**

```bash
# Fait confiance au certificat ~/gitlab.crt, uniquement pour le GitLab de l'usine
git config --global "http.$GITLAB_URL/.sslCAInfo" ~/gitlab.crt
```

Puis relancez le `git clone`. N'utilisez pas `git config --global http.sslCAInfo …` sans adresse : Git ne ferait plus confiance qu'à ce certificat, et l'accès à GitHub ou à tout autre serveur HTTPS échouerait. Ne désactivez jamais la vérification (`http.sslVerify false`).

</details>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Clonage du dépôt Padel365 : Git rapatrie tous les objets de l'historique](img/atelier01-02-git-clone.png)

</details>

### Étape 3 : Explorer l'historique et les branches

**À faire :** affichez l'historique de toutes les branches, puis la liste des branches locales et distantes.

**Terminal `bootstrap`**

```bash
# Les 15 derniers commits de toutes les branches, une ligne par commit, en graphe
git log --oneline --graph --all -15
# Les branches locales (sur bootstrap)
git branch
# Les branches distantes (sur le serveur GitLab)
git branch -r
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Historique, branche locale main et branches distantes origin/…](img/atelier01-03-git-log-branches.png)

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de branches **locales** avez-vous ? Combien de branches **distantes** ?
2. Que représente le préfixe `origin/` devant le nom d'une branche ?
3. Affichez le dernier commit de la branche `main`. Relevez son **message** (le texte qui décrit la modification) et son **auteur** (ligne `Author:`).

</div>

<details class="tip" markdown>
<summary><strong>Indice : afficher le dernier commit d'une branche</strong></summary>

`git log -1 main` affiche le dernier commit de `main` avec son auteur et sa date.

</details>

### Étape 4 : Se placer sur la branche de départ

**À faire :** placez-vous sur la branche de départ de l'atelier et vérifiez l'état de votre copie de travail.

**Terminal `bootstrap`**

```bash
# Crée la branche locale pratique-2.1-depart à partir de la branche distante, et s'y place
git switch pratique-2.1-depart
# Indique la branche courante et les fichiers modifiés
git status
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![git switch crée la branche locale pratique-2.1-depart qui suit origin/pratique-2.1-depart](img/atelier01-04-git-switch-depart.png)

</details>

**À faire :** ouvrez `VersionController.java`, la classe Java qui donnera la version de l'application. Repérez la ligne qui commence par `// TODO` : c'est là que vous écrirez votre code à l'exercice 2. Ne modifiez rien pour l'instant et quittez avec `Ctrl+Q`.

**Terminal `bootstrap`**

```bash
# Ouvre le fichier dans l'éditeur micro (Ctrl+Q pour quitter sans modifier)
micro api/src/main/java/fr/padel365/version/VersionController.java
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![VersionController.java ouvert dans micro : la ligne // TODO (ligne 26) est juste avant la dernière accolade](img/atelier01-16-micro-todo.png)

</details>

La classe existe, mais le point d'entrée `GET /api/version` n'est pas encore écrit : un commentaire `TODO` indique où l'ajouter.

<div class="admonition info" markdown>
<p class="admonition-title"><strong>À quoi sert <code>GET /api/version</code> ?</strong></p>

C'est l'**étiquette de l'application** : elle dit quelle version tourne et de quel commit Git elle vient. `GET` est une requête HTTP de lecture (elle ne modifie rien) ; `/api/version` est l'adresse à interroger. Exemple de réponse :

```json
{"application":"padel365-api","version":"1.4.0","commit":"ae664ed"}
```

En cas d'incident, une requête suffit pour retrouver le code exact en service. Après une livraison, elle prouve que la nouvelle version est bien déployée : vous vous en servirez aux Ateliers 04, 06, 07 et 09.

</div>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Vous n'aviez pas de branche locale `pratique-2.1-depart`. Que s'est-il passé lors du `git switch` ? (Relisez le message affiché.)
2. Padel365 comprend une **API** (la partie serveur, en Java) et un **frontend** (les pages affichées dans le navigateur, en React). À la racine du dépôt, quel dossier contient le code de l'API ? Et quel dossier contient celui du frontend ? Affichez le `README.md` avec `less README.md`, cherchez la section « Arborescence », puis quittez avec la touche `q`.

</div>

### Étape 5 : Créer votre branche d'intégration

**Pourquoi ?** Dans une vraie équipe, tout le monde fusionne dans **la même** branche principale. Ici, chaque stagiaire écrit le même point d'entrée, à la même ligne : vos fusions entreraient en conflit les unes avec les autres. Chacun a donc **sa propre** branche principale, `integration-<prenom>`, copie de `pratique-2.1-depart`. Elle joue pour vous le rôle de `main` : on n'y pousse pas son travail directement, on y fusionne par Merge Request.

**À faire :** à partir de `pratique-2.1-depart`, où vous êtes, créez votre branche d'intégration et publiez-la sur GitLab.

**Terminal `bootstrap`**

```bash
# Crée la branche integration-<prenom> à partir de la branche courante, et s'y place
git switch -c integration-<prenom>
# La publie sur GitLab ; -u relie la branche locale à origin/integration-<prenom>
git push -u origin integration-<prenom>
```

<details class="tip" markdown>
<summary><strong>Indice : le push est refusé (« rejected »)</strong></summary>

Une branche `integration-<prenom>` existe déjà sur GitLab, laissée par un essai précédent. Repartez de zéro (votre prénom vous est demandé), puis reprenez à l'étape 2 :

```bash
# Met l'ancien dossier de côté et supprime vos branches de l'essai précédent sur GitLab
atelier 01
```

</details>

---

## Exercice 2 : Créer une branche de fonctionnalité et committer

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Une branche de fonctionnalité isole votre travail : la branche commune reste stable tant que la revue n'est pas faite.
* Le cycle `status` → `diff` → `add` → `commit` → `push`, et ce qu'est la **zone de préparation** (*staging area*).

</div>

### Étape 1 : Créer la branche de fonctionnalité

**À faire :** créez votre branche de fonctionnalité et vérifiez que vous êtes dessus. Vous êtes sur `integration-<prenom>` : la nouvelle branche part de là.

**Terminal `bootstrap`**

```bash
# Crée la branche feature/version-<prenom> à partir de integration-<prenom>, et s'y place
git switch -c feature/version-<prenom>
# Liste les branches locales : l'astérisque marque la branche courante
git branch
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Création de la branche feature/version-lea ; l'astérisque marque la branche courante](img/atelier01-05-git-feature-branch.png)

</details>

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Convention de nommage</strong></p>

L'équipe Padel365 préfixe les branches par leur nature : `feature/` pour une évolution, `fix/` pour une correction, `docs/` pour la documentation. Le nom dit **ce que fait** la branche, pas qui la porte : ici, le prénom sert seulement à distinguer les branches des stagiaires.

</div>

### Étape 2 : Écrire le point d'entrée

**À faire :** ouvrez `VersionController.java` et remplacez la ligne du commentaire `TODO` par le bloc ci-dessous.

**Terminal `bootstrap`**

```bash
# Ouvre le contrôleur dans micro
micro api/src/main/java/fr/padel365/version/VersionController.java
```

Code à écrire à la place du `TODO` :

```java
    @GetMapping("/api/version")
    public Version version() {
        return version;
    }
```

Enregistrez avec `Ctrl+S`, et quittez avec `Ctrl+Q`.

### Étape 3 : Inspecter la modification avant de la committer

**À faire :** avant de committer, listez les fichiers modifiés, puis affichez les lignes exactes.

**Terminal `bootstrap`**

```bash
# L'état de la copie de travail : les fichiers modifiés
git status
# Les lignes exactes ajoutées (+) et retirées (-) ; q pour quitter
git diff
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![git status signale le fichier modifié, git diff montre la ligne TODO remplacée par la méthode](img/atelier01-06-git-status-diff.png)

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans quel état `git status` indique-t-il votre fichier ?
2. Dans la sortie de `git diff`, que signifient les lignes commençant par `+` et par `-` ?
3. Si `git status` affiche d'autres fichiers modifiés que `VersionController.java` (fichiers de votre éditeur, par exemple), faut-il les committer ? Comment l'éviter durablement ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : fichiers à ne jamais versionner</strong></summary>

Ouvrez le fichier `.gitignore` à la racine : chaque ligne est un motif de fichiers que Git ignore (`target/`, `node_modules/`, `.env`…).

</details>

### Étape 4 : Préparer et créer le commit

**À faire :** préparez le fichier modifié, créez le commit avec un message conforme à la convention, puis vérifiez l'historique.

**Terminal `bootstrap`**

```bash
# Place le fichier dans la zone de préparation (staging area)
git add api/src/main/java/fr/padel365/version/VersionController.java
# Vérifie que le fichier est bien « to be committed »
git status
# Crée le commit avec son message
git commit -m "feat(api): ajouter GET /api/version"
# Affiche les 3 derniers commits : le vôtre est en tête
git log --oneline -3
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Après git add, le fichier passe dans « Changes to be committed » ; le commit apparaît en tête de l'historique](img/atelier01-07-git-commit.png)

</details>

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Un bon message de commit</strong></p>

L'équipe suit la convention *Conventional Commits* : `type(périmètre): description à l'impératif`. Exemples : `feat(api): ajouter GET /api/version`, `fix(web): corriger l'affichage du score`. Un historique lisible permet de retrouver en quelques secondes quand et pourquoi une ligne a changé.

</div>

### Étape 5 : Pousser la branche sur GitLab

**À faire :** envoyez votre branche sur GitLab.

**Terminal `bootstrap`**

```bash
# Envoie la branche sur le serveur et la relie à origin/feature/version-<prenom>
git push -u origin feature/version-<prenom>
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Premier push de la branche : GitLab renvoie le lien pour créer la Merge Request](img/atelier01-08-git-push.png)

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. À quoi sert l'option `-u` ? Que vous évite-t-elle pour les prochains `git push` ?
2. Git affiche dans sa réponse une adresse web. À quoi sert-elle ?

</div>

---

## Exercice 3 : Ouvrir une Merge Request et la relire

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* La Merge Request (MR) est le lieu de la **revue de code** : discussion, demandes de correction, approbation.
* Un nouveau commit poussé sur la branche **met à jour la MR existante** : on n'en recrée pas une.

</div>

### Étape 1 : Ouvrir votre Merge Request

Dans GitLab, ouvrez le projet Padel365 → *Merge requests* → *New merge request* :

* **Source branch :** `feature/version-<prenom>`
* **Target branch :** `integration-<prenom>`, **votre** branche d'intégration (attention : ni `main`, ni `pratique-2.1-depart`)
* **Title :** `feat(api): ajouter GET /api/version (<prenom>)`
* **Description :** une phrase sur le *quoi* et le *pourquoi*, puis la façon de tester (`curl http://localhost:8080/api/version`).
* **Reviewer :** votre relecteur. Le champ est **plus bas dans le formulaire**, sous *Assignee* : cliquez dessus, tapez son identifiant, puis sélectionnez son nom.

![Formulaire de nouvelle Merge Request : branches source et cible, titre, description et reviewer (sur la capture, la cible est l'ancienne pratique-2.1-depart)](img/atelier01-11-gitlab-nouvelle-mr-branches.png)

Le champ *Reviewer*, encadré en rouge :

![Bas du formulaire : le champ Reviewer, sous Assignee, contient le nom du relecteur](img/atelier01-18-gitlab-reviewer-creation.png)

Cliquez sur *Create merge request*. **Ne fusionnez pas vous-même :** c'est votre relecteur qui fusionnera, après sa revue.

<details class="warning" markdown>
<summary><strong>Vous avez oublié le relecteur ?</strong></summary>

Inutile de recréer la MR : ouvrez-la et, dans la colonne de droite, cliquez sur *Edit* à côté de *Reviewer*, puis choisissez votre relecteur.

![MR déjà créée : dans la colonne de droite, la rubrique Reviewer et son lien Edit](img/atelier01-19-gitlab-reviewer-modifier.png)

</details>

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Piège : la branche cible</strong></p>

GitLab propose `main` par défaut : choisissez `integration-<prenom>`. Une MR vers la mauvaise branche embarque tous les écarts entre les deux branches : vérifiez l'onglet *Changes*, qui ne doit montrer **qu'un seul fichier** et quelques lignes.

</div>

![Onglet Changes : un seul fichier modifié, 4 lignes ajoutées et 1 supprimée](img/atelier01-12-gitlab-mr-changes.png)

Vous jouez maintenant **deux rôles**, sur deux MR différentes :

| Étape | Votre rôle | Sur quelle MR | Ce que vous faites |
| :--- | :--- | :--- | :--- |
| 2 | **Relecteur** | celle de votre collègue | demander une ligne de Javadoc |
| 3 | **Auteur** | la vôtre | ajouter la Javadoc demandée, puis pousser |
| 4 | **Relecteur** | celle de votre collègue | vérifier la correction, approuver, puis fusionner |
| 5 | **Auteur** | la vôtre | récupérer la fusion sur votre branche d'intégration |

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Deux écrans, deux rôles</strong></p>

Les captures de cet exercice portent un titre qui dit **de quel côté** elles sont prises :

* **Écran du relecteur** : ce que voit le collègue qui relit (ici Hugo relit la MR de Léa) ;
* **Écran de l'auteur** : ce que voit celui qui a écrit le code (ici Léa, sur sa propre MR).

Le bouton à cliquer est encadré en rouge.

</div>

### Étape 2 : Relire une Merge Request (relecteur)

**À faire :** dans GitLab, ouvrez *Merge requests*, puis la MR de votre collègue (son prénom est dans le titre) et l'onglet *Changes*. Vérifiez :

* la branche cible est `integration-<prenom de votre collègue>` ;
* un seul fichier est modifié, sans fichier parasite ;
* le titre et le message de commit respectent la convention ;
* le code correspond à ce qui est demandé.

**Écran du relecteur :** la liste *Merge requests* du projet. Ouvrez la MR dont le titre porte le prénom de votre collègue.

![Écran du relecteur : la liste des Merge Requests ouvertes, avec la MR de Léa encadrée](img/atelier01-20-relecteur-liste-mr.png)

**À faire :** demandez une correction à l'auteur.

1. Survolez la ligne `@GetMapping("/api/version")` : une icône de commentaire apparaît à côté de son numéro. Cliquez dessus.
2. Écrivez votre demande, par exemple : « Peux-tu ajouter une ligne de Javadoc au-dessus de la méthode, pour expliquer à quoi sert ce point d'entrée ? »
3. Cliquez sur *Add comment now* (*Start a review* sert à regrouper plusieurs commentaires, envoyés ensuite par *Submit review*).

**Écran du relecteur, point 1 :** l'icône de commentaire n'apparaît qu'au survol de la ligne, à gauche de son numéro.

![Écran du relecteur : au survol de la ligne @GetMapping, l'icône de commentaire apparaît à gauche du numéro 26](img/atelier01-21-relecteur-icone-commentaire.png)

**Écran du relecteur, points 2 et 3 :** la zone de saisie s'ouvre sous la ligne. *Add comment now* publie tout de suite le commentaire.

![Écran du relecteur : le commentaire est saisi sous la ligne 26, le bouton Add comment now est encadré](img/atelier01-22-relecteur-saisie-commentaire.png)

Vous ne modifiez pas le code vous-même : c'est à l'auteur de le faire. Votre commentaire doit apparaître sous la ligne :

![Commentaire de revue de Hugo sur la ligne @GetMapping de la MR de Léa](img/atelier01-13-gitlab-commentaire-revue.png)

### Étape 3 : Intégrer la demande de correction (auteur)

Votre relecteur a laissé un commentaire sur **votre** MR : il vous demande d'expliquer à quoi sert votre méthode. Vous lui répondez en ajoutant une ligne de **Javadoc**, c'est-à-dire un commentaire Java, placé juste au-dessus du code, qui le décrit sans changer son fonctionnement. Elle commence par `/**` et se termine par `*/`.

**À faire :**

1. Dans GitLab, ouvrez votre MR et lisez le commentaire de votre relecteur. S'il n'y en a pas encore, attendez-le.
2. Sur `bootstrap`, vérifiez que vous êtes sur `feature/version-<prenom>`, puis ouvrez `VersionController.java` (le fichier de l'exercice 2).
3. Juste **au-dessus** de la ligne `@GetMapping("/api/version")`, ajoutez une ligne de Javadoc. Enregistrez et quittez.

**Terminal `bootstrap`**

```bash
# Affiche la branche courante
git branch --show-current
# Ouvre le contrôleur dans micro (Ctrl+S pour enregistrer, Ctrl+Q pour quitter)
micro api/src/main/java/fr/padel365/version/VersionController.java
```

Le fichier doit ressembler à ceci : seule la première ligne est nouvelle.

```java
    /** Version et commit en cours d'exécution : témoin de chaque déploiement. */
    @GetMapping("/api/version")
    public Version version() {
        return version;
    }
```

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![La ligne de Javadoc ajoutée dans micro, juste au-dessus de @GetMapping ; le signe + après le nom du fichier, dans la barre du bas, signale un fichier pas encore enregistré (Ctrl+S)](img/atelier01-17-micro-javadoc.png)

</details>

Ne recopiez pas cet exemple : écrivez la phrase **avec vos propres mots**.

**À faire :** committez cette correction avec un message de type `docs`, puis poussez-la. Vous avez déjà utilisé les trois commandes.

<details class="tip" markdown>
<summary><strong>Indice : les trois commandes</strong></summary>

```bash
# Choisit le fichier modifié
git add api/src/main/java/fr/padel365/version/VersionController.java
# Enregistre le commit (type docs)
git commit -m "docs(api): documenter GET /api/version"
# Envoie : la branche est déjà suivie, inutile de la nommer
git push
```

</details>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Le second commit est poussé sur la même branche : GitLab renvoie vers la MR existante](img/atelier01-09-git-correction-push.png)

</details>

Rechargez votre MR dans GitLab, répondez au commentaire, puis cliquez sur *Resolve thread*.

**Écran de l'auteur :** dans l'onglet *Overview* de **votre** MR, le commentaire du relecteur apparaît avec la ligne concernée. Cliquez dans la zone *Reply…* sous le commentaire, écrivez votre réponse, cochez *Resolve thread*, puis cliquez sur *Add comment now* : la réponse est publiée et le fil est résolu en une seule fois.

![Écran de l'auteur : réponse au commentaire de Hugo, case Resolve thread cochée et bouton Add comment now encadrés](img/atelier01-23-auteur-reponse-resolution.png)

Attention à ne pas écrire dans la grande zone de commentaire du bas de la page : elle crée un **nouveau** commentaire, hors du fil de discussion.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de commits votre MR contient-elle maintenant ? Avez-vous eu besoin de créer une nouvelle MR ?
2. Pourquoi le `git push` de cette étape n'a-t-il pas besoin du nom de la branche ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![MR de Léa : 2 commits, fil de discussion résolu, nouveau commit visible dans l'activité](img/atelier01-14-gitlab-mr-fil-resolu.png)

</details>

### Étape 4 : Vérifier, approuver et fusionner (relecteur)

**À faire :** lorsque votre collègue a poussé sa correction, revenez sur **sa** MR.

1. Rechargez la page et ouvrez l'onglet *Commits* : il contient maintenant 2 commits.
2. Ouvrez l'onglet *Changes* : la ligne `/** … */` est présente juste au-dessus de `@GetMapping`.
3. Dans l'onglet *Overview*, le fil de discussion est résolu (*Resolved*).
4. Si tout est correct, cliquez sur *Approve*. Sinon, ajoutez un commentaire et attendez la nouvelle correction.

**Écran du relecteur, point 1 :** l'onglet *Commits* liste les 2 commits de l'auteur, le plus récent en haut.

![Écran du relecteur : onglet Commits de la MR de Léa, avec les commits feat(api) et docs(api)](img/atelier01-24-relecteur-commits.png)

**Écran du relecteur, point 2 :** dans l'onglet *Changes*, la ligne de Javadoc est ajoutée juste au-dessus de `@GetMapping`.

![Écran du relecteur : onglet Changes, la ligne /** … */ ajoutée au-dessus de @GetMapping est encadrée](img/atelier01-25-relecteur-changes-javadoc.png)

**Écran du relecteur, point 4 :** le bouton *Approve* est en haut de l'onglet *Overview*. *Approval is optional* signifie qu'ici GitLab n'exige pas d'approbation pour fusionner : c'est l'équipe qui en fait sa règle.

![Écran du relecteur : le bouton Approve, encadré, en haut de l'onglet Overview](img/atelier01-26-relecteur-approuver.png)

![MR de Hugo approuvée par Léa : « Approved by you »](img/atelier01-15-gitlab-mr-approuvee.png)

**À faire :** une fois la MR approuvée, fusionnez-la. Laissez cochée la case *Delete source branch* : la branche de fonctionnalité, devenue inutile, sera supprimée de GitLab. Cliquez sur *Merge*.

**Écran du relecteur, point 5 :** le bouton *Merge*, sous *Ready to merge!*. La ligne au-dessus annonce ce qui sera ajouté à la branche cible : 2 commits et 1 commit de fusion.

![Écran du relecteur : MR approuvée, case Delete source branch cochée, bouton Merge encadré (sur la capture, la cible est l'ancienne pratique-2.1-depart)](img/atelier01-27-formateur-fusion.png)

La MR passe à l'état *Merged*. Vous pouvez fusionner ici parce que la cible, `integration-<prenom>`, n'est pas protégée ; sur `pratique-2.1-depart` ou `main`, protégées, le bouton *Merge* serait remplacé par « *Ready to merge by members who can write to the target branch* ».

### Étape 5 : Récupérer la fusion (auteur)

**À faire :** quand votre relecteur a fusionné **votre** MR, mettez à jour votre branche d'intégration et regardez son historique.

**Terminal `bootstrap`**

```bash
# Revient sur votre branche d'intégration
git switch integration-<prenom>
# Récupère et applique ce que GitLab a ajouté (la fusion de votre MR)
git pull
# Les trois derniers commits, le plus récent en haut
git log --oneline -3
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel est le commit le plus récent ? Qui l'a créé : vous, votre relecteur ou GitLab ?
2. Vous n'avez rien poussé sur `integration-<prenom>` depuis sa création. Comment votre code y est-il arrivé ?

</div>

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Git et intégration continue</strong></p>

Dans l'Atelier 05, chaque `git push` sur une branche déclenchera automatiquement un **pipeline GitLab CI** (tests, puis image Docker taguée par le commit). Son résultat s'affichera dans la MR : le reviewer ne relira plus que du code qui compile et dont les tests passent. Sur un vrai projet, la branche principale est **protégée** : personne ne peut y pousser directement, et la fusion exige une approbation et un pipeline vert.

</div>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans le **trunk-based development**, les développeurs intègrent leurs changements dans la branche principale au moins une fois par jour, avec des branches très courtes. Quel avantage voyez-vous par rapport à des branches de fonctionnalité qui vivent plusieurs semaines ?
2. Dans cet atelier, combien de temps votre branche de fonctionnalité a-t-elle vécu, de sa création à sa fusion ?

</div>

---

## À retenir

* Un `git clone` rapatrie tout l'historique ; `origin/…` désigne l'état d'une branche sur le serveur lors du dernier échange.
* Une évolution = une **branche de fonctionnalité** courte, des commits au message explicite (`type(périmètre): description`).
* La **Merge Request** est le lieu de la revue ; un nouveau push la met à jour, on n'en recrée pas une.
* La branche principale est **protégée** : personne n'y pousse directement, la fusion exige une revue (et bientôt un pipeline vert, Atelier 05). Ici, `integration-<prenom>` joue ce rôle : votre code n'y entre que par la MR fusionnée par votre relecteur.

Votre code passe désormais par une branche, une Merge Request et une revue. Reste l'infrastructure, installée à la main et différente d'un environnement à l'autre : l'Atelier 02 la décrit **elle aussi en code**, relu et versionné comme l'application, puis compare une VM à un conteneur.

---

## Critères de Validation (Checklist)

- [ ] `git config --global user.name` et `git config --global user.email` affichent votre identité.
- [ ] `git branch` affiche `feature/version-<prenom>`, et `git branch -r` affiche `origin/feature/version-<prenom>`.
- [ ] `git log --oneline pratique-2.1-depart..feature/version-<prenom>` affiche vos **2 commits**, aux messages conformes à la convention.
- [ ] Votre MR cible `integration-<prenom>`, ne modifie qu'un fichier, a son fil de discussion résolu et est à l'état *Merged*.
- [ ] Vous avez relu, commenté, approuvé puis fusionné la MR qui vous est confiée.
- [ ] Après `git pull`, `git log --oneline -3 integration-<prenom>` montre le commit de fusion en haut.
- [ ] Vous savez expliquer la différence entre feature branches et trunk-based development.

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

![Vérification : la branche distante existe et contient les 2 commits de la MR](img/atelier01-10-git-checklist.png)

</details>

---

👉 Rendez-vous à l'[Atelier 02 : Infrastructure as Code avec Terraform et Ansible](../02-IaC-Terraform-Ansible/1-Terraform/README.md).
