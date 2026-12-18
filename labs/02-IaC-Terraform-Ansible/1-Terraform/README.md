# Atelier 02, partie 1 : Créer l'infrastructure avec Terraform

### Objectifs Pédagogiques :
* **Lire** une infrastructure décrite en code : provider, module, source de données, ressources, variables, étiquettes de coûts.
* **Compléter** la configuration Terraform de l'environnement de recette de Padel365.
* **Prévoir** avec `terraform plan` ce qui va être créé, **avant** d'agir, puis **créer** les machines sur AWS.
* **Modifier** le code pour voir le plus petit écart, et **détecter** une dérive (modification manuelle).

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../../00-Installation-Cluster-CloudShell/README.md). Terraform, Ansible, Docker et l'AWS CLI sont installés sur `bootstrap`, qui agit dans **votre** Learner Lab grâce à son rôle IAM : aucun identifiant AWS à copier.
* **Créé à l'Atelier 00 :** votre jeton d'accès GitLab.
* **Branche de départ :** `pratique-iac-depart`. Le dossier `terraform/` est à compléter dans cette partie ; le dossier `ansible/` l'est dans la [partie 2](../2-Ansible/README.md).
* **Coût :** cette partie crée deux petites machines `t3.small`. La fin de la partie 2 les supprime : ne la sautez pas.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**. Il précise aussi le **dossier** où vous placer : c'est celui qu'affiche l'invite (par exemple `ubuntu@bootstrap:~/padel365/terraform$`) ; un nouveau terminal s'ouvre dans `~`.

</div>

---

## Contexte Métier

Padel365 tourne aujourd'hui sur **la VM de son fondateur** : Java, PostgreSQL et Nginx installés à la main sur le même serveur. La recette, elle, a été installée à la main il y a deux ans : personne ne sait plus exactement comment, et elle ne ressemble plus à la production.

L'équipe veut que ses serveurs se recréent **depuis du code**. Un serveur qu'on « soigne » pendant des heures est un animal de compagnie (*pet*) ; l'équipe veut du **bétail** (*cattle*) : des machines identiques, numérotées, recréées en quelques minutes. Deux outils, deux dossiers du dépôt, deux parties d'atelier :

| Partie | Dossier | Outil | Rôle |
| :---: | :--- | :--- | :--- |
| **1** (ici) | `terraform/` | **Terraform** | **Créer** le réseau et les machines. Déclaratif, avec un **état** : il ne change que l'écart entre le code et la réalité |
| 2 | `ansible/` | **Ansible** | **Configurer** les machines existantes : paquets, comptes, SSH, Docker. Idempotent : relancé, il ne refait rien |

```text
terraform/  (partie 1)                               ansible/socle.yml  (partie 2)
VPC + sous-réseau + passerelle + pare-feu   ──►   2 machines Ubuntu   ──►   paquets, compte, SSH durci, Docker
étiquettes projet / centre_cout                   padel365-dev-1, -2
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Avant de commencer</strong></p>

* Remplacez partout `<prenom>` par votre prénom, en minuscules et sans accent (exemple : `lea`).
* Dans CloudShell, collez avec `Ctrl+Maj+V` ; dans `micro`, `Ctrl+S` enregistre, `Ctrl+Q` quitte.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

**À faire :** ouvrez `bootstrap`, puis placez-vous sur la branche de départ de l'atelier.

**AWS CloudShell, dossier `~`**

```bash
# Ouvre un terminal sur la machine bootstrap (sortie : exit)
ssh bootstrap
```

**Terminal `bootstrap`, dossier `~`**

```bash
# Prépare le terminal pour cet atelier (Padel365 à jour, sur la branche de départ)
atelier 02-1
# Les deux dossiers de l'atelier
ls terraform ansible
```

<details class="info" markdown>
<summary><strong>Que fait la commande <code>atelier 02-1</code> ?</strong></summary>

Elle rend l'atelier **indépendant des précédents** : vous pouvez le commencer même si vous n'avez pas fait les autres.

1. Elle met à jour le dépôt de la formation et clone Padel365 dans `~/padel365` s'il n'y est pas encore (Git demande alors votre identifiant GitLab, puis votre **jeton** comme mot de passe).
2. Elle range vos modifications en cours sans les perdre (`git stash list` pour les retrouver).
3. Elle place le dépôt sur la branche de départ `pratique-iac-depart`, à jour.
4. Si un essai précédent a laissé des machines, elle propose de les supprimer (répondez `o`) : vous repartez de zéro, et le plan de l'exercice 3 affichera bien `9 to add`.

Elle vous laisse dans `~/padel365`. Pour repartir de zéro, relancez-la.

</details>

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

Vérifiez d'abord qu'aucune machine d'un essai précédent ne tourne encore.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Se place dans le dossier Terraform
cd ~/padel365/terraform
# Ce que Terraform a créé et gère encore (aucune ligne = aucune machine)
terraform state list
```

