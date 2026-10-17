# Prebuilt runtime for the SpatialLM Runpod pipeline (mirrors remote/job.sh "install" step).
# No GPU needed to build: CUDA kernels are compiled for the arch list below.
# Contains NO user data, keys or secrets. Model weights are NOT baked in (SpatialLM 1.1 is
# CC-BY-NC; weights are downloaded from Hugging Face at runtime into $HF_HOME=/opt/hf).
FROM pytorch/pytorch:2.5.1-cuda12.4-cudnn9-devel

ARG SPATIALLM_REF=main
ARG SLAM3R_REF=main
ENV DEBIAN_FRONTEND=noninteractive \
    HF_HOME=/opt/hf \
    PIP_NO_CACHE_DIR=1 \
    TORCH_CUDA_ARCH_LIST="8.0;8.6;8.9;9.0" \
    MAX_JOBS=2

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update -q && apt-get install -yq --no-install-recommends ffmpeg git curl build-essential libsparsehash-dev \
 && rm -rf /var/lib/apt/lists/*

RUN curl -fsSL -o /tmp/mf.sh https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh \
 && bash /tmp/mf.sh -b -p /opt/miniforge && rm /tmp/mf.sh

WORKDIR /opt

# --- SpatialLM 1.1 (Python 3.11, CUDA 12.4 toolkit, poetry, sonata = flash-attn + torch-scatter + spconv)
RUN . /opt/miniforge/etc/profile.d/conda.sh \
 && git clone https://github.com/manycore-research/SpatialLM.git && (cd SpatialLM && git checkout -q "$SPATIALLM_REF") \
 && conda create -yq -n spatiallm python=3.11 \
 && conda activate spatiallm \
 && conda install -yq -c nvidia/label/cuda-12.4.0 cuda-toolkit conda-forge::sparsehash \
 && export CUDA_HOME="$CONDA_PREFIX" \
 && cd SpatialLM && pip install -q poetry && poetry config virtualenvs.create false --local \
 && poetry install && poe install-sonata \
 && pip uninstall -yq spconv-cu120 cumm-cu120 \
 && pip install -q "spconv-cu124==2.3.8" "cumm-cu124>=0.7.11,<0.8" \
 && pip install -q matplotlib opencv-python-headless "huggingface_hub[cli]" \
 && python -c "import torch, flash_attn, spconv, torch_scatter; assert spconv.__version__ >= '2.3.8', spconv.__version__; print('spatiallm env ok', torch.__version__, spconv.__version__)" \
 && conda clean -afy && rm -rf /root/.cache

# --- SLAM3R (Python 3.11, torch 2.5.0 cu118, xformers, curope)
RUN . /opt/miniforge/etc/profile.d/conda.sh \
 && git clone https://github.com/PKU-VCL-3DV/SLAM3R.git && (cd SLAM3R && git checkout -q "$SLAM3R_REF") \
 && conda create -yq -n slam3r python=3.11 cmake=3.14.0 \
 && conda activate slam3r \
 && cd SLAM3R \
 && pip install -q torch==2.5.0 torchvision==0.20.0 torchaudio==2.5.0 --index-url https://download.pytorch.org/whl/cu118 \
 && pip install -q -r requirements.txt && pip install -q xformers==0.0.28.post2 \
 && (cd slam3r/pos_embed/curope 2>/dev/null && python setup.py build_ext --inplace || true) \
 && python -c "import torch, xformers; print('slam3r env ok', torch.__version__)" \
 && conda clean -afy && rm -rf /root/.cache

# Marker read by job.sh to skip the install step
RUN mkdir -p /opt/hf && printf 'spatiallm=%s\nslam3r=%s\n' \
      "$(git -C /opt/SpatialLM rev-parse HEAD)" "$(git -C /opt/SLAM3R rev-parse HEAD)" > /opt/.spatiallm-prebuilt

LABEL org.opencontainers.image.source="https://github.com/bytepoet/spatiallm-runner" \
      org.opencontainers.image.description="Prebuilt SpatialLM 1.1 + SLAM3R runtime (no weights, no user data)"
