# The toolchain for checking the game on Linux. `mise run docker` builds it and mounts the source
# read-only, so a source edit never rebuilds the image.
FROM debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979 AS base

FROM base AS blood
# Keep the version equal to mise.toml; the checksum is from the release's SHA256SUMS.txt.
ADD --checksum=sha256:d91624e00ac7560d213b17b6e0e44bd147710971a15a4fbd6985bf6efb506d7e \
    https://github.com/anomalyco/blood/releases/download/v0.0.23/blood-0.0.23-linux-arm64.tar.gz /tmp/blood.tar.gz
RUN mkdir /opt/blood && tar -xzf /tmp/blood.tar.gz -C /opt/blood

# The packages in package.lock, so that the checks can run without a network.
FROM base AS packages
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates git
COPY --from=blood /opt/blood /opt/blood
COPY . /src
WORKDIR /src
RUN BLOOD_TOOLCHAIN_AUTO=0 BLOOD_PKG_CACHE=/packages /opt/blood/blood pkg fetch && rm -rf /packages/git

FROM base
# Blood compiles and links native code with clang.
RUN apt-get update && apt-get install -y --no-install-recommends clang libc6-dev && rm -rf /var/lib/apt/lists/*
RUN useradd --uid 10001 --create-home blood && install -d -o blood -g blood /cache
COPY --from=blood /opt/blood /opt/blood
# Blood refuses a package cache that another user owns.
COPY --from=packages --chown=blood:blood /packages /packages
ENV PATH=/opt/blood:$PATH BLOOD_TOOLCHAIN_AUTO=0 BLOOD_OFFLINE=1 \
    BLOOD_PKG_CACHE=/packages BLOOD_CACHE_DIR=/cache
USER blood
WORKDIR /src
CMD ["sh", "tools/docker-checks.sh"]
