# syntax=docker/dockerfile:1
# The C port with its own pinned dependencies and `make bench`, without Fil-C. Context: apps/once-campfire-c
FROM docker.io/library/debian:trixie AS build
RUN apt-get update -qq && apt-get install -y --no-install-recommends \
      clang lld llvm make cmake perl python3 autoconf automake libtool pkg-config zlib1g-dev \
      git curl unzip ca-certificates patch netcat-openbsd && rm -rf /var/lib/apt/lists/*
WORKDIR /src
COPY . .
RUN for s in vendor/scripts/*.sh; do [ "$s" = vendor/scripts/filc.sh ] || bash "$s" || exit 1; done
RUN make deps-build && make -j"$(nproc)" bench

FROM docker.io/library/debian:trixie-slim
WORKDIR /app
COPY --from=build /src/build/bench/campfire /app/campfire
COPY tests/fixtures/assets /app/tests/fixtures/assets
COPY bench/image/entrypoint.sh /app/entrypoint.sh
RUN chmod 0755 /app/campfire /app/entrypoint.sh && mkdir -p /rails/storage/db /rails/storage/files && chmod -R 1777 /rails/storage
EXPOSE 80
ENTRYPOINT ["/app/entrypoint.sh"]
