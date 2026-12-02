# Atelier 05 : Infrastructure as Code avec OpenTofu et Ansible

### Objectifs Pédagogiques :
* **Compléter** une configuration OpenTofu : une source de données (`data`), une ressource qui réutilise un module et des variables, et une sortie (`output`).
* **Exécuter** le cycle `init` → `plan` → `apply`, puis **démontrer** l'idempotence d'OpenTofu grâce à son **état**.
* **Vérifier** les étiquettes de suivi des coûts posées automatiquement sur chaque ressource.
* **Générer** un inventaire Ansible depuis les sorties OpenTofu et **appliquer** une configuration de base, relançable sans effet (`changed=0`).
* **Détruire** proprement l'infrastructure créée.

> Programme MG7080 : chapitre 6 « Infrastructure as Code avec OpenTofu et Ansible » · Objectif 5 · Durée indicative : **45 min**

<div class="admonition note" markdown>
<p class="admonition-title"><strong>Prérequis et modalités</strong></p>

* **Environnement :** celui de l'[Atelier 00](../00-Installation-Cluster-CloudShell/README.md). Le Learner Lab est démarré (voyant vert), AWS CloudShell est ouvert en région `us-east-1`, et `ssh bootstrap` fonctionne. OpenTofu, Ansible, jq et l'AWS CLI y sont installés (étape « Compléter l'outillage DevOps » de l'Atelier 00). Rien ne s'installe sur votre poste.
* **Fournis par le formateur :** l'URL du dépôt Padel365 sur GitLab, votre identifiant et votre jeton d'accès GitLab (voir l'[Atelier 01](../01-Git-Workflow-Collaboratif/README.md)).
* **Branche de départ :** `pratique-6.1-depart`.
* Le libellé en gras au-dessus de chaque bloc indique le terminal : **AWS CloudShell** ou **Terminal `bootstrap`**.

</div>

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Budget AWS Academy</strong></p>

L'atelier crée 2 instances `t3.small` (environ 0,02 $/h chacune) en plus de `bootstrap` et du cluster. L'exercice 4 les détruit : ne le sautez pas.

</div>

---

## Contexte Métier

À l'Atelier 04, Jenkins a pris en charge la construction et la publication des images à chaque push. Mais les machines de l'environnement de recette, elles, sont toujours montées à la main dans la console AWS. Personne ne savait plus quelle machine servait à quoi, deux serveurs « identiques » n'avaient pas les mêmes paquets, et la facture AWS ne disait pas quel projet coûtait quoi.

L'équipe plateforme a décidé :

1. **OpenTofu crée l'infrastructure** : réseau, pare-feu, machines. Le code est versionné, relu en Merge Request, et chaque ressource porte les étiquettes de coûts du projet (`projet`, `environnement`, `centre_cout`…).
2. **Ansible configure les machines** : paquets, comptes administrateurs, durcissement SSH, Docker. Relancer la configuration ne change rien si tout est déjà conforme.

Votre mission : créer l'environnement `dev` (2 machines), le configurer, puis le détruire.

```text
AWS CloudShell -> ssh bootstrap -> tofu apply          -> VPC + 2 instances padel365-dev-1 / padel365-dev-2
                                -> ansible-playbook    -> paquets, comptes, SSH durci, Docker sur les 2 instances
```

<div class="admonition tip" markdown>
<p class="admonition-title"><strong>Mode d'emploi</strong></p>

* Les encadrés rouges **« À vous de répondre »** contiennent les questions : notez vos réponses, elles sont reprises en fin d'atelier.
* Les encadrés **« Indice »** sont repliés : ouvrez-les seulement si vous bloquez.
* Remplacez partout `<prenom>` par votre prénom en minuscules, sans accent (exemple : `lea`).
* Pour modifier un fichier sur `bootstrap` : `nano fichier`, puis `Ctrl+O` et `Entrée` pour enregistrer, `Ctrl+X` pour quitter. Dans CloudShell, collez avec `Ctrl+Maj+V`.

</div>

---

## Étape 0 : Préparer le terminal `bootstrap`

### 0.1 Ouvrir le terminal

**AWS CloudShell**

```bash
ssh bootstrap
```

Le prompt devient `ubuntu@bootstrap`.

### 0.2 Récupérer Padel365

**Terminal `bootstrap`**

```bash
git clone https://gitlab.local/padel365/padel365.git ~/padel365
cd ~/padel365
git switch pratique-6.1-depart
ls infra ansible
```

Git demande votre identifiant GitLab, puis votre **jeton d'accès** comme mot de passe.

<details class="warning" markdown>
<summary><strong>🔄 Repartez de zéro (atelier déjà commencé)</strong></summary>

Si des instances `padel365-dev-*` existent encore d'une tentative précédente, détruisez-les d'abord (exercice 4), puis :

**Terminal `bootstrap`**

```bash
rm -rf ~/padel365
```

et reprenez l'étape 0.2.

</details>

---

## Exercice 1 : Écrire les fichiers OpenTofu

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* La différence entre une **ressource** (`resource` : OpenTofu la crée et la gère) et une **source de données** (`data` : OpenTofu la lit seulement).
* Comment une ressource **réutilise** un module, des variables et d'autres ressources par simple référence (`module.reseau.subnet_id`).

</div>

### Étape 1 : Lire le code existant

**Terminal `bootstrap`**

```bash
cd ~/padel365/infra
cat versions.tf variables.tf main.tf
cat modules/vpc/outputs.tf
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Quel **provider** utilise cette configuration ? Dans quel fichier sa version est-elle fixée ?
2. Dans `main.tf`, où sont définies les étiquettes `projet`, `centre_cout`… ? Sur quelles ressources s'appliquent-elles ?
3. Quelles variables de `variables.tf` n'ont **pas** de valeur par défaut ? Qui devra les fournir ?

</div>

### Étape 2 : Chercher l'image Ubuntu

Les identifiants d'image (AMI) changent d'une région à l'autre et à chaque mise à jour d'Ubuntu : on ne les écrit pas en dur, on les **cherche**. Ouvrez `main.tf` :

**Terminal `bootstrap`**

```bash
nano main.tf
```

Juste **avant** le bloc `resource "aws_key_pair" "formation"`, ajoutez :

```hcl
# Dernière image Ubuntu 24.04 LTS publiée par Canonical dans la région
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}
```

### Étape 3 : Déclarer les machines

Toujours dans `main.tf`, à la **fin** du fichier, ajoutez la ressource ci-dessous, en remplaçant les trois `???` :

```hcl
resource "aws_instance" "node" {
  count                  = var.nb_nodes
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = ???   # le sous-réseau créé par le module reseau
  vpc_security_group_ids = [???] # le groupe de sécurité créé par le module reseau
  key_name               = ???   # la paire de clés déclarée plus haut dans main.tf

  root_block_device {
    volume_size = 20
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required" # IMDSv2 obligatoire
  }

  tags = {
    Name = "padel365-${var.env}-${count.index + 1}"
  }

  lifecycle {
    ignore_changes = [ami] # une nouvelle image Ubuntu ne doit pas recréer les machines
  }
}
```

Enregistrez et quittez.

<details class="tip" markdown>
<summary><strong>Indice : la forme d'une référence</strong></summary>

* Sortie d'un module : `module.<nom du module>.<nom de la sortie>`, par exemple `module.reseau.vpc_id`.
* Attribut d'une ressource : `<type>.<nom>.<attribut>`. La paire de clés AWS s'appelle `aws_key_pair.formation` et son nom est l'attribut `key_name`.

</details>

### Étape 4 : Exposer les adresses des machines

Le fichier `outputs.tf` ne contient qu'un commentaire. Ajoutez en dessous les sorties dont Ansible aura besoin, les adresses IP publiques des machines :

**Terminal `bootstrap`**

```bash
nano outputs.tf
```

```hcl
output "ips" {
  description = "IP publiques des machines (inventaire Ansible)"
  value       = aws_instance.node[*].public_ip
}

