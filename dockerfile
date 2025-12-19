FROM ubuntu:22.04

LABEL maintainer="bestilmert@gmail.com"
LABEL description="BATS, OpenTofu, Network Tools for Pipeline"
ENV DEBIAN_FRONTEND=noninteractive
ENV APT_OPT="--no-install-recommends"

RUN apt-get update && apt-get install -y ${APT_OPT} \
    git \
    curl \
    wget \
    unzip \
    gnupg \
    software-properties-common \
    netcat-openbsd \
    openssh-client \
    iputils-ping \
    dnsutils \
    jq \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*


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

ARG TOFU_VER=1.6.0
RUN wget https://github.com/opentofu/opentofu/releases/download/v${TOFU_VER}/tofu_${TOFU_VER}_linux_amd64.zip && \
    unzip tofu_${TOFU_VER}_linux_amd64.zip && \
    mv tofu /usr/local/bin/ && \
    chmod +x /usr/local/bin/tofu && \
    rm tofu_${TOFU_VER}_linux_amd64.zip

WORKDIR /workspace

