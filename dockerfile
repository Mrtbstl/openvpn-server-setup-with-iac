FROM registry.gitlab.com/components/opentofu/gitlab-opentofu:2.9.0-opentofu1.10.1-alpine

LABEL maintainer="bestilmert@gmail.com"
LABEL description="BATS, OpenTofu, Network Tools for Pipeline"

RUN apk update && apk add --no-cache \
    bash \
    netcat-openbsd \
    iputils \
    bind-tools \
    && rm -rf /var/cache/apk/*

ARG BATS_VER=v1.11.0
RUN git clone --branch ${BATS_VER} --depth 1 \
        https://github.com/bats-core/bats-core.git /tmp/bats-core && \
    cd /tmp/bats-core && \
    ./install.sh /usr/local && \
    rm -rf /tmp/bats-core

ARG BATS_SUPPORT_VER=v0.3.0
ARG BATS_ASSERT_VER=v2.2.4
ARG BATS_FILE_VER=v0.4.0

RUN mkdir -p /usr/local/lib/bats && \
    git clone --branch ${BATS_SUPPORT_VER} --depth 1 \
        https://github.com/bats-core/bats-support \
        /usr/local/lib/bats/bats-support && \
    git clone --branch ${BATS_ASSERT_VER} --depth 1 \
        https://github.com/bats-core/bats-assert \
        /usr/local/lib/bats/bats-assert && \
    git clone --branch ${BATS_FILE_VER} --depth 1 \
        https://github.com/bats-core/bats-file \
    /usr/local/lib/bats/bats-file

WORKDIR /workspace

