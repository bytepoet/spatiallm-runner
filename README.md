# spatiallm-runner
Prebuilt image for the SpatialLM Runpod pipeline: `ghcr.io/bytepoet/spatiallm-runner:latest`.
Bakes SpatialLM 1.1 (conda env `spatiallm`, flash-attn/spconv/torch-scatter) and SLAM3R (env `slam3r`) under /opt.
No model weights (SpatialLM is CC-BY-NC; downloaded at runtime), no user data, no secrets.
