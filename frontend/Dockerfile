FROM node:16.20.0-alpine3.18 AS builder
WORKDIR /usr/src/app
COPY . .
RUN npm install && npm run build

FROM nginx:latest
WORKDIR /app
# COPY ./default.conf /etc/nginx/conf.d/default.conf
COPY --from=builder /usr/src/app/dist/ ./momo-store
EXPOSE 80 