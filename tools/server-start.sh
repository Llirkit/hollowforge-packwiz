#!/bin/sh
set -eu
cd -- "$(dirname -- "$0")"
JAVA=/usr/lib/jvm/java-21-openjdk-amd64/bin/java
"$JAVA" -jar ./packwiz-installer-bootstrap.jar -g -s server https://raw.githubusercontent.com/Llirkit/hollowforge-packwiz/refs/heads/main/pack.toml
exec "$JAVA" @user_jvm_args.txt @libraries/net/neoforged/neoforge/21.1.267/unix_args.txt nogui
