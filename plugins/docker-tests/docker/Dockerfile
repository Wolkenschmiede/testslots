# Testcontainer: Linux + virtueller Bildschirm (Xvfb) + Playwright in der Version des Projekts.
# Wird von scripts/run.sh automatisch gebaut, sobald ein Projekt eine noch nicht gebaute Version braucht.
ARG PW=1.56.1
FROM mcr.microsoft.com/playwright:v${PW}-noble

# Werkzeuge für native Node-Module und git (Build-Stempel u. ä.); dbus-x11 für einen Session-Bus
RUN apt-get update \
 && apt-get install -y --no-install-recommends build-essential python3 git xauth dbus-x11 \
 && rm -rf /var/lib/apt/lists/* \
 && git config --system --add safe.directory '*'

ENV ELECTRON_DISABLE_SANDBOX=1
