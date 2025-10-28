# Multi-stage build for fullstack application

# Stage 1: Build Frontend
FROM node:20-alpine AS frontend-build
WORKDIR /app

# Copy package files
COPY frontend/package*.json ./

# Install dependencies
RUN npm ci

# Copy source code
COPY frontend/ .

# Fix permissions for node_modules binaries
RUN chmod -R +x node_modules/.bin

# Build application
RUN npm run build

# Stage 2: Build Backend
FROM gradle:8.5-jdk21 AS backend-build
WORKDIR /app

# Copy gradle wrapper files
COPY backend/gradle ./gradle
COPY backend/gradlew backend/gradlew.bat backend/build.gradle backend/settings.gradle ./

# Copy source code
COPY backend/src ./src

# Build application
RUN ./gradlew clean build --no-daemon -x test

# Stage 3: Production Runtime with Nginx + Spring Boot
FROM eclipse-temurin:21-jre-jammy
WORKDIR /app

# Install nginx and curl
RUN apt-get update && \
    apt-get install -y nginx curl && \
    rm -rf /var/lib/apt/lists/*

# Copy backend JAR
COPY --from=backend-build /app/build/libs/*.jar app.jar

# Copy .env file
COPY .env .env

# Copy frontend build to nginx html directory
COPY --from=frontend-build /app/dist /usr/share/nginx/html

# Copy nginx configuration for proxying
COPY nginx.conf /etc/nginx/sites-available/default

# Expose ports
EXPOSE 8080 3000

# Start both nginx and spring boot
CMD service nginx start && java -jar app.jar
