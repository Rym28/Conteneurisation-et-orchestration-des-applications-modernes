# Atelier 02bis : Ansible en démonstration (15 min)

### Objectifs Pédagogiques :
* **Relier** Terraform et Ansible : l'inventaire s'écrit à partir de la sortie `ips`.
* **Comprendre** un playbook : un état voulu, appliqué deux fois sans rien changer (idempotence).
* **Constater** le gain : une nouvelle machine, le même playbook, rien à réécrire.

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Version démonstration de l'Atelier 02, partie 2</strong></p>

* **Le formateur partage son écran et tape les commandes ; vous répondez dans le chat** aux questions des encadrés « Question au chat ».
* Mêmes notions que la [partie 2](../2-Ansible/README.md), en **15 minutes**. Vous pourrez rejouer la partie 2 complète après la formation : toutes les commandes y sont données.
* Le formateur utilise son propre terminal `bootstrap` : rien n'est créé dans votre compte AWS.

</div>

---

## Préparation du formateur (avant la séance, hors des 15 minutes)

**Terminal `bootstrap` du formateur, dossier `~`**

```bash
# Prépare l'atelier et crée les deux machines padel365-dev-1 et -2 (2 minutes)
atelier 02-2
```

Ouvrez **deux terminaux** `bootstrap` (deux onglets CloudShell, `ssh bootstrap` dans chacun), et lancez `atelier 02-2` dans le second aussi : il servira à créer la troisième machine pendant la démo.

---

## 1. L'inventaire, depuis Terraform (3 min)

**Terminal 1, dossier `~/padel365/ansible`**

```bash
# Dossier Ansible
cd ~/padel365/ansible
# 1re ligne de l'inventaire : le nom du groupe
echo "[nodes]" > inventaire
# Puis les adresses données par Terraform, une par ligne (>> ajoute à la fin du fichier)
terraform -chdir=../terraform output -json ips | jq -r '.[]' >> inventaire
# Le résultat
cat inventaire
# La clé privée qu'Ansible utilise pour se connecter
export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/padel365
# Ansible se connecte à toutes les machines du groupe : SUCCESS et pong attendus
ansible nodes -m ping
```

Chaque machine répond par le même bloc, à l'adresse près : lisez-en un seul.

```text
54.221.61.243 | SUCCESS =>
    ansible_facts:
        discovered_interpreter_python: /usr/bin/python3
    changed: false
    ping: pong
```

| Ligne | Ce qu'elle veut dire |
| :--- | :--- |
| `54.221.61.243` | la machine concernée : son adresse IP, telle qu'elle est écrite dans l'inventaire |
| `SUCCESS` | Ansible a réussi à se connecter en SSH et à lancer le module |
| `ansible_facts:` | ce qu'Ansible a appris sur la machine au passage (les *facts*) |
| `discovered_interpreter_python: /usr/bin/python3` | il a trouvé Python à cet endroit ; il en a besoin pour faire tourner ses modules. Personne ne l'a installé : Python est fourni par l'image Ubuntu |
| `changed: false` | rien n'a été modifié sur la machine : `ping` est un simple test |
| `ping: pong` | la machine a répondu : elle est prête |

**En une phrase :** pour chaque machine, Ansible s'est connecté (`SUCCESS`), a trouvé Python, n'a rien changé, et la machine répond `pong`. Les deux machines sont prêtes à recevoir le playbook.

Ce `ping` n'est **pas** le ping réseau (`ping 8.8.8.8`) : il vérifie toute la chaîne dont Ansible aura besoin, **réseau, SSH, clé et Python**. S'il manque un maillon, on lit `UNREACHABLE` (réseau, SSH ou clé) ou `FAILED` (Python absent) à la place de `SUCCESS`.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>Question au chat</strong></p>

Qui a **créé** ces deux machines ? Qui va les **configurer** ?

D'après `changed: false`, qu'est-ce que ce `ping` a modifié sur les machines ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Terraform les a créées ; Ansible les configure. La sortie `ips` de l'un devient l'inventaire de l'autre.

Le `ping` n'a rien modifié (`changed: false`) : c'est un simple test.

</details>

---

