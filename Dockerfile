ARG BUILD_FROM=ghcr.io/home-assistant/amd64-base-debian:trixie-2026.11.1
FROM ${BUILD_FROM}
ARG PLATFORM
ARG ARCH

# renovate: deb=openjdk-25-jdk
ENV JAVA_VERSION=25.0.3+9-2~deb13u1

RUN apt-get update && apt-get install --no-install-recommends -y \
    wget curl jq && \
    JAVA_ARCH="$(dpkg --print-architecture)" && \
    JAVA_HASH="$(curl -fsSL "https://snapshot.debian.org/mr/binary/openjdk-25-jdk/${JAVA_VERSION}/binfiles" | \
        jq -er --arg arch "${JAVA_ARCH}" '.result | map(select(.architecture == $arch)) | .[0].hash')" && \
    SNAPSHOT="$(curl -fsSL "https://snapshot.debian.org/mr/file/${JAVA_HASH}/info" | \
        jq -er '.result | map(select((.archive_name == "debian-security" or .archive_name == "debian") and (.first_seen | test("^[0-9]{8}T[0-9]{6}Z$")))) | sort_by(if .archive_name == "debian-security" then 0 else 1 end) | .[0] // error("No Debian snapshot found") | [.archive_name, .first_seen] | @tsv')" && \
    read -r SNAPSHOT_ARCHIVE SNAPSHOT_DATE <<< "${SNAPSHOT}" && \
    case "${SNAPSHOT_ARCHIVE}" in \
        debian-security) SNAPSHOT_SUITE=trixie-security ;; \
        debian) SNAPSHOT_SUITE=trixie ;; \
        *) echo "Unsupported Debian snapshot archive: ${SNAPSHOT_ARCHIVE}" >&2; exit 1 ;; \
    esac && \
    printf 'deb [signed-by=/usr/share/keyrings/debian-archive-keyring.gpg check-valid-until=no] https://snapshot.debian.org/archive/%s/%s/ %s main\n' \
        "${SNAPSHOT_ARCHIVE}" "${SNAPSHOT_DATE}" "${SNAPSHOT_SUITE}" > /etc/apt/sources.list.d/java-snapshot.list && \
    printf 'Package: openjdk-25-jdk openjdk-25-jdk-headless openjdk-25-jre openjdk-25-jre-headless\nPin: origin "snapshot.debian.org"\nPin-Priority: 500\n\nPackage: *\nPin: origin "snapshot.debian.org"\nPin-Priority: -1\n' \
        > /etc/apt/preferences.d/java-snapshot && \
    apt-get update && apt-get install --no-install-recommends -y \
        "openjdk-25-jdk=${JAVA_VERSION}" \
        "openjdk-25-jdk-headless=${JAVA_VERSION}" \
        "openjdk-25-jre=${JAVA_VERSION}" \
        "openjdk-25-jre-headless=${JAVA_VERSION}" && \
    rm /etc/apt/sources.list.d/java-snapshot.list /etc/apt/preferences.d/java-snapshot && \
    apt-get clean && rm -rf /var/lib/apt/lists/* && \
    java --version && javac --version

# renovate: datasource=github-releases depName=mikefarah/yq
ENV YQ_VERSION="v4.55.1"
RUN case "$(dpkg --print-architecture)" in \
        amd64) YQ_ARCH=amd64 ;; \
        arm64) YQ_ARCH=arm64 ;; \
        armhf) YQ_ARCH=arm ;; \
        i386) YQ_ARCH=386 ;; \
        *) echo "Unsupported yq architecture" >&2; exit 1 ;; \
    esac && \
    curl -fsSL "https://github.com/mikefarah/yq/releases/download/${YQ_VERSION}/yq_linux_${YQ_ARCH}" -o /usr/local/bin/yq && \
    chmod +x /usr/local/bin/yq && \
    yq --version


ARG BUILD_NAME
ARG BUILD_SLUG
ARG BUILD_DESCRIPTION
ARG BUILD_REPO_NAME
ARG BUILD_AUTHOR
ARG BUILD_LICENSE
ARG BUILD_VERSION
LABEL \
    maintainer="${BUILD_AUTHOR} (https://github.com/${BUILD_AUTHOR})" \
    org.opencontainers.image.title=${BUILD_NAME} \
    org.opencontainers.image.description="${BUILD_DESCRIPTION}" \
    org.opencontainers.image.vendor="Home Assistant Add-ons" \
    org.opencontainers.image.authors="${BUILD_AUTHOR} (https://github.com/${BUILD_AUTHOR})" \
    org.opencontainers.image.licenses="${BUILD_LICENSE}" \
    org.opencontainers.image.url="https://github.com/${BUILD_AUTHOR}/${BUILD_REPO_NAME}" \
    org.opencontainers.image.source="https://github.com/${BUILD_AUTHOR}/${BUILD_REPO_NAME}" \
    org.opencontainers.image.documentation="https://github.com/${BUILD_AUTHOR}/${BUILD_REPO_NAME}/blob/main/README.md" \
    org.opencontainers.image.version=${BUILD_VERSION} \
    Name=${BUILD_NAME} \
    Version=${BUILD_VERSION}
