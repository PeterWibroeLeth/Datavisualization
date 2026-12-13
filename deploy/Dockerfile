# Shiny dashboard image: R + Shiny Server + the app.
# Build from the repo root:  docker build -f deploy/Dockerfile -t wildlife-dashboard .
FROM rocker/shiny:4.5

# System library the pre-built 'fs' R package needs (bslib -> sass -> fs).
# Without it the app fails at startup with "libuv.so.1: cannot open shared object file".
RUN apt-get update \
 && apt-get install -y --no-install-recommends libuv1 \
 && rm -rf /var/lib/apt/lists/*

# R packages the app uses (shiny itself ships with the image).
# rocker images install pre-built Linux binaries, so this takes ~1-2 minutes.
RUN install2.r --error --skipinstalled \
      bslib bsicons dplyr tidyr readr echarts4r leaflet htmltools r2d3 \
 && rm -rf /tmp/downloaded_packages

# Replace the sample apps with ours: app.R at the root = the app is served at "/"
RUN rm -rf /srv/shiny-server/*
COPY deploy/shiny-server.conf /etc/shiny-server/shiny-server.conf
COPY dashboard/ /srv/shiny-server/
RUN chown -R shiny:shiny /srv/shiny-server

EXPOSE 3838
