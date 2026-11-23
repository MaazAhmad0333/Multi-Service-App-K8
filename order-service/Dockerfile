FROM maven:3.9.12-eclipse-temurin-21-alpine AS builder

WORKDIR /app

COPY pom.xml ./
RUN mvn dependency:go-offline

COPY src ./src
RUN mvn clean package -DskipTests

# Build a small Java runtime containing only modules this service needs.
RUN jlink \
    --add-modules java.base,java.desktop,java.instrument,java.logging,java.management,java.naming,java.net.http,java.sql,java.security.jgss,jdk.crypto.ec,jdk.unsupported \
    --strip-debug \
    --no-man-pages \
    --no-header-files \
    --compress=zip-6 \
    --output /opt/jre

FROM alpine:3.22

RUN apk add --no-cache libstdc++ \
    && addgroup -S app \
    && adduser -S app -G app

WORKDIR /app

COPY --from=builder /opt/jre /opt/jre
COPY --from=builder /app/target/order-service.jar /app/app.jar
COPY --from=builder /app/target/classes/ /app/healthcheck/

ENV PORT=8082

USER app

HEALTHCHECK --interval=10s --timeout=5s --start-period=10s --retries=3 \
  CMD ["/opt/jre/bin/java", "-cp", "/app/healthcheck", "com.shoplite.orders.HealthCheck"]

ENTRYPOINT ["/opt/jre/bin/java", "-jar", "app.jar"]
