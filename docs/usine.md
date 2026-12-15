# L'usine logicielle de la session

L'usine est **partagée** par tout le groupe : un seul GitLab, un seul registre d'images, un seul Jenkins, un seul SonarQube. Votre cluster Kubernetes, lui, est dans **votre** compte AWS Academy (Atelier 00).

## Les adresses

| Service | Adresse | Sert à |
| :--- | :--- | :--- |
| GitLab | <https://gitlab.44-221-116-169.sslip.io> | Dépôt `padel365/padel365`, merge requests, CI (Ateliers 00, 01 et 05) |
| Registre d'images | `registry.44-221-116-169.sslip.io` | Images `api` et `web` de Padel365 (Ateliers 03, 05 à 09) |
| Jenkins | <https://jenkins.18-235-223-133.sslip.io> | La même CI avec Jenkins (Atelier 05, partie 2, facultative) |
| SonarQube | <https://sonar.18-235-223-133.sslip.io> | Analyse de qualité du code : démonstration du formateur |

GitLab, Jenkins et SonarQube s'ouvrent dans le navigateur de votre poste. Le registre ne s'ouvre pas dans un navigateur : il sert aux commandes `docker` et à Helm.

Sur `bootstrap`, ces adresses sont déjà chargées dans des variables :

```bash
# Affiche les adresses de l'usine
echo $GITLAB_URL $REGISTRE $JENKINS_URL $SONAR_URL
```

## Vos comptes

| Ce qu'il vous faut | Où le trouver |
| :--- | :--- |
| Votre identifiant | Votre prénom, en minuscules et sans accent : le même sur GitLab et Jenkins |
| Vos deux mots de passe (GitLab, Jenkins) | Remis par le formateur en message privé |
| Votre jeton d'accès GitLab (pour `git` et le registre) | Créé par vous-même, Atelier 00 |

Vos mots de passe ne sont **jamais** publiés sur ce site, ni dans le dépôt de la formation.

!!! warning "Vos mots de passe restent privés"
    Ne les collez ni dans un canal commun, ni dans un fichier du dépôt, ni dans un `Jenkinsfile`. Mot de passe perdu : demandez au formateur de le réinitialiser.

## L'usine ne répond pas ?

| Symptôme | Que faire |
| :--- | :--- |
| Le navigateur ne trouve pas l'adresse, ou affiche une erreur `502` | L'usine démarre ou redémarre (environ 5 minutes) : prévenez le formateur, puis réessayez |
| `401` ou « mot de passe incorrect » | Vérifiez que vous utilisez le mot de passe **de ce service** : GitLab et Jenkins ont des mots de passe différents |
| `docker login` refusé sur le registre | Utilisez votre **jeton** GitLab, pas votre mot de passe |
