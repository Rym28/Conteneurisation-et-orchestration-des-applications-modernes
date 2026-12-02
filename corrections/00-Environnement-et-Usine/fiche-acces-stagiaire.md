# Fiche d'accès à l'usine (modèle à distribuer)

> Une fiche par stagiaire. Ne complétez pas ce modèle dans le dépôt : copiez-le ailleurs. **Aucun mot de passe ici** ; remettez-les séparément à chaque stagiaire.

**Stagiaire :** ………………  **Identifiant (commun aux trois services) :** ………………  **Binôme :** ………………

| Service | Adresse | Variable de l'Atelier 00 |
| :--- | :--- | :--- |
| GitLab | `https://gitlab.<ip>.sslip.io` | `GITLAB_URL` |
| Registre d'images | `registry.<ip>.sslip.io` (sans `https://`) | `REGISTRE` |
| Jenkins | `https://jenkins.<ip>.sslip.io` | `JENKINS_URL` |
| SonarQube | `https://sonar.<ip>.sslip.io` | `SONAR_URL` |

Adresses : `tofu output urls`. Dépôts : `padel365/padel365` et `padel365/gitops` (Atelier 06).

## Pour le formateur : d'où viennent les mots de passe

| Service | Source |
| :--- | :--- |
| GitLab | `comptes-gitlab.csv`, écrit par `preparer-gitlab.sh` (à supprimer après distribution) |
| Jenkins | `tofu output -json comptes_jenkins` |
| SonarQube | Comptes créés à la main, plus le jeton d'analyse de l'Atelier 07 |

Utilisez la **même liste d'identifiants** dans `stagiaires.txt`, dans la variable `stagiaires` et dans SonarQube.
