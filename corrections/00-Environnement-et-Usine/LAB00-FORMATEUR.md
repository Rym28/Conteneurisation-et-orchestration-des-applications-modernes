# Atelier 00 (formateur) : relancer et arrêter l'usine

> Confidentiel. Pour l'installation complète et les mots de passe : [fiche 00](README.md).

## Adresses fixes

| Service | Adresse | Machine | IP fixe (Elastic IP) |
| :--- | :--- | :--- | :--- |
| GitLab | https://gitlab.52-1-185-78.sslip.io | `usine-gitlab` | `52.1.185.78` |
| Registre d'images | `registry.52-1-185-78.sslip.io` | `usine-gitlab` | `52.1.185.78` |
| Jenkins | https://jenkins.52-44-165-100.sslip.io | `usine-ci` | `52.44.165.100` |
| SonarQube | https://sonar.52-44-165-100.sslip.io | `usine-ci` | `52.44.165.100` |

Les IP sont réservées dans votre compte AWS : elles ne changent ni à l'arrêt, ni à la fin de session, ni le lendemain. Elles ne changent que si vous **détruisez** l'usine ou libérez les Elastic IP. Les stagiaires gardent donc le même `usine.env`.

## Étape 1 : Rouvrir la session

1. AWS Academy → **Start Lab**, attendre le voyant **vert**, puis cliquer sur **AWS**.
2. Ouvrir **CloudShell** en région `us-east-1` (N. Virginia), dans le compte **du formateur**.

**Avant** la fin des 4 h, un nouveau clic sur **Start Lab** prolonge la session sans coupure : faites-le à chaque pause.

## Étape 2 : Relancer l'usine

**À faire :** récupérez le script et démarrez l'usine.

**AWS CloudShell**

```bash
# Télécharge le script de pilotage de l'usine
curl -fsSL https://raw.githubusercontent.com/Rym28/devops-mettre-en-oeuvre-une-usine-logicielle-open-source/main/labs/00-Installation-Cluster-CloudShell/scripts/usine.sh -o usine.sh
# Démarre les deux machines et attend que les quatre services répondent
bash usine.sh demarrer
```

Comptez environ 5 minutes : GitLab démarre le dernier. Résultat attendu : `==> Usine prête.` Les dépôts, les images, les comptes et les mots de passe sont conservés ; les conteneurs redémarrent seuls. Si l'usine tourne déjà, la commande ne fait que le vérifier.

## Étape 3 : Vérifier ou arrêter

**À faire :** contrôlez l'usine à tout moment, et arrêtez-la le soir.

**AWS CloudShell**

```bash
# Affiche l'état des machines et des quatre services
bash usine.sh etat
# Arrête les deux machines (données et adresses conservées)
bash usine.sh arreter
```

Arrêtée, l'usine ne coûte plus que ses disques et ses deux IP fixes.

## Étape 4 : Prévenir les stagiaires

Leur environnement s'arrête aussi à la fin de **leur** session : ils suivent « Reprendre le travail » de leur Atelier 00. Démarrez l'usine **avant** eux.

## Dépannage

| Symptôme | Cause et remède |
| :--- | :--- |
| `AWS refuse les identifiants` | Session expirée : **Start Lab**, puis rouvrir CloudShell. |
| `Adresses fixes introuvables` | Mauvais compte AWS, ou usine détruite. |
| `000` sur GitLab et le registre après le délai | GitLab démarre encore : relancer `bash usine.sh etat`. Sinon, console EC2 → `usine-gitlab` → *Reboot instance*. |
| `502` sur Jenkins ou SonarQube | Le conteneur démarre encore : patienter, puis *Reboot instance* sur `usine-ci`. |
| `000` sur Jenkins et SonarQube | Voir que `usine-ci` est `running`, puis *Reboot instance*. |
| SSH refusé | Votre adresse IP a changé : modifier la règle du port 22 du groupe `usine-mg7080` (console EC2), ou refaire l'`apply` avec le nouveau `cidr_admin`. |

## Fin de formation : tout supprimer

**Irréversible** : dépôts, images et comptes sont perdus, et les IP fixes libérées. À lancer là où l'état `terraform.tfstate` se trouve (dossier `usine`), avec le même outil que l'installation (`terraform` ou `tofu`) :

```bash
# Supprime les machines, les IP fixes et le groupe de sécurité
terraform destroy -var cidr_admin=<votre IP>/32 -var 'stagiaires=["lea","hugo"]'
```

## Testé

Le 2 décembre 2026, sur AWS Academy : arrêt puis démarrage des deux machines par ce script (4 min 30), mêmes IP, quatre services de retour en HTTPS. **Non testé** : une vraie expiration des 4 h, et l'exécution depuis CloudShell (script joué sous Git Bash).