* **Des lignes apparaissent :** détruisez-les d'abord (dernier exercice de la [partie 2](../2-Ansible/README.md)).
* **Aucune ligne :** effacez l'état, sa sauvegarde et le plan de l'essai précédent, puis reprenez l'exercice 1 :

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Se place dans le dossier Terraform
cd ~/padel365/terraform
# Efface l'état, sa sauvegarde et le plan de l'essai précédent
rm -f terraform.tfstate terraform.tfstate.backup plan.tfplan
```

</details>

---

## Exercice 1 : Lire ce qui est fourni

**Le but :** avant de compléter le code, savoir ce qui est déjà écrit, d'où viennent les valeurs, et où sont les trous à remplir.

**À faire :** affichez les fichiers un par un. Le commentaire au-dessus de chaque commande dit ce qu'il faut y chercher ; chaque question ci-dessous porte sur un fichier.

**Terminal `bootstrap`, dossier `~/padel365`**

```bash
# Se place dans le dossier Terraform
cd ~/padel365/terraform
# Question 1. Les réglages du projet (variables) : repérez celles qui n'ont pas de valeur par défaut (pas de ligne default)
cat variables.tf
# Question 2. Ce que Terraform va lire (blocs data) ou créer (blocs resource), et les ??? de l'exercice 2
cat main.tf
# Question 2 (suite). Le module réseau, déjà écrit : ce qu'il attend (blocs variable) et ce qu'il rend (blocs output)
cat modules/vpc/variables.tf modules/vpc/outputs.tf
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Deux variables n'ont pas de valeur par défaut. Pourquoi est-ce à vous de donner leurs valeurs ?
2. `main.tf` ne crée ni le réseau ni le pare-feu. Qui les crée, et comment les machines s'y branchent-elles ?

</div>

<details class="tip" markdown>
<summary><strong>Indice : où lire les entrées et les sorties d'un module ?</strong></summary>

Un module est un **dossier** de code. Ses **entrées** sont les blocs `variable "…"` de son `variables.tf` ; ses **sorties**, les blocs `output "…"` de son `outputs.tf`. On lit ensuite une sortie avec `module.<nom>.<sortie>`, par exemple `module.reseau.subnet_id` : cherchez `module.reseau` dans `main.tf`.

</details>

---

## Exercice 2 : Compléter le code

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Les blocs se **référencent** les uns les autres ; Terraform en déduit l'ordre de création.
* Les **variables** séparent ce qui change d'un environnement à l'autre (fichiers `*.tfvars`) de ce qui ne change pas (le code).

</div>

### Étape 1 : Typer deux variables

**À faire :** à la fin de `variables.tf`, complétez les trois `???` des variables `nb_nodes` et `instance_type`.

```hcl
variable "nb_nodes" {
  description = "Nombre de machines (1 à 3)"
  type        = ???  # un nombre
  default     = 1
  validation {
    condition     = var.nb_nodes >= 1 && var.nb_nodes <= 3
    error_message = "nb_nodes doit être compris entre 1 et 3."
  }
}

variable "instance_type" {
  description = "Type des machines"
  type        = ???  # un texte
  default     = "???" # la taille t3.small
}
```