output "vpc_id" {
  value = module.reseau.vpc_id
}
```

### Étape 5 : Mettre le code en forme

**Terminal `bootstrap`**

```bash
tofu fmt
git diff --stat
```

`tofu fmt` aligne l'indentation et les `=` selon la convention, et affiche le nom des fichiers qu'il a modifiés (rien s'ils l'étaient déjà).

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi `aws_ami` est-il un bloc `data` et non un bloc `resource` ?
2. Avec `count = var.nb_nodes` et `nb_nodes = 2`, combien d'instances seront créées ? Quels seront leurs noms ?
3. Que signifie le `[*]` dans `aws_instance.node[*].public_ip` ?

</div>

---

## Exercice 2 : Planifier et appliquer

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* `plan` montre ce qui **va** changer, sans rien toucher ; `apply` le fait.
* L'**état** (`terraform.tfstate`) est la mémoire d'OpenTofu : il compare le code, l'état et la réalité, et ne change que l'écart. C'est ce qui le rend **idempotent**.

</div>

### Étape 1 : Fournir les variables sans les écrire dans le code

Les valeurs non secrètes de l'atelier sont dans `formation.tfvars` (région `us-east-1`, environnement `dev`, 2 machines `t3.small`). Les trois autres passent par des variables d'environnement `TF_VAR_<nom>` :

**Terminal `bootstrap`**

```bash
cat formation.tfvars
ssh-keygen -t ed25519 -f ~/.ssh/padel365 -N "" -C "padel365-<prenom>"
export TF_VAR_cle_ssh_publique="$(cat ~/.ssh/padel365.pub)"
export TF_VAR_cidr_admin="$(curl -s https://checkip.amazonaws.com)/32"
read -rsp "Passphrase de l'état (16 caractères minimum) : " TF_VAR_passphrase_etat; echo
export TF_VAR_passphrase_etat
echo "$TF_VAR_cidr_admin"
```

| Variable | Valeur | Pourquoi pas dans un fichier versionné ? |
| :--- | :--- | :--- |
| `cle_ssh_publique` | la clé que vous venez de générer | propre à chacun |
| `cidr_admin` | l'adresse publique de `bootstrap`, seule autorisée en SSH sur les machines | propre à chacun |
| `passphrase_etat` | la phrase qui chiffre l'état | **secret** |

Notez votre passphrase : elle sera redemandée si vous ouvrez un nouveau terminal (la commande `read` ne l'affiche pas).

<div class="admonition warning" markdown>
<p class="admonition-title"><strong>Les variables d'environnement disparaissent avec le terminal</strong></p>

Si CloudShell se ferme ou si vous rouvrez `ssh bootstrap`, refaites `cd ~/padel365/infra` et les quatre lignes `export` / `read` de cette étape **avant** toute commande `tofu`. Sans elles, OpenTofu vous demande les valeurs une à une, ou refuse de lire l'état chiffré.

</div>

### Étape 2 : Garder l'état sur `bootstrap`

`versions.tf` prévoit un état **partagé** dans GitLab (`backend "http"`) : en équipe, tout le monde travaille sur le même état, verrouillé pendant chaque `apply`. Pour l'atelier, chacun garde le sien sur `bootstrap`. Un fichier `*_override.tf` remplace ce réglage sans modifier `versions.tf` :

**Terminal `bootstrap`**

```bash
cat > backend_override.tf <<'EOF'
# Atelier uniquement : état local sur bootstrap au lieu de l'état partagé GitLab
terraform {
  backend "local" {}
}
EOF
```

### Étape 3 : Initialiser et valider

**Terminal `bootstrap`**

```bash
tofu init
tofu validate
```

Résultat attendu : `OpenTofu has been successfully initialized!`, puis `Success! The configuration is valid.`

<details class="tip" markdown>
<summary><strong>Indice : <code>tofu validate</code> signale une erreur</strong></summary>

* `Reference to undeclared resource` ou `Unsupported attribute` : une des trois références de l'étape 3 de l'exercice 1 est fausse. Comparez avec `modules/vpc/outputs.tf` et le bloc `aws_key_pair`.
* `Invalid reference` sur une ligne `???` : un `???` n'a pas été remplacé.
* `Duplicate output definition` : le bloc `output` a été collé deux fois dans `outputs.tf`.

</details>

### Étape 4 : Planifier

**Terminal `bootstrap`**

```bash
tofu plan -var-file=formation.tfvars -out=plan.tfplan
```

Lisez le plan : chaque ressource à créer est précédée d'un `+`. La dernière ligne résume : `Plan: N to add, 0 to change, 0 to destroy.`

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de ressources le plan va-t-il créer ? Lesquelles viennent du module `reseau` ?
2. Quelle valeur le plan affiche-t-il pour `ami` ? Pour `public_ip` ? Pourquoi `public_ip` n'est-elle pas encore connue ?
3. Le plan a-t-il créé quelque chose dans AWS ?

</div>

### Étape 5 : Appliquer

**Terminal `bootstrap`**

```bash
tofu apply plan.tfplan
tofu output
```

Résultat attendu, en une à deux minutes : `Apply complete! Resources: N added, 0 changed, 0 destroyed.`, puis les deux adresses IP sous `ips`.

<details class="tip" markdown>
<summary><strong>Indice : <code>tofu apply</code> échoue</strong></summary>

* `ExpiredToken`, `RequestExpired` ou `UnauthorizedOperation` : la session du Learner Lab a expiré. Relancez **Start Lab**, puis la commande du matin de l'Atelier 00, et relancez le `plan` puis l'`apply`.
* `Unsupported` ou `not authorized` sur un type d'instance : relancez le `plan` avec `-var instance_type=t3.micro`.
* `Saved plan is stale` : l'état a changé depuis le `plan` ; relancez le `plan`, puis l'`apply`.

</details>

### Étape 6 : Constater l'idempotence

Relancez exactement le même plan :

**Terminal `bootstrap`**

```bash
tofu plan -var-file=formation.tfvars
```

Résultat attendu : `No changes. Your infrastructure matches the configuration.`

Puis demandez-lui une troisième machine, **sans appliquer** :

**Terminal `bootstrap`**

```bash
tofu plan -var-file=formation.tfvars -var nb_nodes=3
tofu state list
jq -c 'keys' terraform.tfstate
```

`tofu state list` affiche les ressources que l'**état** connaît. Le fichier, lui, ne les montre pas : à côté de quelques métadonnées (`serial`, `lineage`, `meta`), tout son contenu est dans `encrypted_data`, **chiffré** avec votre passphrase (bloc `encryption` de `versions.tf`).

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Pourquoi le deuxième plan ne propose-t-il rien, alors que le code n'a pas changé depuis l'`apply` ?
2. Avec `nb_nodes=3`, combien de ressources le plan ajoute-t-il ? Touche-t-il aux deux machines existantes ?
3. Comment OpenTofu sait-il que les deux machines existent déjà ? Pourquoi chiffrer ce fichier ?

</div>

### Étape 7 : Vérifier les étiquettes de coûts

**Terminal `bootstrap`**

```bash
aws ec2 describe-instances --region us-east-1 \
  --filters Name=tag:projet,Values=padel365 Name=instance-state-name,Values=running \
  --query "Reservations[].Instances[].{Nom:Tags[?Key=='Name']|[0].Value,Environnement:Tags[?Key=='environnement']|[0].Value,CentreCout:Tags[?Key=='centre_cout']|[0].Value,GerePar:Tags[?Key=='gere_par']|[0].Value}" \
  --output table
