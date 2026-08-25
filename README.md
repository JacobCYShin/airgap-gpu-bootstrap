# Air-gap GPU Bootstrap

Reproducible CUDA development images for Windows, WSL2, Docker, and isolated Ubuntu 22.04 environments.

The repository builds six project-neutral images:

| CUDA | Python 3.10 | Python 3.11 |
| --- | --- | --- |
| 12.1 | yes | yes |
| 12.4 | yes | yes |
| 12.8 | yes | yes |

Each image includes compilers, CMake, Ninja, FFmpeg, Git, OpenSSH, and common diagnostics. Project packages and model files stay outside the base image. Python wheels are intentionally excluded because the target environment is expected to provide an approved pip index.

## Quick start

Run from Ubuntu 22.04 or WSL2 with Docker available:

```bash
./scripts/fetch-python-source.sh
./scripts/build-images.sh all /mnt/d/airgap-bootstrap
```

The output directory contains Docker tar files, SHA-256 sidecars, build logs, and a generated artifact manifest.

Import and verify one image in the isolated environment:

```bash
./scripts/import-image.sh cuda12.8-py3.11 /media/usb/airgap-bootstrap
```

Build a single image:

```bash
./scripts/build-images.sh cuda12.4-py3.10 /mnt/d/airgap-bootstrap
```

From PowerShell, use the WSL wrapper to avoid quoting and path-conversion issues:

```powershell
./scripts/powershell/Invoke-AirgapBuild.ps1 -Target all -ArtifactDirectory D:\airgap-bootstrap
```

## Offline OS package bundle

Create a local Ubuntu 22.04 APT repository on a connected machine:

```bash
./scripts/download-debs.sh artifacts/debs/ubuntu22.04-amd64
```

The committed package lock fixes exact versions across Ubuntu and all pinned CUDA bases. Generated `.deb` files, image archives, logs, and checksums are local artifacts and are ignored by Git.

Install it inside an Ubuntu 22.04 container without contacting a mirror:

```bash
bash /depot/scripts/install-debs.sh /depot/debs/ubuntu22.04-amd64
```

## Documentation

- [Air-gap workflow](docs/airgap-workflow.md)
- [Adding versions and project overlays](docs/extending.md)
- [Troubleshooting](docs/troubleshooting.md)

The image matrix is the source of truth: [config/images.tsv](config/images.tsv).

## Scope

Included: CUDA builder images, CPython source verification, local APT packaging, Docker export/import, checksums, and smoke tests.

Not included: Python wheelhouses, project repositories, model weights, datasets, or project-specific runtime images.

## License

[MIT](LICENSE)
