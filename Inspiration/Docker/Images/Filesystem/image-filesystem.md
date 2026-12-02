# Analyse du contenu d'une image

## Enoncé

1. Télécharger l'image *mongo:3.6* en local

2. Quelles sont les différentes étapes de constructions de l’image

Comparez ces étapes avec le contenu du [Dockerfile](https://github.com/docker-library/mongo/blob/cac8a53d000f9e9f537438b976b719ad1b5bad3c/3.6/Dockerfile) utilsé pour builder cette image.

3. Inspectez l’image

4. En utilisant la notation Go template, listez les ports exposés


**Hints**
Utilisez la commande `docker image inspect --format '{{ json .ContainerConfig.ExposedPorts }}' nomImage`

5. Exportez l’image *mongo:3.6* dans un tar

**Hints**
Utilisez la commande `docker save -o <fichier.tar> nomImage`

- Extrayez le contenu de cette archive avec la commande *tar -xvf*, qu’observez-vous ?

**Hints**
Utilisez la commande `tar -xvf nomImage.tar` pour ouvrir l'archive et de voir son contenu.

- Extrayez le contenu d'une des layers, qu’observez-vous ?

**Hints**
Utilisez la commande `tar -xvf <layer>` pour extraire le contenu de l'une de ces layers.


6. Supprimez l’image *mongo:3.6*