<details class="tip" markdown>
<summary><strong>Indice : les types (un exemple, puis à vous)</strong></summary>

* **Exemple :** `nb_nodes` est un nombre, donc `type = number`.
* **À vous :** `instance_type` est un texte. Regardez la variable `env`, plus haut dans le fichier : elle aussi est un texte.

</details>

<details class="success" markdown>
<summary><strong>Réponse : les trois <code>???</code> de <code>variables.tf</code></strong></summary>

* `nb_nodes` : `type = number`
* `instance_type` : `type = string` et `default = "t3.small"`

</details>

### Étape 2 : Étiqueter les ressources et décrire les machines

**Pourquoi ?** Une **étiquette** (*tag*) est une paire `nom = valeur` posée sur une ressource AWS. Elle sert à trier la facture : combien coûte Padel365, et qui paie.

**La demande de la DSI :** « Toute ressource de Padel365 porte le nom du projet, son environnement et le centre de coût qui la paie, **CC-1042**. Sans ces étiquettes, la dépense part dans les frais généraux. »

**À faire :** ouvrez `main.tf` et complétez ses six `???`. D'abord, en haut, les deux étiquettes :

```hcl
provider "aws" {
  region = var.region

  default_tags { # étiquettes par défaut
    tags = {
      projet        = "???"      # le nom du projet
      environnement = var.env    # la variable env : dev, recette ou prod
      centre_cout   = "???"      # le centre de coût qui paie
      gere_par      = "terraform"
    }
  }
}
```

| `???` | Indice |
| :--- | :--- |
| `projet` | Le nom du projet est déjà écrit dans `main.tf`, en tête du nom des machines : cherchez la ligne `Name =` du bloc `aws_instance`. Gardez le premier mot, sans `-${var.env}` |
| `environnement` | **Exemple, déjà écrit :** `var.env`, sans guillemets, car c'est une variable et non un texte fixe |
| `centre_cout` | Relisez la demande de la DSI, juste au-dessus du code |

<details class="tip" markdown>
<summary><strong>Indice : guillemets ou pas ?</strong></summary>

Un **texte fixe** s'écrit entre guillemets (`"terraform"`, comme `gere_par`) ; une **variable** s'écrit sans (`var.env`). Les deux valeurs à trouver sont des textes fixes : les guillemets sont déjà là, écrivez seulement entre eux.

</details>

<details class="success" markdown>
<summary><strong>Réponse : les deux étiquettes</strong></summary>

* `projet = "padel365"`
* `centre_cout = "CC-1042"`

</details>


**Puis, en bas du même fichier,** les quatre `???` de la ressource `aws_instance`. Chacun **lit** une variable ou un bloc déjà écrit plus haut.

```hcl
resource "aws_instance" "node" {
  count                  = ???                               # le nombre de machines
  ami                    = ???                               # l'image lue plus haut
  instance_type          = ???                               # la taille des machines
  subnet_id              = module.reseau.subnet_id           # le sous-réseau, sortie du module
  vpc_security_group_ids = [module.reseau.security_group_id] # le pare-feu du module (une liste)
  key_name               = ???                               # la paire de clés
  # … disque, métadonnées : déjà écrits
  tags = {
    Name = "padel365-${var.env}-${count.index + 1}" # padel365-dev-1, padel365-dev-2
  }
}
```

| `???` | Indice |
| :--- | :--- |
| `count` | **Exemple :** `count = var.nb_nodes`. Une variable de `variables.tf` se lit `var.<nom>` |
| `ami` | l'identifiant (`id`) de l'image lue par le bloc `data "aws_ami" "ubuntu"` |
| `instance_type` | **À vous**, sur le même modèle que `count` |
| `key_name` | le nom (`key_name`) de la paire de clés créée par le bloc `resource "aws_key_pair" "formation"` |

<details class="tip" markdown>
<summary><strong>Réponse : les quatre <code>???</code> de <code>aws_instance</code></strong></summary>

Une référence s'écrit `<type>.<nom>.<attribut>`, précédée de `data.` pour un bloc `data` :

