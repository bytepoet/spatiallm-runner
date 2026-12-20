# spatiallm-runner
[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](LICENSE)
Prebuilt image for the SpatialLM Runpod pipeline: `ghcr.io/bytepoet/spatiallm-runner:latest`.
Bakes SpatialLM 1.1 (conda env `spatiallm`, flash-attn/spconv/torch-scatter) and SLAM3R (env `slam3r`) under /opt.
No model weights (SpatialLM is CC-BY-NC; downloaded at runtime), no user data, no secrets.
