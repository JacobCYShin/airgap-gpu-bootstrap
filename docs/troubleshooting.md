# Troubleshooting

## `docker save` fails or WSL reports I/O errors

Check both the output volume and Docker's data-root volume. Export directly to a large secondary volume and avoid retaining all six temporary image tags. The build script verifies each tar before cleaning its tag.

## A Windows drive looks stale in WSL

Compare the Windows volume and its `/mnt/<drive>` mount before a long build. Restart or remount the WSL distribution if the mount does not reflect current files.

## A background build appears idle

Use the per-image logs under the artifact directory. Run the repository script through the PowerShell wrapper instead of embedding a long Bash program in a `wsl ...` command.

## The command exits nonzero after successful verification

Treat build, verification, export, checksum, and cleanup as separate stages. Cleanup warnings do not invalidate a tar whose checksum and smoke test passed.

## Local APT cannot resolve packages

Confirm that `Packages.gz`, every referenced `.deb`, and the bundle checksum file traveled together. Regenerate the index with `download-debs.sh`; do not point the isolated installer at an Ubuntu mirror.
