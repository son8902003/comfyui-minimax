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

# MiniMax H3 Character Swap v1.1 LoRA (76.9 MB, auto-download when MiniMax H3 is enabled/present)
if [ "${download_minimax_h3:-false}" = "true" ] || [ -f "$cr_mdir/diffusion_models/minimax_h3_ref2va_pruned_int8_convrot.safetensors" ]; then
    mkdir -p "$cr_mdir/loras"
    _h3_swap_dest="$cr_mdir/loras/minimax_h3_character_swap_v1.1_ref2va_fro.safetensors"
    _h3_swap_url="https://huggingface.co/Sentinel7/h3/resolve/main/2027766/3412620/minimax_h3_character_swap_v1.1_ref2va_fro.safetensors"
    if [ ! -s "$_h3_swap_dest" ]; then
        echo "[pre_launch] downloading minimax_h3_character_swap_v1.1_ref2va_fro.safetensors..."
        if [ -n "${HF_TOKEN:-}" ] && [ "$HF_TOKEN" != "token_here" ]; then
            curl -fSL -C - -H "Authorization: Bearer $HF_TOKEN" -o "$_h3_swap_dest.part" "$_h3_swap_url" && mv "$_h3_swap_dest.part" "$_h3_swap_dest" \
                || echo "[pre_launch] warning: failed to download $_h3_swap_url"
        else
            curl -fSL -C - -o "$_h3_swap_dest.part" "$_h3_swap_url" && mv "$_h3_swap_dest.part" "$_h3_swap_dest" \
                || echo "[pre_launch] warning: failed to download $_h3_swap_url"
        fi
    fi
    unset _h3_swap_dest _h3_swap_url
fi

# Optional MOSS-Image + PoseWear + Personal LoRA downloader (enable via download_moss_image=true)
if [ "${download_moss_image:-false}" = "true" ]; then
    echo "[pre_launch] download_moss_image=true -> downloading MOSS-Image models & LoRAs..."
    mkdir -p "$cr_mdir/diffusion_models" "$cr_mdir/text_encoders" "$cr_mdir/vae" "$cr_mdir/loras"

    _moss_dl() {
        local url="$1"
        local dest="$2"
        if [ -s "$dest" ]; then
            echo "[pre_launch] already exists, skipping: $(basename "$dest")"
            return 0
        fi
        echo "[pre_launch] downloading $(basename "$dest")..."
        if [ -n "${HF_TOKEN:-}" ] && [ "$HF_TOKEN" != "token_here" ]; then
            curl -fSL -C - -H "Authorization: Bearer $HF_TOKEN" -o "$dest.part" "$url" && mv "$dest.part" "$dest" \
                || echo "[pre_launch] warning: failed to download $url"
        else
            curl -fSL -C - -o "$dest.part" "$url" && mv "$dest.part" "$dest" \
                || echo "[pre_launch] warning: failed to download $url"
        fi
    }

    _moss_base="https://huggingface.co/Comfy-Org/MOSS-Image/resolve/main"
    _moss_dl "$_moss_base/diffusion_models/moss_image_sft_bf16.safetensors" "$cr_mdir/diffusion_models/moss_image_sft_bf16.safetensors"
    _moss_dl "$_moss_base/text_encoders/qwen3.5_9b_int8_convrot.safetensors" "$cr_mdir/text_encoders/qwen3.5_9b_int8_convrot.safetensors"
    _moss_dl "$_moss_base/vae/flux2-vae.safetensors" "$cr_mdir/vae/flux2-vae.safetensors"
    _moss_dl "$_moss_base/loras/moss_image_edit_lora_rank_64_bf16.safetensors" "$cr_mdir/loras/moss_image_edit_lora_rank_64_bf16.safetensors"
    _moss_dl "$_moss_base/loras/moss_image_color_depth_control.safetensors" "$cr_mdir/loras/moss_image_color_depth_control.safetensors"
    _moss_dl "https://huggingface.co/lecansuu/moss-image-loras/resolve/main/MOSS-Image-NSFW-Uncensored-LoRA-ComfyUI.safetensors" "$cr_mdir/loras/MOSS-Image-NSFW-Uncensored-LoRA-ComfyUI.safetensors"

    unset _moss_base
    unset -f _moss_dl
fi

