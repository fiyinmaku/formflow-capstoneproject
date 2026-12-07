FROM node:20-alpine

WORKDIR /app

# Install dependencies first so Docker can cache this layer
COPY package.json ./
RUN npm install --omit=dev

COPY server.js ./

# Version is passed in at build time. No secrets here.
ARG GIT_SHA=unknown
ENV GIT_SHA=$GIT_SHA

EXPOSE 3000

# Run as the non-root user that ships with the node image
USER node

CMD ["node", "server.js"]