```

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Vous n'avez écrit aucune étiquette `centre_cout` dans le bloc `aws_instance`. D'où vient-elle ?
2. À quoi le service financier peut-il utiliser ces étiquettes dans la facture AWS ?

</div>

---

## Exercice 3 : Configurer les machines avec Ansible

<div class="admonition abstract" markdown>
<p class="admonition-title"><strong>Ce que vous allez comprendre</strong></p>

* OpenTofu **crée** les machines, Ansible les **configure** : l'inventaire Ansible se déduit des sorties OpenTofu.
* Un playbook décrit un **état voulu** : la première exécution change les machines, la seconde ne change rien (`changed=0`).

</div>

### Étape 1 : Construire l'inventaire et tester la connexion

**Terminal `bootstrap`**

```bash
cd ~/padel365/ansible
{ echo "[nodes]"; tofu -chdir=../infra output -json ips | jq -r '.[]'; } > inventaire
cat inventaire
cat ansible.cfg
```

Le fichier `inventaire` liste vos deux machines dans le groupe `nodes`. Il est ignoré par Git (`.gitignore`) : il change à chaque création.

**Terminal `bootstrap`**

```bash
export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/padel365
ansible nodes -m ping
```

Résultat attendu : `SUCCESS` et `"ping": "pong"` pour chaque machine.

<details class="tip" markdown>
<summary><strong>Indice : <code>UNREACHABLE</code></strong></summary>

* Les machines viennent de démarrer : attendez une minute et relancez.
* `Permission denied (publickey)` : la variable `ANSIBLE_PRIVATE_KEY_FILE` manque (nouveau terminal ?) ; refaites l'`export`.
* `Connection timed out` : `TF_VAR_cidr_admin` ne contenait pas l'adresse de `bootstrap` au moment de l'`apply`. Vérifiez avec `curl -s https://checkip.amazonaws.com`, corrigez l'export, puis relancez `plan` et `apply` : OpenTofu ne modifie que la règle du groupe de sécurité.

