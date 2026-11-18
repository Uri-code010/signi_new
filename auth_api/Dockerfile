FROM node:22-alpine

WORKDIR /app

COPY package.json ./
ARG NPM_REGISTRY=https://registry.npmjs.org
RUN npm install --omit=dev --no-package-lock --registry=$NPM_REGISTRY

COPY server.js ./

EXPOSE 3000

CMD ["npm", "start"]
