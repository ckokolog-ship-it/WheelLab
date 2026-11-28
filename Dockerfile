# WheelLab in one image: the web app (Vite) built and served by the server itself (--web), the API on 8200.
# Used by k3s/ship.sh (k3s/README.md); also: docker build -t wheellab . && docker run -p 8200:8200 wheellab
FROM node:22-alpine AS web
WORKDIR /src
COPY web/package.json web/package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY web/ ./
RUN npm run build

FROM maven:3.9.11-eclipse-temurin-17 AS server
WORKDIR /src
COPY server/pom.xml .
RUN mvn -q -B dependency:go-offline
COPY server/src ./src
RUN mvn -q -B -DskipTests package

FROM eclipse-temurin:17-jre-noble
ENV LANG=C.UTF-8
RUN useradd --system --uid 10002 wheellab
COPY --from=server /src/target/wheellab-server.jar /app/wheellab-server.jar
COPY --from=web /src/dist /app/web
USER wheellab
EXPOSE 8200
CMD ["java", "-XX:MaxRAMPercentage=75", "-jar", "/app/wheellab-server.jar", "--web", "/app/web"]