* `ami = data.aws_ami.ubuntu.id`
* `key_name = aws_key_pair.formation.key_name`

Et les deux autres : `count = var.nb_nodes`, `instance_type = var.instance_type`.

</details>

### Étape 3 : Déclarer la sortie et donner les valeurs

**À faire :** dans `outputs.tf`, complétez l'attribut qui donne l'**adresse IP publique** de chaque machine. Dans `formation.tfvars`, donnez les valeurs de l'environnement de la formation : `dev`, avec **2** machines.

```hcl
# outputs.tf
output "ips" {
  description = "IP publiques des machines"
  value       = aws_instance.node[*].??? # [*] : toutes les machines
}
```

```hcl
# formation.tfvars
env      = "???"
nb_nodes = ???
```

| `???` | Indice |
| :--- | :--- |
| `outputs.tf` : l'attribut | l'adresse IP **publique** d'une machine ; la privée s'appelle `private_ip` |
| `formation.tfvars` : `env` | **Exemple :** `env = "dev"`. Un texte s'écrit entre guillemets, déjà présents dans le fichier |
| `formation.tfvars` : `nb_nodes` | **À vous :** un nombre, sans guillemets |

<details class="success" markdown>
<summary><strong>Réponse : <code>outputs.tf</code> et <code>formation.tfvars</code></strong></summary>

* `outputs.tf` : `value = aws_instance.node[*].public_ip`
* `formation.tfvars` : `env = "dev"` et `nb_nodes = 2`

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Le bloc `aws_instance` ne contient pas l'étiquette `centre_cout`. Les machines l'auront-elles quand même ? Vous le vérifierez à l'exercice 3.
2. Le fichier ne dit pas dans quel ordre créer les choses. Comment Terraform sait-il qu'il doit créer la paire de clés **avant** les machines ?

</div>

---

## Exercice 3 : Planifier, puis créer

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `plan` **montre** sans rien changer ; `apply` **agit**, et enregistre ce qu'il a créé dans l'**état**.
* Relancer le même code sur une infrastructure déjà conforme ne change rien : c'est l'**idempotence**.

</div>

### Étape 1 : Fournir les valeurs personnelles

**À faire :** créez une clé SSH dédiée aux machines, puis donnez à Terraform les deux valeurs qui ne vont pas dans Git, sous forme de variables d'environnement `TF_VAR_<nom de la variable>`.

**Terminal `bootstrap`, dossier `~/padel365/terraform`**

```bash
# Crée une paire de clés dédiée aux machines (sans phrase de passe) : padel365 (privée) et padel365.pub (publique)
# (si la question « Overwrite (y/n)? » s'affiche, la clé existe déjà : répondez n)
ssh-keygen -t ed25519 -f ~/.ssh/padel365 -N "" -C "padel365-<prenom>"
# Clé à déposer sur les machines : la PUBLIQUE (.pub), lue dans le fichier ; la privée ne quitte jamais bootstrap
export TF_VAR_cle_ssh_publique=$(cat ~/.ssh/padel365.pub)
# Affiche l'adresse publique de bootstrap
curl https://checkip.amazonaws.com
# Seule adresse autorisée en SSH : remplacez <ip-affichée> par l'adresse ci-dessus (/32 = une seule adresse)
export TF_VAR_cidr_admin=<ip-affichée>/32
# Vérifie les deux valeurs
env | grep TF_VAR
```

*Si vous ouvrez un nouveau terminal, refaites `cd ~/padel365/terraform` et les deux `export`.*

### Étape 2 : Initialiser, vérifier, planifier

**À faire :** lancez les commandes une par une. Lisez ce que chacune affiche avant de passer à la suivante.

**Terminal `bootstrap`, dossier `~/padel365/terraform`**

```bash
# Prépare le dossier : télécharge le provider AWS
terraform init
# Met le code en forme (affiche les fichiers qu'elle a retouchés)
terraform fmt
# Vérifie le code, sans contacter AWS
terraform validate
# Calcule le plan avec les valeurs de la formation, et l'enregistre dans plan.tfplan
terraform plan -var-file=formation.tfvars -out=plan.tfplan
```