## 2. À la main, combien de commandes ? (3 min)

On joue l'administrateur d'avant Ansible, le temps d'une seule ligne du socle : les paquets de base, sur la première machine.

**Terminal 1, dossier `~/padel365/ansible`**

```bash
# Se connecte à la première machine de l'inventaire (2e ligne du fichier) ; à « Are you sure… », répondez yes
ssh -i ~/.ssh/padel365 ubuntu@$(sed -n 2p inventaire)
```

**Terminal `padel365-dev-1`** (l'invite affiche `ubuntu@ip-…`)

```bash
# Met à jour la liste des paquets, puis installe trois paquets ; time affiche la durée (ligne real)
time sudo apt-get update -qq && time sudo apt-get install -y -qq curl chrony fail2ban
# Retour sur bootstrap
exit
```

Si `Could not get lock` s'affiche, la machine installe encore ses mises à jour : relancez la même commande dans trente secondes.

Et ce n'est qu'**une** ligne sur cinq. Pour une seule machine, le socle demande **13 commandes** tapées à la main : paquets (2), compte administrateur (2), clé SSH (4), SSH sans mot de passe (3), Docker (2). Le détail est dans le tableau de la [partie 2, exercice 2](../2-Ansible/README.md).

<div class="admonition question" markdown>
<p class="admonition-title"><strong>Question au chat</strong></p>

Combien de commandes pour **30** machines ? Et dans six mois, comment savoir ce qui a été tapé sur l'une d'elles ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

30 × 13 = **390** commandes, avec autant d'occasions d'erreur. Rien ne garde la trace de ce qui a été tapé : chaque machine devient un « pet ».

</details>

---

## 3. Compléter et appliquer le socle (5 min)

**Terminal 2, dossier `~/padel365/terraform`** : on lance tout de suite la troisième machine, elle démarrera pendant ce temps.

```bash
# Dossier Terraform
cd ~/padel365/terraform
# Une troisième machine (padel365-dev-3), sans demander de confirmation
terraform apply -var-file=formation.tfvars -var nb_nodes=3 -auto-approve
```

**Terminal 1, dossier `~/padel365/ansible`**

```bash
# Ouvre le playbook : le formateur le lit de haut en bas et remplit les cinq ??? avec les réponses du chat
micro socle.yml
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>Question au chat</strong></p>

Que mettre à la place de chaque `???` ?

1. `hosts:` : le groupe de l'inventaire.
2. `admin:` : le compte administrateur à créer.
3. `state:` des paquets : ils doivent être installés.
4. `groups:` : le groupe des administrateurs Ubuntu.
5. `notify:` : le nom du gestionnaire, en bas du fichier.

</div>

<div class="admonition example" markdown>
<p class="admonition-title"><strong>Ce que le formateur écrit dans <code>socle.yml</code>, et ce qu'il dit</strong></p>

| Ligne | Devient | Ce qu'on dit en l'écrivant |
| :--- | :--- | :--- |
| `hosts: ???` | `hosts: nodes` | le groupe entre crochets dans l'inventaire : toutes nos machines |
| `admin: ???` | `admin: formateur` | le compte à créer ; sa clé publique devra s'appeler `cles/formateur.pub` (même nom) |
| `state: ???` | `state: present` | l'état voulu : les paquets doivent être installés |
| `groups: ???` | `groups: sudo` | sous Ubuntu, le groupe `sudo` donne les droits administrateur |
| `notify: ???` | `notify: Redémarrer SSH` | le nom exact du gestionnaire, en bas du fichier : il ne s'exécute que si la ligne SSH a changé |

Puis `Ctrl+S` pour enregistrer et `Ctrl+Q` pour quitter.

</div>

<div class="admonition info" markdown>
<p class="admonition-title"><strong>Comprendre <code>notify</code> : la sonnette</strong></p>

Deux morceaux du fichier travaillent ensemble :

```yaml
    - name: SSH sans mot de passe
      ansible.builtin.lineinfile:
        path: /etc/ssh/sshd_config
        line: PasswordAuthentication no
      notify: Redémarrer SSH      # sonne le gestionnaire, seulement si la ligne a changé

  handlers:
    - name: Redémarrer SSH        # le nom que notify recopie, accent compris
      ansible.builtin.service:
        name: ssh                 # le service SSH, pas la machine
        state: restarted
```

* **Pourquoi redémarrer SSH ?** SSH lit son fichier de configuration **une seule fois, à son démarrage**. Sans redémarrage, le fichier dirait « pas de mot de passe », mais SSH continuerait à les accepter.
* **On ne redémarre pas la machine**, seulement le programme SSH (`systemctl restart ssh`) : une seconde, rien d'autre n'est interrompu.
* **Pourquoi un gestionnaire ?** Il ne s'exécute **que si la tâche a changé quelque chose**, une seule fois, à la fin du playbook.

| Passage | La ligne SSH | La tâche | SSH |
| :--- | :--- | :--- | :--- |
| 1ᵉʳ | absente : Ansible l'écrit | `changed` : elle sonne | redémarré une fois (`RUNNING HANDLER [Redémarrer SSH]`) |
| 2ᵉ | déjà là | `ok` : personne ne sonne | pas touché |
| machine 3 ajoutée | absente sur elle seule | `changed` sur elle seule | redémarré sur la machine 3 uniquement |

Si `notify` ne recopie pas **mot pour mot** le nom du gestionnaire (`Redemarrer SSH` sans accent, par exemple), Ansible ne le trouve pas et le playbook s'arrête en erreur.

</div>

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Ce que fait chaque tâche du socle</strong></p>

Chaque tâche appelle un **module** Ansible (la ligne `ansible.builtin.…`), qui sait obtenir un état précis sur la machine.

| Tâche | Module | Ce qu'elle fait sur la machine | À quoi ça sert |
| :--- | :--- | :--- | :--- |
| Paquets de base | `apt` | installe 3 paquets Ubuntu, si absents : **curl** (tester un site web), **chrony** (garder l'heure exacte), **fail2ban** (bloquer une adresse qui rate trop de connexions) | la boîte à outils minimale de tout serveur |
| Compte administrateur | `user` | crée le compte `formateur` (shell `bash`) et l'ajoute au groupe `sudo` | une personne nommée administre, plus le compte commun `ubuntu` |
| Clé SSH de l'administrateur | `authorized_key` | copie la clé publique `cles/formateur.pub` (le nom écrit dans `admin:`) dans `~formateur/.ssh/authorized_keys` | se connecter avec ce compte, sans mot de passe |
| SSH sans mot de passe | `lineinfile` | écrit `PasswordAuthentication no` dans `/etc/ssh/sshd_config`, après avoir vérifié le fichier (`sshd -t`) ; prévient le gestionnaire | refuser les attaques qui devinent les mots de passe |
| Docker | `apt` | installe le paquet `docker.io` | la machine peut faire tourner des conteneurs (Atelier 03) |
| Groupe docker | `user` | ajoute le compte au groupe `docker` | lancer `docker` sans `sudo` |
| Gestionnaire « Redémarrer SSH » | `service` | redémarre le service SSH, seulement s'il a été prévenu | appliquer la nouvelle configuration SSH |

En une phrase : le socle installe les outils de base, crée un administrateur nommé avec sa clé, ferme SSH aux mots de passe et installe Docker. Ce sont les 13 commandes de l'étape 2, écrites une fois.

</div>

```bash
# Le nom écrit dans admin: (formateur), rangé dans ADMIN
ADMIN=$(grep -m1 "^ *admin:" socle.yml | awk '{print $2}'); echo $ADMIN
# Votre clé publique, copiée au nom de ce compte : le playbook la cherche dans cles/<admin>.pub
cp ~/.ssh/padel365.pub cles/$ADMIN.pub
# Plus aucun ??? (aucune ligne affichée)
grep -n "???" socle.yml
# Vérifie l'écriture du playbook, sans se connecter aux machines
ansible-playbook socle.yml --syntax-check
# Applique le playbook : plusieurs tâches changed (en jaune)
ansible-playbook socle.yml
# Le relance : tout est ok (en vert), changed=0
ansible-playbook socle.yml
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>Question au chat</strong></p>

1. Pourquoi `changed=0` la seconde fois ?
2. Le gestionnaire « Redémarrer SSH » s'est-il exécuté la seconde fois ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

1. Le playbook décrit un **état voulu** : la seconde fois, tout est déjà conforme, Ansible ne fait rien (`ok`). Dès la première fois, la tâche « Paquets de base » affichait `ok` pour la machine installée à la main à l'étape 2 : les paquets y étaient déjà.
2. Non : un gestionnaire ne s'exécute que si la tâche qui le prévient a **changé** quelque chose.

**La preuve dans le `PLAY RECAP` : `ok=8`, puis `ok=7`.** `ok` compte toutes les tâches réussies, y compris celles qui ont changé quelque chose.

| Tâche | 1ᵉʳ passage | 2ᵉ passage |
| :--- | :---: | :---: |
| Gathering Facts | ✓ | ✓ |
| Paquets de base | ✓ | ✓ |
| Compte administrateur | ✓ | ✓ |
| Clé SSH de l'administrateur | ✓ | ✓ |
| SSH sans mot de passe | ✓ (`changed`) | ✓ |
| Docker | ✓ | ✓ |
| Groupe docker | ✓ | ✓ |
| Gestionnaire « Redémarrer SSH » | ✓ (prévenu) | non exécuté |
| **`ok`** | **8** | **7** |

Au 1ᵉʳ passage, la ligne `RUNNING HANDLER [Redémarrer SSH]` apparaît dans la sortie ; au 2ᵉ, elle n'y est plus.

Un avertissement `[WARNING]: Module remote_tmp /root/.ansible/tmp did not exist…` peut aussi s'afficher au 1ᵉʳ passage. Ce n'est pas une erreur : Ansible a créé son dossier de travail sur la machine, et le message ne revient pas.

</details>

---

## 4. Une nouvelle machine, le même playbook (3 min)

**Terminal 1, dossier `~/padel365/ansible`**

```bash
# L'inventaire refait, avec les trois machines. 1re ligne de l'inventaire : le nom du groupe
echo "[nodes]" > inventaire
# Puis les adresses données par Terraform, une par ligne (>> ajoute à la fin du fichier)
terraform -chdir=../terraform output -json ips | jq -r '.[]' >> inventaire
cat inventaire
# Le même playbook, sans rien modifier
ansible-playbook socle.yml
```

Si la nouvelle machine est `UNREACHABLE`, elle finit de démarrer : attendez trente secondes et relancez la dernière commande.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>Question au chat</strong></p>

Que vaut `changed` pour les deux anciennes machines ? Et pour la nouvelle ? Qu'a-t-on modifié dans `socle.yml` ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

`changed=0` pour les deux anciennes ; plusieurs tâches `changed` pour la nouvelle. Rien n'a été modifié dans `socle.yml` : seule la liste des machines a changé.

</details>

---

## 5. Tout détruire (1 min)

Lancez la destruction et concluez pendant qu'elle tourne.

**Terminal 1, dossier `~/padel365/ansible`**

```bash
# Détruit tout ce que l'état Terraform connaît : les trois machines et leur réseau
terraform -chdir=../terraform destroy -var-file=formation.tfvars -auto-approve
# Plus rien dans l'état (aucune ligne affichée)
terraform -chdir=../terraform state list
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>Question au chat</strong></p>

`bootstrap` et le cluster sont dans le même compte AWS. Pourquoi Terraform ne les a-t-il pas détruits ?

</div>

<details class="success" markdown>
<summary><strong>Réponse</strong></summary>

Terraform ne détruit que ce que **son état** connaît : les ressources qu'il a lui-même créées.

</details>

---

## À retenir

* Terraform **crée**, Ansible **configure** : la sortie `ips` de l'un devient l'inventaire de l'autre.
* Un playbook décrit un **état voulu** : relancé, il ne change rien (`changed=0`) ; un gestionnaire ne s'exécute que si une tâche a changé quelque chose.
* Une machine de plus : le **même** playbook, rien à réécrire.

👉 Rendez-vous à l'[Atelier 03 : Construire les images de Padel365](../../03-Images-Docker/README.md).
