# Utilisation de l'image Node.js 16 Alpine comme base
FROM node:16-alpine

# Définition du répertoire de travail dans le conteneur
WORKDIR /app

COPY package.json .

# Installation des dépendances définies dans package.json
RUN npm install

# Copie des fichiers source dans le conteneur
COPY . .

# Exposition du port 80 pour accéder à l'application
EXPOSE 80

# Commande à exécuter pour démarrer l'application
CMD ["npm", "start"]
