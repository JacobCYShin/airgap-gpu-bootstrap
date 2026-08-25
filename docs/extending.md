# Extending the bootstrap

## Add a CUDA or Python combination

Add one row to `config/images.tsv`. The ID, base image digest, Python version, Docker tag, tar name, and minimum free space are consumed by every build and import script.

For a new Python minor version, extend `docker/Dockerfile.builder` and add a source-fetch script with a pinned SHA-256.

## Add OS tools

Edit `config/os-packages.txt`, refresh the package lock, verify the local APT bundle, and rebuild the affected images:

```bash
./scripts/download-debs.sh --refresh-lock artifacts/debs/ubuntu22.04-amd64
./scripts/verify-debs-offline.sh artifacts/debs/ubuntu22.04-amd64
```

Commit the updated text lock in `manifests/`; keep the generated `.deb` files outside Git.

## Create a project image

Use `examples/project-overlay` as a starting point. Keep the common CUDA image stable and install project Python packages in a derived image. Store repositories, models, datasets, licenses, and checksums in a project-specific artifact manifest.

Before selecting PyTorch or a compiled extension, check its Python ABI, supported CUDA runtime, compiler requirements, and target GPU architecture.

If pip is also unavailable in the isolated environment, add a project wheelhouse beside the project overlay. Do not add it to the common base image.
