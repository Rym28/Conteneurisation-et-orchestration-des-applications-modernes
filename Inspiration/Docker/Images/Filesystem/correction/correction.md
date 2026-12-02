# Analyse du contenu d'une image

## Correction

1. La commande suivante permet de téléchargez l’image *mongo:3.6* en local

```
docker image pull mongo:3.6
```

2. Les étapes de constructions de l'image peuvent être visualisées avec la sous-commande *history*:

```
docker image history mongo:3.6
```

Vous obtiendrez un résultat proche de celui ci-dessous:

```
IMAGE          CREATED       CREATED BY                                      SIZE      COMMENT
2f21415cb85f   3 years ago   /bin/sh -c #(nop)  CMD ["mongod"]               0B
<missing>      3 years ago   /bin/sh -c #(nop)  EXPOSE 27017                 0B
<missing>      3 years ago   /bin/sh -c #(nop)  ENTRYPOINT ["docker-entry…   0B
<missing>      3 years ago   /bin/sh -c #(nop) COPY file:1dd28550b0c6cd4b…   12.6kB
<missing>      3 years ago   /bin/sh -c #(nop)  VOLUME [/data/db /data/co…   0B
<missing>      3 years ago   /bin/sh -c mkdir -p /data/db /data/configdb …   0B
<missing>      3 years ago   /bin/sh -c set -x  && export DEBIAN_FRONTEND…   308MB
<missing>      3 years ago   /bin/sh -c groupadd -r mongodb && useradd -r…   330kB
<missing>      3 years ago   /bin/sh -c #(nop)  CMD ["/bin/bash"]            0B
<missing>      3 years ago   /bin/sh -c mkdir -p /run/systemd && echo 'do…   7B
<missing>      3 years ago   /bin/sh -c rm -rf /var/lib/apt/lists/*          0B
<missing>      3 years ago   /bin/sh -c set -xe   && echo '#!/bin/sh' > /…   745B
<missing>      3 years ago   /bin/sh -c #(nop) ADD file:34f9c325bb2e6ad9f…   134MB
```

