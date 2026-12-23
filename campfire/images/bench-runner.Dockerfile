FROM docker.io/library/ruby:3.4-trixie
RUN apt-get update && apt-get install -y --no-install-recommends sqlite3 util-linux podman procps ffmpeg \
    && rm -rf /var/lib/apt/lists/* && gem install minitest --no-document \
    && printf '#!/bin/sh\nexec podman --remote --url unix:///run/podman/podman.sock "$@"\n' > /usr/local/bin/docker \
    && chmod +x /usr/local/bin/docker && git config --global --add safe.directory '*'
WORKDIR /var/bench/once-campfire-verification