<details class="tip" markdown>
<summary><strong>Indice : lire une erreur de init ou de validate</strong></summary>

* `Invalid expression` ou `Invalid character` : un `???` est resté dans le fichier et à la ligne indiqués.
* `Reference to undeclared resource` : un nom mal écrit, ou `data.` oublié devant l'image.
* `Unsupported attribute` : cet attribut ou cette sortie n'existe pas (relisez l'indice des références).
* `No value for required variable` (au `plan`) : un `export` manque, par exemple dans un nouveau terminal.

</details>

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de ressources le plan va-t-il créer (dernière ligne, `Plan: … to add`) ? Combien viennent du module réseau (lignes qui commencent par `# module.reseau`) ?
2. Pourquoi l'adresse IP publique des machines est-elle `(known after apply)` ?
3. Relancez le plan en ajoutant `-var nb_nodes=5`. Que se passe-t-il ? Lisez la **dernière** ligne d'erreur : une machine a-t-elle été créée ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

`Success! The configuration is valid.`, puis `Plan: 9 to add, 0 to change, 0 to destroy.`

</details>

### Étape 3 : Appliquer le plan

**À faire :** appliquez **ce** plan, affichez les adresses des machines, puis vérifiez leurs étiquettes, vues par AWS.

**Terminal `bootstrap`, dossier `~/padel365/terraform`**

```bash
# Applique exactement le plan enregistré (aucune nouvelle question)
time terraform apply plan.tfplan
# Affiche la sortie déclarée dans outputs.tf : les adresses publiques des machines
terraform output ips
# Le centre de coût de chaque machine, vu par AWS
aws ec2 describe-tags --filters Name=key,Values=centre_cout Name=resource-type,Values=instance --output table
# Le début du fichier d'état, créé par apply
head -c 400 terraform.tfstate
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de temps la création a-t-elle pris (ligne `real` de `time`) ?
2. Un fichier `terraform.tfstate` est apparu dans le dossier (`ls`). Est-il dans la liste des fichiers ignorés par Git (`cat .gitignore`) ? Pourquoi, à votre avis ?

</div>

### Étape 4 : Relancer le même plan

**À faire :** relancez la commande `terraform plan` de l'étape 2 (sans `-out`), et lisez la dernière ligne.

Résultat attendu : `No changes. Your infrastructure matches the configuration.` Le code n'a pas changé et les machines existent : il n'y a rien à faire. C'est l'**idempotence**.

<details class="tip" markdown>
<summary><strong>Indice : « Changes to Outputs » sans ressource à changer</strong></summary>

Vos machines ont été arrêtées puis redémarrées (fin de session du Learner Lab) : AWS leur a donné de nouvelles adresses publiques, que l'état ne connaît pas encore. `terraform apply -refresh-only -var-file=formation.tfvars` met l'état et la sortie `ips` à jour, sans rien modifier dans AWS.

</details>

<details class="tip" markdown>
<summary><strong>Indice : <code>InvalidKeyPair.Duplicate</code></strong></summary>

Un essai précédent a laissé chez AWS la paire de clés `padel365-dev`, que votre état Terraform ne connaît pas. Retirez-la, puis relancez `terraform plan` et `terraform apply` (vos fichiers ne changent pas) :

```bash
# Retire d'AWS la paire de clés laissée par l'essai précédent
aws ec2 delete-key-pair --region us-east-1 --key-name padel365-dev
```

</details>

---

## Exercice 4 : Modifier, et détecter une dérive

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* Changer une valeur ne recrée pas tout : Terraform calcule le **plus petit écart**.
* Une modification faite **à la main** dans la console est une **dérive** : le plan suivant la signale et propose de l'annuler.

</div>

### Étape 1 : Passer à trois machines (sans appliquer)

**À faire :** calculez le plan d'un environnement à 3 machines, **sans l'appliquer**, en remplaçant une seule valeur de `formation.tfvars` sur la ligne de commande.

**Terminal `bootstrap`, dossier `~/padel365/terraform`**

```bash
# Plan avec une machine de plus (-var remplace la valeur de formation.tfvars, le temps de cette commande)
terraform plan -var-file=formation.tfvars -var nb_nodes=3
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de ressources sont ajoutées, modifiées, détruites ? Les deux machines existantes sont-elles touchées ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

