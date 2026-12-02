# --- Étape 1 : construction (JDK + Maven) ---
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src
# pom.xml d'abord : les dépendances ne sont retéléchargées que si le pom change
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q package -DskipTests

# --- Étape 2 : exécution (JRE seul, utilisateur non root) ---
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
# UID numérique : Kubernetes peut ainsi vérifier runAsNonRoot
RUN addgroup -S -g 10001 app && adduser -S -u 10001 -G app app
COPY --from=build /src/target/padel365-api.jar app.jar
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s \
  CMD wget -qO- localhost:8080/actuator/health || exit 1
# la JVM respecte la mémoire allouée au conteneur
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]
