# Air-gap workflow

## 1. Build on the connected side

Use a target volume with at least 24 GiB free per image. Six images typically require much more than 60 GiB after logs and temporary files are included.

```bash
./scripts/fetch-python-source.sh
./scripts/build-images.sh all /mnt/d/airgap-bootstrap
./scripts/verify-checksums.sh /mnt/d/airgap-bootstrap
```

If `artifacts/debs/ubuntu22.04-amd64/Packages.gz` exists, the Docker build uses that local APT repository. Otherwise it uses Ubuntu mirrors.

## 2. Transfer

Copy the complete artifact directory. Keep each `.tar` beside its `.tar.sha256` file and retain `artifact-manifest.tsv`.

Run the checksum verifier on the destination before removing any source copy.

## 3. Import on the isolated side

Load and smoke-test an image by matrix ID:

```bash
./scripts/import-image.sh cuda12.8-py3.11 /media/usb/airgap-bootstrap
```

The smoke test checks Python, NVCC, compilers, FFmpeg, Git, CMake, Ninja, and OpenSSH configuration. A GPU is not required for this test. Run `nvidia-smi` and a project-level CUDA test separately on the target GPU host.

## Local APT path

To add the common tools to an existing Ubuntu 22.04 container, mount the repository and bundle, then run:

```bash
bash /depot/scripts/install-debs.sh /depot/debs/ubuntu22.04-amd64
```

No Ubuntu mirror is configured by the installer. The bundle records the exact Ubuntu base digest in `BUNDLE-METADATA`; use the same digest for network-disabled verification.
The committed package lock fixes every downloaded package version. If an upstream mirror no longer serves a locked version, restore it from an approved archive instead of silently refreshing the lock.