</details>

### Étape 2 : Appliquer la configuration

Parcourez `socle.yml` (`cat socle.yml`). Il crée un compte administrateur par nom de la liste `admin_users`, avec la clé publique `cles/<nom>.pub`. Déclarez-vous comme administrateur, avec la clé générée à l'exercice 2 :

**Terminal `bootstrap`**

```bash
cp ~/.ssh/padel365.pub cles/<prenom>.pub
ansible-playbook socle.yml -e '{"admin_users": ["<prenom>"]}'
```

Comptez deux à trois minutes (installation des paquets). La ligne `PLAY RECAP` résume, pour chaque machine, le nombre de tâches `ok` (déjà conformes) et `changed` (modifiées).

### Étape 3 : Relancer : rien ne change

**Terminal `bootstrap`**

```bash
ansible-playbook socle.yml -e '{"admin_users": ["<prenom>"]}'
```

Résultat attendu : `changed=0` pour les deux machines.

### Étape 4 : Prévoir un changement sans l'appliquer

L'équipe envisage de passer les serveurs en heure UTC. Simulez-le :

**Terminal `bootstrap`**

```bash
ansible-playbook socle.yml -e '{"admin_users": ["<prenom>"], "fuseau": "UTC"}' --check --diff
```

`--check` n'applique rien ; `--diff` montre ce qui changerait.

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Combien de tâches étaient `changed` à l'étape 2 ? À l'étape 3 ? Pourquoi cette différence ?
2. À l'étape 4, quelle tâche apparaît `changed` ? A-t-elle vraiment modifié les machines ?
3. Qu'apporte `--check --diff` avant d'appliquer un playbook en production ?
4. Dans `socle.yml`, quand le handler « Redémarrer SSH » s'exécute-t-il ? Pourquoi pas à chaque exécution ?

