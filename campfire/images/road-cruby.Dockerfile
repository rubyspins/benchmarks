# syntax=docker/dockerfile:1
# spin-campfire on CRuby, with the settings its native image takes (bin/harness). Context: apps/once-campfire-road
FROM docker.io/library/ruby:4.0.10-slim-trixie AS base
WORKDIR /app
ENV BUNDLE_DEPLOYMENT=1 BUNDLE_PATH=/usr/local/bundle BUNDLE_WITHOUT=test:lint LANG=C.UTF-8
RUN apt-get update -qq && apt-get install -y --no-install-recommends \
      libsqlite3-0 libvips42t64 libjemalloc2 ffmpeg poppler-utils && rm -rf /var/lib/apt/lists/*

FROM base AS build
RUN apt-get update -qq && apt-get install -y --no-install-recommends \
      build-essential git pkg-config libsqlite3-dev libssl-dev libyaml-dev && rm -rf /var/lib/apt/lists/*
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs "$(nproc)"
COPY . .
RUN bin/generate

FROM base
COPY --from=build /usr/local/bundle /usr/local/bundle
COPY --from=build /app /app
RUN mkdir -p /rails/bin /rails/storage/db /rails/storage/files && chmod -R 1777 /rails/storage \
    && ln -s /app/public /rails/public && ln -s /app/bin/campfire-cruby /rails/bin/campfire-cruby \
    && printf '#!/bin/sh\nexec /app/bin/campfire-cruby "$@"\n' > /rails/bin/campfire && chmod +x /rails/bin/campfire
ENV HTTP_PORT=80 RUBY_YJIT_ENABLE=1 LD_PRELOAD=libjemalloc.so.2
EXPOSE 80
CMD ["/app/bin/harness"]
