#!/usr/bin/env bash
# Deployt Befragung + Live-Auswertung auf den Shiny-Server (ssh-Alias "appserver").
#   https://shiny-appserver.org/neurotizismus/       -> Fragebogen
#   https://shiny-appserver.org/neurotizismus-live/  -> Live-Plots
set -euo pipefail
cd "$(dirname "$0")"

ssh appserver 'mkdir -p /tmp/neuro_deploy/neurotizismus /tmp/neuro_deploy/neurotizismus-live'
scp befragung/app.R neuro.R appserver:/tmp/neuro_deploy/neurotizismus/
scp live/app.R neuro.R irt.R appserver:/tmp/neuro_deploy/neurotizismus-live/

ssh appserver 'set -e
  sudo mkdir -p /var/lib/neurotizismus
  sudo chown shiny:shiny /var/lib/neurotizismus
  sudo chmod 750 /var/lib/neurotizismus
  for app in neurotizismus neurotizismus-live; do
    sudo mkdir -p /srv/shiny-server/$app
    sudo cp /tmp/neuro_deploy/$app/* /srv/shiny-server/$app/
    sudo touch /srv/shiny-server/$app/restart.txt
  done
  rm -rf /tmp/neuro_deploy
  ls -l /srv/shiny-server/neurotizismus /srv/shiny-server/neurotizismus-live'
