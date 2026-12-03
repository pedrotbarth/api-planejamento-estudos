FROM eclipse-temurin:21-jdk AS build
WORKDIR /app
COPY .mvn .mvn
COPY mvnw pom.xml ./
RUN chmod +x mvnw && ./mvnw -q dependency:go-offline
COPY src src
RUN ./mvnw -q -DskipTests package

FROM eclipse-temurin:21-jre
WORKDIR /app
COPY --from=build /app/target/*.jar app.jar

# No plano gratuito do Render (0,1 CPU) a API levava mais de 2 minutos para subir; o CDS reduz para uns 40s.
# O treino roda sem banco, então desliga o que precisaria de conexão.
RUN java -Djarmode=tools -jar app.jar extract --destination app && rm app.jar \
    && java -XX:ArchiveClassesAtExit=app/app.jsa -Dspring.context.exit=onRefresh \
       -Dspring.sql.init.mode=never -Dspring.jpa.hibernate.ddl-auto=none \
       -Dspring.jpa.database-platform=org.hibernate.dialect.PostgreSQLDialect \
       -Dspring.jpa.properties.hibernate.boot.allow_jdbc_metadata_access=false \
       -jar app/app.jar

EXPOSE 8081
ENTRYPOINT ["java", "-XX:SharedArchiveFile=app/app.jsa", "-XX:TieredStopAtLevel=1", "-XX:MaxRAMPercentage=75", "-jar", "app/app.jar"]
