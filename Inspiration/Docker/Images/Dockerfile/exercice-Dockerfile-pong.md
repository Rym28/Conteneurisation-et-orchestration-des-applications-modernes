## Dockerizez un serveur web simple avec Node.js

### Enoncé

Dans cet exercice, vous allez créer un serveur HTTP simple en Node.js qui expose un endpoint `/ping` sur le port 80 et répond avec le texte "PONG". Ensuite, vous allez Dockerizez cette application en utilisant Docker.

### Étapes à suivre :

1. **Création de la structure du projet**

   Commencez par créer un nouveau répertoire pour votre application. À l'intérieur, créez les fichiers suivants :

   ```
   MyAPP
   ├── Dockerfile
   ├── package.json
   └── pong.js
   ```

2. **Contenu des fichiers**

   **pong.js** : Contient le code du serveur web utilisant Express.js.

```javascript
var express = require('express');
var app = express();
app.get('/ping', function(req, res) {
    console.log("received");
    res.setHeader('Content-Type', 'text/plain');
    res.end("PONG");
});
app.listen(80);
```

   **package.json** : Définit les dépendances de l'application et le script de démarrage.

   ```json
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

2. Dans le même répertoire, créez le fichier Dockerfile qui servira à construire l'image de l'application. Ce fichier devra décrire les actions suivantes

- spécification d'une image de base: **node:16-alpine**
- installation des dépendances de l’application(`npm install`)
- copie du code applicatif
- Spécification d'un répertoire de travail initial (`/app`)
- exposition du port d’écoute de l’application( `80`)
- spécification de la commande à exécuter pour lancer le serveur (`npm start`)

3. Construire l’image en la taguant *pong:1.0*

4. Lancez un container basé sur cette image en publiant le port 80 sur le port 8080 de la machine hôte

5. Tester l'application

6. Supprimez le container


