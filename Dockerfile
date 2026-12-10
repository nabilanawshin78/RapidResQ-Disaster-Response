# RapidResQ — multi-stage image
# Stage 1: build the jar. Stage 2: small runtime with a JRE only.

# ---------- build ----------
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build

# Copy the POM first so dependency download is cached in its own layer.
COPY pom.xml .
RUN mvn -B -q dependency:go-offline

COPY src ./src
RUN mvn -B -q -DskipTests package

# ---------- runtime ----------
FROM eclipse-temurin:21-jre
WORKDIR /app

# Run as a non-root user.
RUN groupadd --system rrq && useradd --system --gid rrq rrq
COPY --from=build /build/target/disaster-response-system-1.0.0.jar /app/app.jar
RUN chown -R rrq:rrq /app
USER rrq

# The app needs PostgreSQL. Set RRQ_DB_URL to a host reachable from the container,
# for example jdbc:postgresql://db:5432/rapidresq. 127.0.0.1 is the container itself.
ENV RRQ_DEMO_TOKENS="false" \
    SERVER_PORT=8080

EXPOSE 8080

# Spring Boot binds the SERVER_PORT environment variable to server.port.
# Tomcat gets SIGTERM; Docker grace period should be 30s or more for a clean stop.
ENTRYPOINT ["java", "-jar", "/app/app.jar"]
