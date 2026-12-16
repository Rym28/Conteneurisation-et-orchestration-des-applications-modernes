# Atelier 02, partie 2 : Configurer avec Ansible

### Objectifs Pédagogiques :
* **Relier** Terraform et Ansible : l'inventaire s'écrit à partir de la sortie `ips`.
* **Mesurer** le coût d'une installation à la main, avant de la confier à Ansible.
* **Réutiliser** le même playbook sur une nouvelle machine, sans rien réécrire.
* **Compléter** un playbook Ansible, l'**appliquer** et **prouver l'idempotence** : une seconde exécution ne change rien.
* **Détruire** l'environnement sans rien oublier.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **[Partie 1](../1-Terraform/README.md) :** pas obligatoire. Vos deux machines `padel365-dev-1` et `padel365-dev-2` sont celles de la partie 1 ; si elles n'existent pas, `atelier 02-2` les crée (étape 0).
* **Branche :** celle de la partie 1 (`pratique-iac-depart`), ou `pratique-ansible-depart` si vous commencez ici. Le dossier `ansible/` est à compléter dans cette partie.
* **Coût :** l'exercice 4 ajoute une troisième machine ; le dernier exercice détruit toutes les machines : ne le sautez pas.
* Le libellé en gras au-dessus de chaque bloc indique le terminal et le **dossier** où vous placer.

</div>

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Avant de commencer</strong></p>

* Remplacez partout `<prenom>` par votre prénom, en minuscules et sans accent (exemple : `lea`).
* Dans CloudShell, collez avec `Ctrl+Maj+V` ; dans `micro`, `Ctrl+S` enregistre, `Ctrl+Q` quitte.

</div>

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Un playbook Ansible en deux minutes</strong></p>

