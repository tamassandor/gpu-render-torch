# gpu-render-torch

A container image for headless GPU work that needs **PyTorch, Blender (Cycles) and OpenCV in one image** – for example
rendering synthetic training data with Cycles and training on it on the same GPU machine.

Published at `ghcr.io/tamassandor/gpu-render-torch`. Always reference it **by digest** (`@sha256:…`), not by tag.

## What is inside

| Component | Version | Source | Pinned by |
|---|---|---|---|
| Base image | `pytorch/pytorch:2.14.1-cuda12.6-cudnn9-runtime` | Docker Hub (official PyTorch image) | index digest in `pins.env` |
| Blender | 4.5 LTS (see `pins.env`) | official linux-x64 tarball from download.blender.org | SHA-256 in `pins.env`, also checked against blender.org's published `.sha256` file at build time |
| OpenCV | `opencv-python-headless` (see `requirements.txt`) | PyPI wheel | `pip --require-hashes --no-deps` |
| System libraries | X11 / GL / EGL runtime libs for Blender | Ubuntu archive of the base image | recorded in `/opt/kep_jegyzek.txt` inside the image |

No application code, data, credentials or tokens are in the image. There is no `ENTRYPOINT`.

## How it is built

`.github/workflows/build.yml` builds and pushes the image on GitHub Actions, only from `main` (manually or when
`Dockerfile`, `requirements.txt`, `pins.env` or `.dockerignore` change). It uses the built-in `GITHUB_TOKEN`
(`contents: read`, `packages: write`) and a commit-pinned `actions/checkout`. The build fails if any pinned value is
missing or any checksum does not match. The job summary lists the image digest and the installed component versions.

## Licenses

The files in this repository are released under the MIT License (see `LICENSE`). The image bundles third-party
software under its own licenses – notably Blender (GNU GPL), PyTorch (BSD-style), OpenCV (Apache-2.0), the NVIDIA
CUDA / cuDNN runtime libraries shipped in the base image (NVIDIA's own license terms) and Ubuntu packages (various).
Check those projects' licenses before redistributing the image.

Blender's source code for the bundled release is available from the Blender Foundation
(https://download.blender.org/source/ and https://projects.blender.org/blender/blender).
