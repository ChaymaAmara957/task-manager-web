ARG NGINX_VERSION=1.28

FROM alpine:3.20 AS build
ARG APP_VERSION=dev
WORKDIR /site
COPY app/ .
RUN sed -i "s/__VERSION__/${APP_VERSION}/" index.html

FROM nginx:${NGINX_VERSION}-alpine
COPY --from=build /site /usr/share/nginx/html
EXPOSE 80
