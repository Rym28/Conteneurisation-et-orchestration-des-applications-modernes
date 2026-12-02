# Corrigé formateur — Atelier 05 : Infrastructure as Code avec OpenTofu et Ansible

> Confidentiel : à diffuser uniquement en fin d'atelier. Chapitre 6 du programme MG7080, objectif 5. Durée : 45 min.

## Déroulé minuté

| Durée | Séquence |
| :--- | :--- |
| 3 min | Étape 0 : `ssh bootstrap`, clone, branche de départ |
| 10 min | Exercice 1 : lecture du code, `data`, `aws_instance` (3 références à trouver), outputs, `tofu fmt` |
| 15 min | Exercice 2 : variables, état local, `init` / `validate` / `plan` / `apply` (1 à 2 min), idempotence, étiquettes |
| 12 min | Exercice 3 : inventaire, `ping`, playbook (2 à 3 min), relance, `--check --diff` |
| 5 min | Exercice 4 : `destroy` (1 à 2 min) et débrief |

Lancer l'`apply` avant de commenter le plan : la création prend une à deux minutes, à mettre à profit pour les questions.

## Préparation

1. Atelier 00 fait : `bootstrap` démarrée, avec OpenTofu, Ansible et jq installés par `outils-devops.sh`.
2. Créer la branche `pratique-6.1-depart` à partir de `main` (qui doit contenir `infra/formation.tfvars` et le `.gitattributes`) :
   * dans `infra/main.tf`, supprimer le bloc `data "aws_ami" "ubuntu"` (et ses deux lignes de commentaire) et tout le bloc `resource "aws_instance" "node"` ;
   * remplacer le contenu de `infra/outputs.tf` par la seule ligne `# Sorties de la configuration : à compléter (pratique 6.1)` ;
   * committer : `chore: préparer la pratique 6.1`, pousser, protéger la branche.
3. Le GitLab de l'usine doit être joignable **depuis AWS** (clone sur `bootstrap`).

## Code attendu

Les trois références de l'étape 3 de l'exercice 1 :

```hcl
  subnet_id              = module.reseau.subnet_id
  vpc_security_group_ids = [module.reseau.security_group_id]
  key_name               = aws_key_pair.formation.key_name
```

Avec le `data`, l'`aws_instance` et les outputs de l'énoncé, le résultat est identique à `main`, aux commentaires près (vérifié avec `git diff origin/main -- infra/`).

## Résultats observés (test réel, AWS Academy, `us-east-1`, OpenTofu 1.13.11, ansible-core 2.16.3)

| Commande | Résultat |
| :--- | :--- |
| `tofu plan -var-file=formation.tfvars -out=plan.tfplan` | `Plan: 9 to add, 0 to change, 0 to destroy.` |
| `tofu apply plan.tfplan` | `Apply complete! Resources: 9 added, 0 changed, 0 destroyed.` (environ 1 min) |
| second `tofu plan` | `No changes. Your infrastructure matches the configuration.` |
| `tofu plan … -var nb_nodes=3` | seul `aws_instance.node[2]` est créé : `Plan: 1 to add` |
| `jq -c 'keys' terraform.tfstate` | `["encrypted_data","encryption_version","lineage","meta","serial"]` |
| étiquettes | `CC-1042`, `dev`, `opentofu` sur `padel365-dev-1` et `-2` |
| playbook, 1re exécution | `ok=10 changed=9` par machine (le handler SSH compte dans les `ok`) |
| playbook, 2e exécution | `ok=9 changed=0` |
| `--check --diff` avec `fuseau=UTC` | `changed=1` (tâche « Fuseau horaire », diff `Europe/Paris` → `UTC`) |
| `tofu destroy` | `Destroy complete! Resources: 9 destroyed.` |

Un avertissement Ansible peut apparaître à la première exécution : `Module remote_tmp /root/.ansible/tmp did not exist and was created…`. Il est sans conséquence.

## Réponses attendues

