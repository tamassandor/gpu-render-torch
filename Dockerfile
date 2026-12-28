# gpu-render-torch – PyTorch (CUDA) + Blender (Cycles) + OpenCV (headless)
# Public software from official sources only, every piece pinned by digest / SHA-256. No code, data, keys or tokens.
# The pinned values live in pins.env (the workflow passes them as build args); with the KITOLTENDO placeholder the build fails on purpose.

# --- base image: official pytorch image, pinned by digest -------------------------------------------------
ARG ALAP_KEP=docker.io/pytorch/pytorch:2.14.1-cuda12.6-cudnn9-runtime
ARG ALAP_DIGEST=KITOLTENDO

# --- stage 1: download and verify Blender (only the extracted /opt/blender goes into the final image) ---------
FROM ${ALAP_KEP}@${ALAP_DIGEST} AS blender
ARG BLENDER_VERZIO=KITOLTENDO
ARG BLENDER_SHA256=KITOLTENDO
ARG DEBIAN_FRONTEND=noninteractive
SHELL ["/bin/bash", "-euo", "pipefail", "-c"]
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl xz-utils \
 && rm -rf /var/lib/apt/lists/*
RUN [[ "${BLENDER_SHA256}" =~ ^[0-9a-f]{64}$ ]] || { echo "ERROR: BLENDER_SHA256 not pinned"; exit 1; } \
 && SOROZAT="${BLENDER_VERZIO%.*}" \
 && TAR="blender-${BLENDER_VERZIO}-linux-x64.tar.xz" \
 && ALAP="https://download.blender.org/release/Blender${SOROZAT}" \
 && curl -fsSL --proto '=https' --tlsv1.2 -o "/tmp/${TAR}" "${ALAP}/${TAR}" \
 && curl -fsSL --proto '=https' --tlsv1.2 -o /tmp/kiado.sha256 "${ALAP}/blender-${BLENDER_VERZIO}.sha256" \
 && echo "${BLENDER_SHA256}  /tmp/${TAR}" | sha256sum -c - \
 && grep -qiE "^${BLENDER_SHA256}[[:space:]]+\*?${TAR}\$" <(tr -d '\r' < /tmp/kiado.sha256) \
      || { echo "ERROR: pinned SHA-256 does not match the checksum published by blender.org"; exit 1; } \
 && mkdir -p /opt/blender \
 && tar -xJf "/tmp/${TAR}" -C /opt/blender --strip-components=1 --no-same-owner \
 && rm -f "/tmp/${TAR}" /tmp/kiado.sha256

# --- stage 2: final image -------------------------------------------------------------------------------------
FROM ${ALAP_KEP}@${ALAP_DIGEST}
ARG BLENDER_VERZIO
ARG DEBIAN_FRONTEND=noninteractive
SHELL ["/bin/bash", "-euo", "pipefail", "-c"]
# Blender runtime system libraries (X11 / GL / EGL) from the base Ubuntu release archive;
# the installed versions are recorded in /opt/kep_jegyzek.txt (printed by the workflow)
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      libx11-6 libxcb1 libxau6 libxdmcp6 libxext6 libxi6 libxxf86vm1 libxfixes3 libxrender1 \
      libxkbcommon0 libsm6 libice6 libgl1 libegl1 libglx0 libopengl0 libgomp1 \
 && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*.deb
COPY --from=blender /opt/blender /opt/blender
ENV PATH=/opt/blender:${PATH}
# Python packages: pinned version + hash only (numpy / torch come from the base image, hence --no-deps).
# opencv-python-headless 4.14.0.94 declares `numpy>=2` (no upper bound); a functional cv2/numpy probe runs below.
COPY requirements.txt /tmp/requirements.txt
RUN python3 -m pip install --no-cache-dir --no-deps --require-hashes --only-binary=:all: \
      --break-system-packages -r /tmp/requirements.txt \
 && rm -f /tmp/requirements.txt
# checks: Blender, torch + cv2 import, Cycles device types (no CUDA on the builder, so only the module loads)
RUN blender -b --version \
 && python3 -c "import torch, cv2, numpy; print('torch', torch.__version__, 'cv2', cv2.__version__, 'numpy', numpy.__version__)"  && python3 -c "import numpy as np, cv2; a=np.zeros((64,64),np.float32); a[32,32]=1.0; b=cv2.GaussianBlur(a,(5,5),1.0); assert b.shape==(64,64) and b.dtype==np.float32 and abs(float(b.sum())-1.0)<1e-3 and b[32,32]<1.0, 'cv2-numpy probe FAILED'; print('cv2-numpy probe ok')" \
 && blender -b --factory-startup --python-exit-code 1 --python-expr \
      "import bpy, addon_utils; addon_utils.enable('cycles'); p=bpy.context.preferences.addons['cycles'].preferences; print('cycles device types:', [t[0] for t in p.get_device_types(bpy.context)])" \
 && { echo "blender ${BLENDER_VERZIO}"; python3 -c "import torch, cv2, numpy, sys; print('python', sys.version.split()[0]); print('torch', torch.__version__); print('cv2', cv2.__version__); print('numpy', numpy.__version__)"; \
      dpkg-query -W -f='${Package} ${Version}\n' libx11-6 libxcb1 libxau6 libxdmcp6 libxext6 libxi6 libxxf86vm1 libxfixes3 libxrender1 libxkbcommon0 libsm6 libice6 libgl1 libegl1 libglx0 libopengl0 libgomp1; } > /opt/kep_jegyzek.txt \
 && cat /opt/kep_jegyzek.txt