`Plan: 1 to add, 0 to change, 0 to destroy.`

</details>

### Étape 2 : Provoquer une dérive, puis la réparer

**Le but :** voir que Terraform remarque une modification faite à la main, et la répare.

Un collègue « dépanne » la recette en changeant à la main l'étiquette d'une machine. Les deux premières commandes jouent ce collègue.

**Terminal `bootstrap`, dossier `~/padel365/terraform`**

```bash
# Identifiant AWS de la première machine, lu dans l'état de Terraform : id = "i-…"
terraform state show 'aws_instance.node[0]' | grep -w id
# Le collègue change à la main son centre de coût (remplacez <id> par l'identifiant i-… affiché)
aws ec2 create-tags --resources <id> --tags Key=centre_cout,Value=CC-9999
# Terraform compare le code et la réalité
terraform plan -var-file=formation.tfvars
# Terraform remet la valeur du code (répondez yes)
terraform apply -var-file=formation.tfvars
# Plus aucun écart
terraform plan -var-file=formation.tfvars
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Que propose le premier plan ?
2. Après l'`apply`, que vaut le centre de coût ? Que devient le « dépannage » du collègue ?
3. La prochaine fois, que doit faire le collègue au lieu de modifier à la main ?

</div>

<details class="example" markdown>
<summary><strong>Résultat attendu</strong></summary>

Premier plan : `aws_instance.node[0]` en `update in-place`, `centre_cout` de `"CC-9999"` vers `"CC-1042"`, puis `Plan: 0 to add, 1 to change, 0 to destroy.` Après l'`apply` : `No changes.`

</details>

<details class="tip" markdown>
<summary><strong>Pourquoi <code>node[0]</code> pour la machine <code>padel365-dev-1</code> ?</strong></summary>

`count = 2` crée deux exemplaires, numérotés à partir de **0** : `node[0]` et `node[1]`. C'est pourquoi le nom, dans `main.tf`, ajoute 1 (`count.index + 1`) : les machines s'appellent `padel365-dev-1` et `padel365-dev-2`.

</details>

**Gardez vos deux machines** : la partie 2 les configure avec Ansible, puis les détruit.

---

## À retenir

* L'**Infrastructure as Code** fait de l'environnement un produit **jetable et reproductible** : créé, modifié et détruit par le même code, relu et versionné comme l'application.
* Terraform **crée** l'infrastructure (`resource`), **lit** ce qui existe déjà (`data`) et **réutilise** modules et variables par simple **référence** ; il en déduit l'ordre de création.
* `plan` montre l'écart entre le code, l'**état** et la réalité ; `apply` ne change que cet écart. Relancé sans changement : `No changes`.
* L'état est précieux et sensible : jamais dans Git, partagé et verrouillé en équipe (backend GitLab, S3).
* Les **étiquettes** posées une fois (`default_tags`) attribuent chaque coût à un projet et à un centre de coût. Une modification manuelle est une **dérive**, détectée au plan suivant.

Les machines existent, mais elles sont vides : ni compte administrateur, ni Docker. La partie 2 les **configure**.

---

## Critères de Validation (Checklist)

- [ ] `terraform validate` répondait `Success!` : plus aucun `???` dans `terraform/`.
- [ ] `terraform plan -var-file=formation.tfvars` annonçait `9 to add`, et `-var nb_nodes=5` était refusé.
- [ ] `terraform output ips` affichait deux adresses, et la table AWS montrait le centre de coût `CC-1042`.
- [ ] Le plan relancé après `apply` affichait `No changes`.
- [ ] Le plan à 3 machines n'ajoutait qu'une ressource ; le plan après dérive proposait de remettre `CC-1042`, et `apply` l'a remis (`No changes` ensuite).

---

👉 Suite : [Atelier 02, partie 2 : Configurer avec Ansible](../2-Ansible/README.md).
