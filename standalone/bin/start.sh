#!/usr/bin/env bash
#
# Starts a Tridion Content Delivery service.
# Example
#   start.sh
#

BASEDIR=$(dirname "$0")
cd "$BASEDIR/.." || exit

# Determine whether service is already running
PID_FILE="tridion-service-container.pid"
if [ -f $PID_FILE ]; then
    if ps -p "$(cat $PID_FILE)" >/dev/null; then
        echo "The service already started."
        echo "To start service again, run stop.sh first."
        exit 0
    fi
fi

# Gets property from properties file
function prop {
    grep "${1}" "config/application.properties" | cut -d'=' -f2-
}

# Determine JVM options
read -ra JVM_OPTIONS <<< "$(prop 'install.jvmargs')"
JVM_OPTIONS+=("-Xms$(prop 'install.minHeap')" "-Xmx$(prop 'install.maxHeap')")

# Determine command line arguments
ADDITIONAL_ARGS=("")
for ARG in $@; do
    if [[ $ARG =~ -D.+ ]] || [[ $ARG =~ -X.+ ]]; then
        JVM_OPTIONS+=("$ARG")
    else
        ADDITIONAL_ARGS+=("$ARG")
    fi
done

# Determine extension arguments from environment variable
if [ -n "$EXTENSIONS" ] && [ "$EXTENSIONS" != "none" ]; then
    for EXTENSION in $EXTENSIONS; do
        ADDITIONAL_ARGS+=("--extension=$EXTENSION")
    done
fi

# Determine classpath
CLASS_PATH="config:lib:lib/*"
while IFS= read -r -d '' folder; do
    CLASS_PATH="$CLASS_PATH:$folder:$folder/*"
done < <(find custom -type d -print0)

echo "Starting service on host $(hostname)"

CLASS_NAME="com.sdl.delivery.service.ServiceContainer"
if [ -d "/sdl-cis-service" ]; then
    exec java -cp "$CLASS_PATH" "${JVM_OPTIONS[@]}" $JVM_ARGS $CLASS_NAME "${ADDITIONAL_ARGS[@]}"
else
    java -cp "$CLASS_PATH" "${JVM_OPTIONS[@]}" $JVM_ARGS $CLASS_NAME "${ADDITIONAL_ARGS[@]}"  &
    echo $! >$PID_FILE
fi