**Exercice 1, étape 1**
1. Le provider `hashicorp/aws`, version `~> 5.0`, fixée dans `versions.tf` (`required_providers`).
2. Dans le bloc `provider "aws"`, sous `default_tags` : elles s'appliquent à **toutes** les ressources AWS créées par ce provider.
3. `env`, `cle_ssh_publique`, `cidr_admin`, `passphrase_etat` : fournies par `formation.tfvars` (`env`) et par les variables `TF_VAR_…` (les trois autres).

**Exercice 1, étape 5**
1. L'image existe déjà, publiée par Canonical : OpenTofu la **lit** (`data`), il ne la crée ni ne la détruit.
2. Deux instances : `padel365-dev-1` et `padel365-dev-2` (`count.index` commence à 0, d'où le `+ 1`).
3. L'expression « splat » : la liste des `public_ip` de toutes les instances du `count`.

**Exercice 2, étape 4**
1. 9 ressources : 6 du module `reseau` (VPC, sous-réseau, passerelle Internet, table de routage, association, groupe de sécurité), la paire de clés, 2 instances. Les blocs `data` ne sont pas comptés.
2. `ami` est connu (le `data` est lu pendant le plan) ; `public_ip` affiche `(known after apply)` : AWS ne l'attribue qu'à la création.
3. Non : un plan ne modifie rien.

**Exercice 2, étape 6**
1. OpenTofu compare le code à l'**état** (et rafraîchit l'état depuis AWS) : tout correspond, il n'y a aucun écart à combler.
2. Une seule (`aws_instance.node[2]`) ; les deux machines existantes ne sont pas touchées.
3. Par l'état (`tofu state list`), qui associe chaque bloc du code à l'identifiant AWS réel. On le chiffre car il contient tous les attributs des ressources, dont des valeurs sensibles (adresses, identifiants, parfois des secrets en clair).

**Exercice 2, étape 7**
1. Des `default_tags` du provider.
2. À activer ces étiquettes comme « cost allocation tags » et ventiler la facture par projet, environnement et centre de coût.

**Exercice 3, étape 4**
1. `changed=9` puis `changed=0` : la seconde fois, chaque tâche constate que l'état voulu est déjà atteint (idempotence).
2. « Fuseau horaire » ; non : `--check` simule sans rien appliquer.
3. Voir exactement ce qui changerait, sur quelles machines, avant de le faire : une forme de revue avant mise en production.
4. Seulement quand une tâche qui le notifie (`notify`) a réellement changé quelque chose (lignes de `sshd_config`), et une seule fois en fin de play : un redémarrage inutile de SSH est évité.

**Exercice 4**
1. Il détruit exactement ce que son **état** connaît : `bootstrap` et le cluster n'y figurent pas.

## Points de vigilance

* **Variables perdues** : à chaque nouveau terminal (CloudShell coupé), refaire `cd ~/padel365/infra` et les `export` / `read` de l'étape 1 de l'exercice 2, ainsi que `export ANSIBLE_PRIVATE_KEY_FILE`. Sans la passphrase, OpenTofu ne peut pas lire l'état chiffré.
* **Passphrase oubliée** : l'état devient illisible. Le stagiaire doit supprimer les ressources à la main (console EC2, VPC `padel365-dev`) ; d'où l'insistance à la noter.
* **`ssh-keygen` relancé** : il demande s'il faut écraser la clé ; répondre `n` si les machines existent déjà.
* **Ressources oubliées** : vérifier en fin d'atelier, dans le Learner Lab de chaque stagiaire, `aws ec2 describe-instances --filters Name=tag:projet,Values=padel365` ; le budget AWS Academy est de 50 $ pour toute la formation.
* **Limites du Learner Lab** : `t3.large` maximum (`t3.xlarge` refusé, vérifié) ; l'atelier utilise `t3.small`.
* **Non testé** : le clone depuis le GitLab de l'usine sur une vraie `bootstrap` (le test a utilisé un `bootstrap` simulé en conteneur, avec les identifiants du Learner Lab au lieu du rôle `LabInstanceProfile`).
