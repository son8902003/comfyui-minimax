#!/usr/bin/env bash
# RefMod Studio folder loaders resolve these names under ComfyUI's input/.
# Select the available deployment root even without runtime environment vars.
# mkdir -p preserves uploaded references on repeated boots.
if test -d /workspace; then
    mkdir -p /workspace/ComfyUI/input/refmod_images \
             /workspace/ComfyUI/input/refmod_video
else
    mkdir -p /ComfyUI/input/refmod_images \
             /ComfyUI/input/refmod_video
fi

# BlockFlow Studio reads its workflow labels from ComfyUI's user/default/blockflow.
# Replace only the minimax folder there with this template's .blockflow files.
# Do nothing when a path is empty or there are no label files.
bfl_src="${TEMPLATE_DIR:-}"
bfl_root="${PERSIST_ROOT:-}"
if [ -n "$bfl_src" ] && [ -n "$bfl_root" ] && compgen -G "$bfl_src/.blockflow/*.json" > /dev/null; then
    bfl_dest="$bfl_root/user/default/blockflow/minimax"
    rm -rf "$bfl_dest" && mkdir -p "$bfl_dest" && cp "$bfl_src"/.blockflow/*.json "$bfl_dest"/ \
        || echo "[pre_launch] warning: could not copy the BlockFlow labels"
fi
unset bfl_src bfl_root bfl_dest

# ComfyReel compatibility symlinks for MiniMax H3 text encoder & Turbo LoRAs
cr_mdir="/ComfyUI/models"
if [ -d "/workspace/ComfyUI/models" ]; then
    cr_mdir="/workspace/ComfyUI/models"
fi
if [ -f "$cr_mdir/text_encoders/qwen3vl_32b_minimax_h3_int8_convrot.safetensors" ] && [ ! -e "$cr_mdir/text_encoders/qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors" ]; then
    ln -sf "$cr_mdir/text_encoders/qwen3vl_32b_minimax_h3_int8_convrot.safetensors" "$cr_mdir/text_encoders/qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors"
fi
if [ -f "$cr_mdir/loras/minimax_h3_fl2v_turbo_8step_v1.2_768p_comfyui_bf16.safetensors" ] && [ ! -e "$cr_mdir/loras/minimax_h3_fl2v_turbo_8step_v1.0_comfyui_bf16.safetensors" ]; then
    ln -sf "$cr_mdir/loras/minimax_h3_fl2v_turbo_8step_v1.2_768p_comfyui_bf16.safetensors" "$cr_mdir/loras/minimax_h3_fl2v_turbo_8step_v1.0_comfyui_bf16.safetensors"
fi
if [ -f "$cr_mdir/loras/minimax_h3_ref2v_turbo_8step_v1.1_768p_comfyui_bf16.safetensors" ] && [ ! -e "$cr_mdir/loras/minimax_h3_ref2v_turbo_4step_v0.1_comfyui_bf16.safetensors" ]; then
    ln -sf "$cr_mdir/loras/minimax_h3_ref2v_turbo_8step_v1.1_768p_comfyui_bf16.safetensors" "$cr_mdir/loras/minimax_h3_ref2v_turbo_4step_v0.1_comfyui_bf16.safetensors"
fi
unset cr_mdir
