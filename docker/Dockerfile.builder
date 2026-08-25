# syntax=docker/dockerfile:1.7
ARG CUDA_IMAGE=nvidia/cuda:12.8.1-cudnn-devel-ubuntu22.04
FROM ${CUDA_IMAGE}

ARG PYTHON_VERSION=3.10
ARG PYTHON311_TARBALL=Python-3.11.15.tgz
ARG BUILD_DATE=unknown
ARG VCS_REF=unknown

LABEL org.opencontainers.image.title="Air-gap CUDA builder" \
      org.opencontainers.image.description="Project-neutral CUDA development image for isolated environments" \
      org.opencontainers.image.source="https://github.com/JacobCYShin/airgap-gpu-bootstrap" \
      org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.revision="${VCS_REF}" \
      io.airgap.python.version="${PYTHON_VERSION}"

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

SHELL ["/bin/bash", "-Eeuo", "pipefail", "-c"]

RUN --mount=type=bind,source=artifacts/debs/ubuntu22.04-amd64,target=/opt/debs,readonly \
    --mount=type=bind,source=config/os-packages.txt,target=/opt/os-packages.txt,readonly \
    mapfile -t packages < <(grep -Ev '^[[:space:]]*(#|$)' /opt/os-packages.txt); \
    if [[ -f /opt/debs/Packages.gz ]]; then \
      source_list="$(mktemp)"; \
      printf 'deb [trusted=yes] file:/opt/debs ./\n' > "${source_list}"; \
      apt_options=( \
        -o "Dir::Etc::sourcelist=${source_list}" \
        -o 'Dir::Etc::sourceparts=-' \
        -o 'Acquire::Languages=none' \
        -o 'Acquire::AllowInsecureRepositories=true' \
      ); \
      apt-get "${apt_options[@]}" update; \
      apt-get "${apt_options[@]}" install -y --no-install-recommends "${packages[@]}"; \
      rm -f "${source_list}"; \
    else \
      apt-get update; \
      apt-get install -y --no-install-recommends "${packages[@]}"; \
    fi; \
    rm -rf /var/lib/apt/lists/*; \
    ssh-keygen -A; \
    install -d -m 0755 /run/sshd; \
    sshd -t

COPY artifacts/python-src/${PYTHON311_TARBALL} /tmp/${PYTHON311_TARBALL}

RUN if [[ "${PYTHON_VERSION}" == "3.11" ]]; then \
      mkdir -p /tmp/python311; \
      tar -xzf "/tmp/${PYTHON311_TARBALL}" -C /tmp/python311 --strip-components=1; \
      cd /tmp/python311; \
      ./configure --prefix=/opt/python311 --with-ensurepip=install --enable-shared; \
      make -j"$(nproc)"; \
      make altinstall; \
      printf '/opt/python311/lib\n' > /etc/ld.so.conf.d/python311.conf; \
      ldconfig; \
      ln -sf /opt/python311/bin/python3.11 /usr/local/bin/python; \
      ln -sf /opt/python311/bin/python3.11 /usr/local/bin/python3.11; \
      ln -sf /opt/python311/bin/pip3.11 /usr/local/bin/pip; \
      ln -sf /opt/python311/bin/pip3.11 /usr/local/bin/pip3.11; \
      rm -rf /tmp/python311; \
    elif [[ "${PYTHON_VERSION}" == "3.10" ]]; then \
      ln -sf /usr/bin/python3.10 /usr/local/bin/python; \
      ln -sf /usr/bin/pip3 /usr/local/bin/pip; \
    else \
      echo "Unsupported PYTHON_VERSION: ${PYTHON_VERSION}" >&2; \
      exit 2; \
    fi; \
    rm -f "/tmp/${PYTHON311_TARBALL}"

CMD ["/bin/bash"]
