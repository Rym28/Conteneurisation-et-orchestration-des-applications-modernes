# Dockerizez un serveur web simple

## Correction

1. Dans cette exemple nous avons choisi Node.js

Le code suivant est le contenu du fichier *pong.js* (code du serveur web)

```
var express = require('express');
var app = express();
app.get('/ping', function(req, res) {
    console.log("received");
    res.setHeader('Content-Type', 'text/plain');
    res.end("PONG");
});
app.listen(80);
```

Le fichier *package.json* contient les dépendances de l'application (dans le cas présent, il s'agit de la librairie *expressjs* utilisée pour la réalisation d'application web dans le monde NodeJs.

```
{
  "name": "pong",
  "version": "0.0.1",
  "main": "pong.js",
  "scripts": {
    "start": "node pong.js"
  },
   "dependencies": {  "express": "^4.14.0" }
}
```

2. Une version du Dockerfile pouvant être utilisé pour créer une image de l'application

```dockerfile
# Utilisation de l'image Node.js 16 Alpine comme base
FROM node:16-alpine

# Définition du répertoire de travail dans le conteneur
WORKDIR /app

# Copie des fichiers source dans le conteneur
COPY . .

# Installation des dépendances définies dans package.json
RUN npm install

# Exposition du port 80 pour accéder à l'application
EXPOSE 80

# Commande à exécuter pour démarrer l'application
CMD ["npm", "start"]

```

3. La commande suivante permet de construire l'image à partir du *Dockerfile* précédent

```
docker image build -t pong:1.0 .
```

4. La commande suivante permet de lancer un container basé sur l'image *pong:1.0* et le rend accessible depuis le port 8080 de la machine hôte.

```
docker container run --name pong -d -p 8080:80 pong:1.0
```

Note: assurez-vous que le port n'est pas déjà pris par un autre container ou une autre application. Si c'est le cas, utilisez par exemple le port 8081 dans la commande ci-dessus.

5. Afin de tester le serveur ping, il suffit d'envoyer une requête GET sur le endpoint /ping et vérifier que l'on a bien PONG en retour

```
curl http://localhost:8080/ping
```
![img.png](images/img.png)

6. Supprimez le container à l'aide de la commande suivante:

```
docker rm -f pong
```
