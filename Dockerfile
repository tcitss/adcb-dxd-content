# Use Eclipse Temurin OpenJDK 21 JRE Alpine 3.21 base image
FROM eclipse-temurin:21-jre-alpine-3.21

# Create a folder for the image
RUN mkdir /sdl-cis-service && chmod 755 /sdl-cis-service

# Copy the standalone service resources to the service folder
COPY standalone/. /sdl-cis-service

# Each command creates a new layer
RUN \
chmod +x /sdl-cis-service/bin/start.sh && \
apk update && apk add --no-cache jq bash
RUN uname -a


# Define a working directory
WORKDIR /sdl-cis-service
#echo "Updating Secrets" && /bin/bash -C '/sdl-cis-service/bin/secrets.sh' && \
CMD echo "Waiting for Session driven content Service to be up and running" && \
   # while [ "$(curl --write-out  %{http-code} --silent --output /dev/null ${tokenurl})" -ne "200" ]; do sleep 1; done && \
    echo "Waiting for content Service to be up and running" && \
    echo "Session driven content Service is up and running" && /bin/bash -C '/sdl-cis-service/bin/start.sh' --auto-register

EXPOSE 8081