Un playbook est un fichier YAML (l'indentation compte : deux espaces par niveau). Il dit **sur quelles machines** agir et **quel état obtenir**, tâche par tâche :

```yaml
- name: Socle des machines         # un « play »
  hosts: nodes                     # sur quelles machines : un groupe de l'inventaire
  become: true                     # avec les droits administrateur (sudo)
  vars:
    admin: lea                     # une variable, réutilisée plus bas par {{ admin }}
  tasks:
    - name: Paquets de base        # une tâche = un module + l'état voulu
      ansible.builtin.apt:         # le module : gérer des paquets
        name: [curl, chrony]
        state: present             # l'état voulu : les paquets sont installés
```

`state` décrit l'**état voulu**, pas une action. Pour un paquet, `present` veut dire « il doit être installé » : s'il manque, Ansible l'installe (`changed`) ; s'il est déjà là, il ne fait rien (`ok`). Les autres valeurs : `absent` (il ne doit pas être là : Ansible le désinstalle) et `latest` (il doit être à la dernière version : Ansible le met à jour).

À chaque tâche, Ansible compare l'état voulu à la machine : `ok` (déjà conforme, rien à faire) ou `changed` (il a corrigé). C'est pourquoi relancer un playbook ne change rien.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, puis préparez l'atelier. Si vous venez de terminer la partie 1, vos machines sont conservées ; sinon, la commande les crée pour vous.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap (sortie : exit)
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare le terminal pour cet atelier (machines de la partie 1 créées si besoin : 2 minutes)
atelier 02-2
```

Résultat attendu : les adresses IP de vos deux machines, puis `Prêt pour l'Atelier 02-2`.

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 02-2</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Si vos machines de la partie 1 existent et que le dépôt est encore sur sa branche, elle ne touche à rien. Sinon, elle place le dépôt sur la branche `pratique-ansible-depart` : Terraform déjà complet, `ansible/` à compléter.
4. Elle donne à Terraform vos valeurs personnelles (`TF_VAR_…` : clé `~/.ssh/padel365`, adresse de `bootstrap`) et, si les machines n'existent pas, lance `terraform apply` : vos deux machines existent.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

---

## Exercice 1 : L'inventaire, depuis la sortie Terraform

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Terraform **crée**, Ansible **configure** : les deux outils se passent la main par la sortie `ips`.
* L'**inventaire** est la liste des machines sur lesquelles Ansible agit, rangées en **groupes**.

</div>

**À faire :** lisez l'exemple d'inventaire et la configuration d'Ansible, puis écrivez le vrai fichier `inventaire` : le groupe `[nodes]`, puis les adresses données par Terraform, une par ligne.

**Terminal `bootstrap`, dossier `~`**

```bash
# Dossier Ansible
cd ~/padel365/ansible
# Un exemple d'inventaire (un groupe entre crochets, une adresse par ligne), puis les réglages d'Ansible
cat inventaire.example ansible.cfg
# Les adresses de vos machines (-chdir=../terraform : lance Terraform dans ce dossier, sans quitter ansible/)
terraform -chdir=../terraform output ips
# Part de l'exemple
cp inventaire.example inventaire
# Remplacez les deux adresses d'exemple par les vôtres, sans guillemets ni virgules (Ctrl+S, Ctrl+Q)
micro inventaire
# Vérifie le résultat : [nodes], puis une adresse par ligne
cat inventaire
```

**À faire :** indiquez à Ansible la clé **privée** à utiliser, puis testez la connexion à toutes les machines du groupe.

**Terminal `bootstrap`, dossier `~/padel365/ansible`**

```bash
# Clé privée utilisée par Ansible pour se connecter (celle de la partie 1, sans .pub)
export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/padel365
# Le module ping sur toutes les machines du groupe
ansible nodes -m ping
```

Résultat attendu : `SUCCESS` et `ping: pong` pour chacune des deux machines.

Chaque machine répond par le même bloc ; lisez-en un seul (vos adresses sont différentes) :

```text
44.204.212.96 | SUCCESS =>
    ansible_facts:
        discovered_interpreter_python: /usr/bin/python3
    changed: false
    ping: pong
```

En résumé : Ansible s'est connecté en SSH à la machine `44.204.212.96` (`SUCCESS`) ; il y a trouvé Python (`/usr/bin/python3`), dont il a besoin pour exécuter ses modules ; le module `ping` a répondu `pong` sans rien modifier (`changed: false`). La machine est prête à recevoir le playbook.

![Sortie de ansible nodes -m ping : SUCCESS et ping: pong pour les deux machines](img/atelier02-ansible-ping.png)

<details class="tip" markdown>
<summary><strong>Indice : UNREACHABLE</strong></summary>

Les machines finissent de démarrer (attendez une minute) ; la variable `ANSIBLE_PRIVATE_KEY_FILE` n'est pas définie (nouveau terminal ?) ; ou les adresses ont changé après un redémarrage du Learner Lab (indice de l'étape 4, exercice 3 de la partie 1, puis régénérez l'inventaire).

</details>

---

## Exercice 2 : D'abord à la main

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Ce que coûte une installation **à la main** : du temps, des commandes à enchaîner sans erreur, et aucune trace de ce qui a été fait.
* Ce qu'Ansible va vous éviter, à l'exercice suivant.

</div>

### Étape 1 : Installer les paquets de base sur une machine

**À faire :** installez à la main, sur la **première** machine seulement, les trois paquets de base du socle, et chronométrez.

**Terminal `bootstrap`, dossier `~/padel365/ansible`**

```bash
# Les adresses : la première machine est la première ligne sous [nodes]
cat inventaire
# Met à jour la liste des paquets de la première machine (remplacez <ip1> ; attend jusqu'à 5 min si apt est occupé)
time ssh -i ~/.ssh/padel365 ubuntu@<ip1> sudo apt-get -o DPkg::Lock::Timeout=300 update -q
# Installe les trois paquets de base
time ssh -i ~/.ssh/padel365 ubuntu@<ip1> sudo apt-get -o DPkg::Lock::Timeout=300 install -y -q curl chrony fail2ban
```

Résultat attendu : la dernière ligne de chaque commande donne sa durée (`real`), quelques secondes chacune.

### Étape 2 : Lire le reste du socle, à la main

**À faire :** **ne lancez pas** ces commandes. Lisez-les et comptez-les : c'est ce qu'il faudrait taper, machine par machine, pour finir le socle à la main.

```bash
# Sur une machine (après ssh ubuntu@<ip>) : le socle complet, à la main
sudo apt-get update                                   # 1. la liste des paquets
sudo apt-get install -y curl chrony fail2ban          # 2. les paquets de base (fait à l'étape 1)
sudo useradd -m -s /bin/bash <prenom>                 # 3. le compte administrateur
sudo usermod -aG sudo <prenom>                        # 4. ... avec les droits administrateur
sudo mkdir -p /home/<prenom>/.ssh                     # 5. le dossier de sa clé
sudo nano /home/<prenom>/.ssh/authorized_keys         # 6. coller sa clé publique, sans erreur
sudo chown -R <prenom>: /home/<prenom>/.ssh           # 7. le dossier lui appartient
sudo chmod 700 /home/<prenom>/.ssh                    # 8. et lui seul y accède
sudo nano /etc/ssh/sshd_config                        # 9. PasswordAuthentication no
sudo sshd -t                                          # 10. vérifier le fichier avant de redémarrer
sudo systemctl restart ssh                            # 11. SSH relit sa configuration
sudo apt-get install -y docker.io                     # 12. Docker
sudo usermod -aG docker <prenom>                      # 13. le compte dans le groupe docker
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de temps a pris l'étape 1, pour **une** machine et **trois** paquets ?
2. Combien de commandes faut-il pour le socle complet sur **une** machine ? Sur **2** ? Sur **30** ?
3. Dans six mois, une machine se comporte différemment des autres. Comment savoir ce qui a été tapé sur chacune ?

</div>

---

## Exercice 3 : Compléter et appliquer le socle

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Un playbook décrit un état voulu : relancé, il ne change rien (`changed=0`).
* Un **gestionnaire** (*handler*) ne s'exécute que si une tâche qui le prévient a réellement changé quelque chose.

</div>

### Étape 1 : Votre clé et votre compte

**À faire :** déposez votre clé **publique** là où le playbook la cherchera, à votre prénom.

**Terminal `bootstrap`, dossier `~/padel365/ansible`**

```bash
# Votre clé publique, nommée d'après votre prénom (jamais de clé privée ici)
cp ~/.ssh/padel365.pub cles/<prenom>.pub
```

**À faire :** ouvrez `socle.yml` (`micro socle.yml`) et complétez les quatre `???`. Le reste est écrit : lisez-le, en particulier la ligne `notify: Redémarrer SSH`, déjà remplie : elle **prévient** le gestionnaire qui porte ce nom, en bas du fichier, mais seulement si la tâche a changé quelque chose. Le nom doit être recopié mot pour mot, accent compris.

```yaml
- name: Socle des machines Padel365
  hosts: ???                       # le groupe de l'inventaire
  become: true                     # avec les droits administrateur (sudo)
  vars:
    admin: ???                     # votre prénom, en minuscules et sans accent

  tasks:
    - name: Paquets de base
      ansible.builtin.apt:
        name: [curl, chrony, fail2ban]
        state: ???                 # présents
        update_cache: true         # met à jour la liste des paquets…
        cache_valid_time: 3600     # … si elle a plus d'une heure
        lock_timeout: 300          # attend 5 min si apt est déjà occupé

    - name: Compte administrateur
      ansible.builtin.user:
        name: "{{ admin }}"
        groups: ???                # le groupe des administrateurs Ubuntu
        append: true               # sans perdre ses autres groupes
        shell: /bin/bash

    - name: Clé SSH de l'administrateur
      ansible.posix.authorized_key:
        user: "{{ admin }}"
        key: "{{ lookup('file', 'cles/' + admin + '.pub') }}"   # lit cles/<prenom>.pub

    - name: SSH sans mot de passe
      ansible.builtin.lineinfile:
        path: /etc/ssh/sshd_config
        regexp: '^#?PasswordAuthentication'
        line: PasswordAuthentication no
        validate: sshd -t -f %s    # refuse une configuration invalide
      notify: Redémarrer SSH       # prévient le handler du même nom (en bas), seulement si la ligne a changé

    # … Docker et groupe docker : déjà écrits

  handlers:
    - name: Redémarrer SSH
      ansible.builtin.service:
        name: ssh
        state: restarted
```

| `???` | Indice |
| :--- | :--- |
| `hosts` | le nom écrit entre crochets dans votre fichier `inventaire` (`cat inventaire`) |
| `admin` | votre prénom, le même que le nom de votre fichier `cles/<prenom>.pub` |
| `state` (paquets) | l'état voulu : les paquets doivent être **présents**, c'est-à-dire installés. Le mot anglais, et son explication, sont dans l'encadré « Un playbook Ansible en deux minutes », en haut de l'énoncé |
| `groups` (compte) | le groupe qui donne les droits administrateur sous Ubuntu |

<details class="tip" markdown>
<summary><strong>Réponse : <code>groups</code></strong></summary>

`groups: sudo`. Sous Ubuntu, les membres du groupe `sudo` peuvent lancer des commandes en administrateur.

</details>

### Étape 2 : Appliquer, deux fois

**À faire :** complétez les deux commandes, puis lancez-les dans l'ordre. Lancez la seconde **deux fois** de suite.

**Terminal `bootstrap`, dossier `~/padel365/ansible`**

```bash
# 1. Vérifie que le playbook est bien écrit, sans se connecter aux machines
ansible-playbook ??? --???
# 2. Applique le playbook sur les machines du groupe (deux fois de suite)
ansible-playbook ???
```

| `???` | Indice |
| :--- | :--- |
| le fichier (commandes 1 et 2) | le playbook que vous venez de compléter : `ls *.yml` |
| l'option (commande 1) | l'option qui vérifie seulement l'écriture du fichier : cherchez-la avec `ansible-playbook --help \| grep syntax` |

<details class="tip" markdown>
<summary><strong>Réponse : l'option</strong></summary>

`--syntax-check`

</details>

<details class="tip" markdown>
<summary><strong>Indice : une erreur de verrou apt</strong></summary>

Au premier démarrage, Ubuntu installe ses mises à jour en tâche de fond. Le playbook attend le verrou jusqu'à 5 minutes (`lock_timeout: 300`) ; s'il échoue malgré tout, relancez simplement la commande : c'est l'intérêt de l'idempotence.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Que valent `ok`, `changed` et `failed` dans le récapitulatif (`PLAY RECAP`) de la **première** exécution ? Et de la **seconde** ?
2. Le gestionnaire « Redémarrer SSH » s'est-il exécuté la seconde fois ? Pourquoi ?
3. Connectez-vous avec **votre** compte : `ssh -i ~/.ssh/padel365 <prenom>@<une IP de l'inventaire> docker --version`. Qui a créé ce compte, et qui a installé Docker sur cette machine ?
4. Dans la première exécution, qu'a affiché la tâche « Paquets de base » pour la machine installée à la main (exercice 2) ? Et pour l'autre ? Pourquoi ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

Première application : plusieurs tâches `changed` (en jaune). Seconde : tout est `ok` (en vert) et `changed=0`.

</details>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin (facultatif) : prévoir avant d'agir</strong></summary>

Dans `socle.yml`, ajoutez le paquet `tree` à la liste des paquets de base : `[curl, chrony, fail2ban, tree]`. Puis demandez à Ansible ce qui **changerait**, sans rien installer : `ansible-playbook socle.yml --check --diff`. Rien n'est installé : Ansible annonce seulement que `tree` serait ajouté (`changed=1`). Retirez ensuite `tree` de la liste.

</details>

---

## Exercice 4 : Une nouvelle machine arrive

**Le but :** voir le vrai gain d'Ansible : une machine de plus, et rien à réécrire.

### Étape 1 : Ajouter une troisième machine (Terraform)

**À faire :** créez une troisième machine, en remplaçant le nombre de machines le temps de cette commande. Dans un nouveau terminal, relancez d'abord `atelier 02-2` : elle redonne à Terraform vos valeurs personnelles, sans rien changer d'autre.

**Terminal `bootstrap`, dossier `~/padel365/ansible`**

```bash
# Dossier Terraform, là où se trouve l'état
cd ~/padel365/terraform
# Une machine de plus : seule padel365-dev-3 est créée (répondez yes)
terraform apply -var-file=formation.tfvars -var nb_nodes=3
```

Résultat attendu : `Apply complete! Resources: 1 added, 0 changed, 0 destroyed.`

<details class="tip" markdown>
<summary><strong>Indice : <code>UnauthorizedOperation</code> ou <code>InvalidInstanceID.NotFound</code> juste après la création</strong></summary>

AWS n'a pas encore fini d'enregistrer la machine, mais elle existe : `terraform state list` la montre. Retirez la marque « abîmée » avec `terraform untaint 'aws_instance.node[2]'`, puis relancez la commande `apply` : `No changes`, ou seulement la sortie `ips` à mettre à jour.

</details>

### Étape 2 : Le même playbook, sans rien changer

**À faire :** ajoutez la nouvelle adresse à l'inventaire, puis relancez **exactement** le même playbook.

**Terminal `bootstrap`, dossier `~/padel365/terraform`**

```bash
# Dossier Ansible
cd ~/padel365/ansible
# Les 3 adresses
terraform -chdir=../terraform output ips
# Ajoutez la troisième adresse en dernière ligne (Ctrl+S, Ctrl+Q)
micro inventaire
cat inventaire
# Le même playbook, sans rien modifier
ansible-playbook socle.yml
```

<details class="tip" markdown>
<summary><strong>Indice : la nouvelle machine est <code>UNREACHABLE</code></strong></summary>

Elle finit de démarrer : attendez une minute, puis relancez le playbook.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Dans le récapitulatif, que vaut `changed` pour les deux anciennes machines ? Et pour la nouvelle ?
2. Qu'avez-vous dû modifier dans `socle.yml` pour configurer cette nouvelle machine ?
3. Sans Ansible, qu'auriez-vous dû refaire sur `padel365-dev-3` ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

Les deux anciennes machines : `changed=0`. La nouvelle : plusieurs tâches `changed` (paquets, compte, clé, SSH, Docker), `failed=0`. Vous n'avez pas touché à `socle.yml`.

</details>

---

## Exercice 5 : Détruire l'environnement

**À faire :** supprimez tout l'environnement créé en partie 1, puis prouvez que l'état est vide. La destruction demande les mêmes variables que le plan : dans un nouveau terminal, relancez d'abord `atelier 02-2`.

**Terminal `bootstrap`, dossier `~/padel365/ansible`**

```bash
# Revient dans le dossier Terraform, là où se trouve l'état
cd ~/padel365/terraform
# Détruit tout ce que l'état connaît (répondez yes)
terraform destroy -var-file=formation.tfvars
# Liste les ressources connues de l'état : plus rien
terraform state list
```

Terraform affiche la liste de ce qu'il va supprimer, puis demande une confirmation : seule la réponse `yes` est acceptée.

```text
Do you really want to destroy all resources?
  Terraform will destroy all your managed infrastructure, as shown above.
  There is no undo. Only 'yes' will be accepted to confirm.

  Enter a value: yes
```

Résultat attendu : `Destroy complete! Resources: 10 destroyed.` (les 9 ressources de la partie 1, plus la troisième machine), puis aucune ligne pour `terraform state list`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Comment Terraform sait-il quoi détruire, sans toucher à `bootstrap` ni à votre cluster, qui sont dans le même compte AWS ?
2. Un environnement de recette qu'on détruit chaque soir et qu'on recrée chaque matin : quel gain pour la facture ? Quelle condition pour que ce soit possible ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : un autre environnement, le même code</strong></summary>

`terraform/recette.tfvars` décrit un autre environnement avec le même code. Comparez : `diff formation.tfvars recette.tfvars`. Seules les **valeurs** changent : c'est le même principe que les fichiers de valeurs Helm de l'Atelier 08.

</details>

---

## À retenir

* Terraform **crée** (partie 1), Ansible **configure** : la sortie `ips` de l'un devient l'inventaire de l'autre.
* Ansible, c'est l'installation **écrite une fois** : la même commande configure 2, 3 ou 100 machines à l'identique, et ne refait que ce qui manque.
* Un playbook décrit un **état voulu** : relancé, il ne change rien (`changed=0`) ; un *handler* ne s'exécute que si une tâche a changé quelque chose.
* `terraform destroy` supprime tout ce que l'état connaît, et rien d'autre.

L'infrastructure se recrée en quelques minutes. Mais l'application, elle, s'installe encore différemment sur chaque machine (« Java 21 chez Léa, Java 17 sur le serveur ») : l'Atelier 03 l'emballe dans des **images de conteneur**.

---

## Critères de Validation (Checklist)

- [ ] `ansible nodes -m ping` répondait `pong` pour les deux machines.
- [ ] La seconde exécution d'`ansible-playbook socle.yml` affichait `changed=0` pour les deux machines.
- [ ] Vous vous êtes connecté avec votre compte, créé par Ansible, et `docker --version` répondait.
- [ ] Après l'ajout d'une troisième machine, le même playbook affichait `changed=0` pour les deux anciennes et configurait la nouvelle.
- [ ] `terraform state list` n'affiche plus rien après `terraform destroy`.

---

👉 Rendez-vous à l'[Atelier 03 : Construire les images de Padel365](../../03-Images-Docker/README.md).
