ARG ALPINE_VERSION=3.25
FROM node:22-alpine${ALPINE_VERSION} AS dependencies

WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

FROM alpine:${ALPINE_VERSION}

# Keep npm and its dependencies in the build stage.
RUN apk add --no-cache ca-certificates libstdc++ \
    && addgroup -g 1000 node \
    && adduser -D -u 1000 -G node node
COPY --from=dependencies /usr/local/bin/node /usr/local/bin/node

WORKDIR /app
COPY --from=dependencies /app/node_modules ./node_modules
COPY package.json index.js config.js ./
COPY lib/ ./lib/

ENV NODE_ENV=production \
    ECOFLOW2MQTT_MQTT_URL=mqtt://localhost \
    ECOFLOW2MQTT_NAME=ecoflow \
    ECOFLOW2MQTT_VERBOSITY=info \
    ECOFLOW2MQTT_STATE_DIR=/data

# credentials belong in the environment, not in the image:
#   docker run -e ECOFLOW2MQTT_EMAIL=... -e ECOFLOW2MQTT_PASSWORD=... -e ECOFLOW2MQTT_SN=... \
#              -e ECOFLOW2MQTT_MQTT_URL=mqtt://broker -v ecoflow:/data ...
# /data keeps the mqtt client id stable across restarts (mount a volume)
RUN mkdir /data && chown node:node /data
VOLUME /data
USER node

ENTRYPOINT ["node", "index.js"]
