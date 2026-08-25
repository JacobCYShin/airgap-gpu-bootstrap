ARG BASE_IMAGE=airgap-builder:cuda12.8-py3.11
FROM ${BASE_IMAGE}

WORKDIR /workspace
COPY requirements.txt /tmp/requirements.txt

# Supply an approved pip.conf with:
# docker build --secret id=pip_config,src=/path/to/pip.conf ...
RUN --mount=type=secret,id=pip_config,target=/etc/pip.conf \
    pip install --no-cache-dir --requirement /tmp/requirements.txt

COPY . /workspace
CMD ["/bin/bash"]
