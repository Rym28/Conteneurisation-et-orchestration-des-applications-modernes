# Multistage build

## Dockerfile **traditionel**

Afin de créer une image pour cette application, créez tout d'abord le fichier Dockerfile **dockerfile-T** avec le contenu suivant (placez ce fichier dans le même répertoire que *http.go*):

```
FROM golang:1.17
WORKDIR /go/src/app
COPY http.go .
RUN go mod init
RUN CGO_ENABLED=0 GOOS=linux go build -o http .
CMD ["./http"]
```

Utilisez l'option -f .\dockerfile-T pour spécifier un fichier lors de build.

```
docker image build -f .\dockerfile-T -t whoami:1.0 .
```

Listez les images présentes et notez la taille de l'image *whoami:1.0*

```
docker image ls whoami
```

Vous devirez obtenir le résultat suivant:

```
REPOSITORY   TAG       IMAGE ID       CREATED         SIZE
whoami       1.0       16795cf36deb   2 seconds ago   962MB
```

L'image obtenue a une taille très conséquente car elle contient l'ensemble de la toolchain du langage Go. Or, une fois que le binaire a été compilé, nous n'avons plus besoin du compilateur dans l'image finale.


## Dockerfile utilisant un build multi-stage

Remplacer le contenu du fichier Dockerfile avec les instructions suivantes:

```
FROM golang:1.17 as build
WORKDIR /go/src/app
COPY http.go .
RUN go mod init
RUN CGO_ENABLED=0 GOOS=linux go build -o http .

FROM scratch
COPY --from=build /go/src/app .
CMD ["./http"]
```


Buildez l'image dans sa version 2 avec la commande suivante.

```
docker image build -t whoami:2.0 .
```

Listez les images et observez la différence de taille entre celles-ci:

```
docker image ls whoami
```

Vous devriez obtenir le résultat suivant:
```
REPOSITORY   TAG       IMAGE ID       CREATED         SIZE
whoami       2.0       0a97315aeaaa   6 seconds ago   6.07MB
whoami       1.0       16795cf36deb   2 minutes ago   962MB
```

Lancez un container basé sur l'image *whoami:2.0*

```
docker container run -p 8080:8080 whoami:2.0
```

A l'aide de la commande curl, envoyez une requête GET sur le endpoint exposé. Vous devriez avoir, en retour, l'identifiant du container qui a traité la requète.

```
curl localhost:8080/whoami
```
![img.png](images/img.png)
Pour cette simple application, le multistage build a permit de supprimer les binaires et librairies dont la présence est inutile dans l'image finale. L'exemple d'une application écrite en **go** est extrème, mais le multistage build fait partie des bonnes pratiques à adopter pour de nombreux languages de développement.