Si l'on regarde le Dockerfile utilisé pour la création de l'image (https://github.com/docker-library/mongo/blob/cac8a53d000f9e9f537438b976b719ad1b5bad3c/3.6/Dockerfile), on peut voir que chaque entrée de la commande précédente correspond à une instruction du Dockerfile.

3. La commande suivante permet d'obtenir l'ensemble des informations de l'image

```
docker image inspect mongo:3.6
```

Cette commande donne énormément d'information, il est souvent utile d'utiliser les Go templates pour extraire seulement l'information dont on a besoin.

4. En utilisant la notation Go template, la liste des ports exposés peut être obtenue avec la commande suivante

```
docker image inspect --format '{{ json .ContainerConfig.ExposedPorts }}' mongo:3.6
```

5. Une image peut être exportée dans un fichier tar, la commande suivante permet de créer le fichier d'archive *mongo-3.6.tar* à partir de l'image *mongo:3.6*

```
docker save -o mongo-3.6.tar mongo:3.6
```

La commande suivante permet d'ouvrir cette archive et de voir son contenu

```
tar -xvf mongo-3.6.tar
x 1b6e2761f2fd50e574e581028423bb90cfd85ce547dd37897797329a8cbcf47c/
x 1b6e2761f2fd50e574e581028423bb90cfd85ce547dd37897797329a8cbcf47c/VERSION
x 1b6e2761f2fd50e574e581028423bb90cfd85ce547dd37897797329a8cbcf47c/json
x 1b6e2761f2fd50e574e581028423bb90cfd85ce547dd37897797329a8cbcf47c/layer.tar
x 2f21415cb85f27d2069174ca001af3c0ebb95a5b3c3520bf59af30395481deb0.json
x 3af00db5a8138bb206201d5c27c86af56982476295ebd1cb2ef0a9ad8ca3b261/
x 3af00db5a8138bb206201d5c27c86af56982476295ebd1cb2ef0a9ad8ca3b261/VERSION
x 3af00db5a8138bb206201d5c27c86af56982476295ebd1cb2ef0a9ad8ca3b261/json
x 3af00db5a8138bb206201d5c27c86af56982476295ebd1cb2ef0a9ad8ca3b261/layer.tar
x 4096df35ec122c088f538fbecd6287b03b7a307a01f850e30cd983c38e629fcb/
x 4096df35ec122c088f538fbecd6287b03b7a307a01f850e30cd983c38e629fcb/VERSION
x 4096df35ec122c088f538fbecd6287b03b7a307a01f850e30cd983c38e629fcb/json
x 4096df35ec122c088f538fbecd6287b03b7a307a01f850e30cd983c38e629fcb/layer.tar
x 470d7295b4e62d2367b7f516f2aa65462b15fff18f7303251a5274937c8c9635/
x 470d7295b4e62d2367b7f516f2aa65462b15fff18f7303251a5274937c8c9635/VERSION
x 470d7295b4e62d2367b7f516f2aa65462b15fff18f7303251a5274937c8c9635/json
x 470d7295b4e62d2367b7f516f2aa65462b15fff18f7303251a5274937c8c9635/layer.tar
x 5dd38fc076b2a4cec90e00fb956ce2752e1cb9f472fdc076641aedd74efef6c9/
x 5dd38fc076b2a4cec90e00fb956ce2752e1cb9f472fdc076641aedd74efef6c9/VERSION
x 5dd38fc076b2a4cec90e00fb956ce2752e1cb9f472fdc076641aedd74efef6c9/json
x 5dd38fc076b2a4cec90e00fb956ce2752e1cb9f472fdc076641aedd74efef6c9/layer.tar
x 804da033331bccb140da4712f363c525165bbf719f9a342b5478f54286ca9f39/
x 804da033331bccb140da4712f363c525165bbf719f9a342b5478f54286ca9f39/VERSION
x 804da033331bccb140da4712f363c525165bbf719f9a342b5478f54286ca9f39/json
x 804da033331bccb140da4712f363c525165bbf719f9a342b5478f54286ca9f39/layer.tar
x 90f7285e4b9efb46c53c16525cfc7d5fde6d6c7a3cfbbf2ed031317cf9e950b6/
x 90f7285e4b9efb46c53c16525cfc7d5fde6d6c7a3cfbbf2ed031317cf9e950b6/VERSION
x 90f7285e4b9efb46c53c16525cfc7d5fde6d6c7a3cfbbf2ed031317cf9e950b6/json
x 90f7285e4b9efb46c53c16525cfc7d5fde6d6c7a3cfbbf2ed031317cf9e950b6/layer.tar
x 96f80995d803101e02e483568a70762581ea1dd1ae6798cb1ed18daa2542974d/
x 96f80995d803101e02e483568a70762581ea1dd1ae6798cb1ed18daa2542974d/VERSION
x 96f80995d803101e02e483568a70762581ea1dd1ae6798cb1ed18daa2542974d/json
x 96f80995d803101e02e483568a70762581ea1dd1ae6798cb1ed18daa2542974d/layer.tar
x c1838f2d59c37669c1531963e438b80631d1cd81505ba74b70b16c1d6747fcef/layer.tar
x d572b3ba9a291cc1db0cf042600f5f1b87ddba2cd19d48da54c684fe22219858/
x d572b3ba9a291cc1db0cf042600f5f1b87ddba2cd19d48da54c684fe22219858/VERSION
x d572b3ba9a291cc1db0cf042600f5f1b87ddba2cd19d48da54c684fe22219858/json
x d572b3ba9a291cc1db0cf042600f5f1b87ddba2cd19d48da54c684fe22219858/layer.tar
x e50aaf2abd93117c05389451f622fdddf7ce85185a97113e9a4e98903c353cb4/
x e50aaf2abd93117c05389451f622fdddf7ce85185a97113e9a4e98903c353cb4/VERSION
x e50aaf2abd93117c05389451f622fdddf7ce85185a97113e9a4e98903c353cb4/json
x e50aaf2abd93117c05389451f622fdddf7ce85185a97113e9a4e98903c353cb4/layer.tar
x manifest.json
x repositories

```

On peut remarquer ici que cette archive est un ensemble de layer, pour chacune d'entre elle on a un répertoire contenant:
- une archive (fichier layer.tar)
- un fichier json
- un fichier VERSION

Si l'on extrait le contenu de l'une de ces layers, on obtient un système de fichier. L'ensemble de ces layers, et donc de ces systèmes de fichiers, constitue le système de fichier global de l'image.

Exemple de contenu de l'une des layers de l'image:

```
tar -xvf d572b3ba9a291cc1db0cf042600f5f1b87ddba2cd19d48da54c684fe22219858/layer.tar
x run/
x run/systemd/
x run/systemd/container
```

6. L'image peut être supprimée avec la commande suivante

```
docker image rm mongo:3.6
```