# Optional Qwen-Image 2.1 (NoctQ V4 Uncensored INT8) downloader (enable via download_qwen_image_21=true)
if [ "${download_qwen_image_21:-false}" = "true" ]; then
    echo "[pre_launch] download_qwen_image_21=true -> downloading NoctQ V4 (Qwen-Image 2.1)..."
    mkdir -p "$cr_mdir/diffusion_models" "$cr_mdir/text_encoders" "$cr_mdir/vae"

    _qwen_dl() {
        local url="$1"
        local dest="$2"
        if [ -s "$dest" ]; then
            echo "[pre_launch] already exists, skipping: $(basename "$dest")"
            return 0
        fi
        echo "[pre_launch] downloading $(basename "$dest")..."
        if [ -n "${HF_TOKEN:-}" ] && [ "$HF_TOKEN" != "token_here" ]; then
            curl -fSL -C - -H "Authorization: Bearer $HF_TOKEN" -o "$dest.part" "$url" && mv "$dest.part" "$dest" \
                || echo "[pre_launch] warning: failed to download $url"
        else
            curl -fSL -C - -o "$dest.part" "$url" && mv "$dest.part" "$dest" \
                || echo "[pre_launch] warning: failed to download $url"
        fi
    }

    _qwen_dl "https://huggingface.co/Noctaluna/Noct-Q-Uncensored-Qwen-Image-2.1/resolve/main/NoctQ_V4_int8_convrot.safetensors" "$cr_mdir/diffusion_models/NoctQ_V4_int8_convrot.safetensors"
    _qwen_dl "https://huggingface.co/Comfy-Org/Qwen-Image-2.1/resolve/main/text_encoders/qwen3vl_8b_int8_convrot.safetensors" "$cr_mdir/text_encoders/qwen3vl_8b_int8_convrot.safetensors"
    _qwen_dl "https://huggingface.co/Comfy-Org/Qwen-Image-2.1/resolve/main/vae/qwen_image_2.1_vae_bf16.safetensors" "$cr_mdir/vae/qwen_image_2.1_vae_bf16.safetensors"

    # Symlink for ComfyReel built-in Qwen Image 2.1 workflows
    if [ -f "$cr_mdir/diffusion_models/NoctQ_V4_int8_convrot.safetensors" ] && [ ! -e "$cr_mdir/diffusion_models/qwen_image_2.1_int8_convrot.safetensors" ]; then
        ln -sf "$cr_mdir/diffusion_models/NoctQ_V4_int8_convrot.safetensors" "$cr_mdir/diffusion_models/qwen_image_2.1_int8_convrot.safetensors"
    fi

    unset -f _qwen_dl
fi

# Optional WAN 2.2 + VACE (VideoDepth / Previs 3D -> Video) downloader (enable via download_wan22_vace=true)
if [ "${download_wan22_vace:-false}" = "true" ]; then
    echo "[pre_launch] download_wan22_vace=true -> downloading WAN 2.2 FP8 + VACE 14B + RIFE models..."
    mkdir -p "$cr_mdir/diffusion_models" "$cr_mdir/text_encoders" "$cr_mdir/vae" "$cr_mdir/frame_interpolation"

    _wan_dl() {
        local url="$1"
        local dest="$2"
        if [ -s "$dest" ]; then
            echo "[pre_launch] already exists, skipping: $(basename "$dest")"
            return 0
        fi
        echo "[pre_launch] downloading $(basename "$dest")..."
        if [ -n "${HF_TOKEN:-}" ] && [ "$HF_TOKEN" != "token_here" ]; then
            curl -fSL -C - -H "Authorization: Bearer $HF_TOKEN" -o "$dest.part" "$url" && mv "$dest.part" "$dest" \
                || echo "[pre_launch] warning: failed to download $url"
        else
            curl -fSL -C - -o "$dest.part" "$url" && mv "$dest.part" "$dest" \
                || echo "[pre_launch] warning: failed to download $url"
        fi
    }

    _wan_base="https://huggingface.co/Comfy-Org/Wan_2.2_ComfyUI_Repackaged/resolve/main/split_files"
    _wan_dl "$_wan_base/diffusion_models/wan2.2_t2v_high_noise_14B_fp8_scaled.safetensors" "$cr_mdir/diffusion_models/wan2.2_t2v_high_noise_14B_fp8_scaled.safetensors"
    _wan_dl "$_wan_base/diffusion_models/wan2.2_t2v_low_noise_14B_fp8_scaled.safetensors" "$cr_mdir/diffusion_models/wan2.2_t2v_low_noise_14B_fp8_scaled.safetensors"
    _wan_dl "$_wan_base/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors" "$cr_mdir/text_encoders/umt5_xxl_fp8_e4m3fn_scaled.safetensors"
    _wan_dl "$_wan_base/vae/wan_2.1_vae.safetensors" "$cr_mdir/vae/wan_2.1_vae.safetensors"
    _wan_dl "https://huggingface.co/Kijai/WanVideo_comfy/resolve/main/Wan2_1-VACE_module_14B_bf16.safetensors" "$cr_mdir/diffusion_models/Wan2_1-VACE_module_14B_bf16.safetensors"
    _wan_dl "https://github.com/Fannovel16/ComfyUI-Frame-Interpolation/releases/download/models/rife426.pth" "$cr_mdir/frame_interpolation/rife426.pth"

    unset _wan_base
    unset -f _wan_dl
fi
unset cr_mdir
