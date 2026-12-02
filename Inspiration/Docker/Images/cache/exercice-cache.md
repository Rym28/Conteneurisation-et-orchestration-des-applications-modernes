# Prise en compte du cache

## Enoncé

1. Modifiez le code du serveur pong de l’exercice Docker (pin/pong). Vous pouvez par exemple ajouter une instruction qui loggue une chaine de caractère.

**Hints**

Ajoutez l'instruction `console.log("pong");`

2. Construisez une nouvelle image en la taguant *pong:1.1*

3. Qu’observez-vous dans la sortie de la commande de build ?

4. Modifiez le *Dockerfile* pour faire en sorte que les dépendances ne soient pas rebuildées si un changement est effectué dans le code. Créez l'image *pong:1.2* à partir de ce nouveau *Dockerfile*.

**Hints**

L'approche  ici est la suivante:
- copie du fichier *package.json* qui contient les dépendances
- build des dépendances
- copie du code source

5. Modifiez une nouvelle fois le code de l'application et créez l'image *pong:1.3*. Observez la prise en compte du cache.