</div>

---

## Exercice 4 : Détruire l'infrastructure

**Terminal `bootstrap`**

```bash
cd ~/padel365/infra
tofu destroy -var-file=formation.tfvars
```

Vérifiez la liste, puis répondez `yes`. Résultat attendu : `Destroy complete! Resources: N destroyed.`

<div class="admonition question" markdown>
<p class="admonition-title"><strong>À vous de répondre</strong></p>

1. Comment OpenTofu sait-il quoi détruire, sans toucher à `bootstrap` ni au cluster de l'Atelier 00 ?

</div>

<details class="tip" markdown>
<summary><strong>Pour aller plus loin : les secrets avec SOPS ou Vault</strong></summary>

Ici, la passphrase passe par une variable d'environnement tapée à la main. En équipe, elle serait stockée chiffrée dans le dépôt avec **SOPS** (fichier `secrets.enc.yaml` déchiffré à la volée), ou lue dans **HashiCorp Vault** par le pipeline. Le chapitre en présente les principes.

</details>

---

## À retenir

* OpenTofu **crée** l'infrastructure (`resource`), **lit** ce qui existe déjà (`data`), et **réutilise** modules et variables par simple référence.
* `plan` montre l'écart entre le code, l'**état** et la réalité ; `apply` ne change que cet écart : c'est l'**idempotence**.
* L'état est précieux et sensible : partagé et verrouillé en équipe (backend GitLab), **chiffré**, jamais versionné.
* Les **étiquettes** posées une fois dans le provider (`default_tags`) attribuent chaque coût à un projet et un centre de coût.
* Ansible **configure** ce qu'OpenTofu a créé : un playbook décrit un état voulu, relançable sans effet (`changed=0`), prévisualisable avec `--check --diff`.

L'infrastructure se crée et se configure désormais en quelques commandes rejouables. Reste un geste manuel : déployer chaque nouvelle version de l'application (`helm upgrade`), sans trace de qui a déployé quoi. L'Atelier 06 le confie à **Argo CD**.

---

## Critères de Validation (Checklist)

- [ ] `tofu validate` affiche `Success! The configuration is valid.`
- [ ] Après l'`apply`, un second `tofu plan -var-file=formation.tfvars` affiche `No changes.`
- [ ] `jq -c 'keys' terraform.tfstate` affiche `encrypted_data` et aucune clé `resources` : l'état est chiffré.
- [ ] La commande `aws ec2 describe-instances` de l'étape 8 affiche vos deux machines avec `centre_cout` = `CC-1042` et `gere_par` = `opentofu`.
- [ ] `ansible nodes -m ping` répond `pong` pour les deux machines.
- [ ] La seconde exécution du playbook affiche `changed=0` pour les deux machines.
- [ ] `ssh -i ~/.ssh/padel365 <prenom>@$(tofu -chdir=../infra output -json ips | jq -r '.[0]') "id; docker --version"` montre votre compte, créé par Ansible, dans les groupes `sudo` et `docker`.
- [ ] `tofu destroy` a supprimé toutes les ressources, et `tofu state list` n'affiche plus rien.
