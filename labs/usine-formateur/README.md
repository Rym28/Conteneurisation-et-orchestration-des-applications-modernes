# Usine de la formation (code du formateur)

Code qui crée l'usine partagée de la formation : GitLab et son registre d'images, GitLab Runner, Jenkins et SonarQube, sur 2 machines AWS.

Il n'est utilisé par aucun atelier. Il sert à recréer la même usine après la formation, dans votre propre compte AWS.

Mode d'emploi pas à pas : page « Reproduire l'usine » du site de la formation (`docs/usine-reproduire.md`).

* `terraform/` : les 2 machines, leurs adresses IP fixes et leur groupe de sécurité ; au premier démarrage, chaque machine lance ses services (`gitlab/compose.yaml`, `ci/compose.yaml`).
* `scripts/preparer-gitlab.sh` : projet `padel365/padel365`, comptes, dépôt poussé, branches protégées.
* `scripts/preparer-jetons.sh`, `scripts/configurer-ci.sh`, `scripts/publier-images.sh` : facultatifs, pour Jenkins et SonarQube.
* Démarrage, arrêt et GitLab Runner : `../00-Installation-Cluster-CloudShell/scripts/usine.sh`.

Aucun mot de passe n'est écrit ici : Terraform les génère et les garde dans `terraform.tfstate`, à ne jamais versionner.
