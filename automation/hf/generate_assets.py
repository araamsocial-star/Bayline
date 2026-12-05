#!/usr/bin/env python3
"""Generate GLB game assets via the free Hugging Face InstantMesh Space.

Pipeline: concept image (already on disk) -> TencentARC/InstantMesh
(preprocess -> multiview -> make3d) -> GLB download.

Usage:
    python3 generate_assets.py --name briefcase --image path/to/img.jpg
    python3 generate_assets.py --list
"""

import argparse
import os
import shutil
import sys

ASSETS = {
    "briefcase": {
        "prompt": "single golden metal briefcase with subtle glowing edges, "
                  "centered product render on plain solid white background, "
                  "studio lighting, three-quarter view, no shadows on "
                  "background, no text, no other objects, isolated object",
        "image": "assets/models/concept/briefcase_concept.jpg",
        "out": "assets/models/tripo/briefcase.glb",
    },
    "taxi": {
        "prompt": "single weathered 1980s American taxi sedan, faded yellow "
                  "paint with black door graphics, centered three-quarter "
                  "front view on plain solid white background, studio "
                  "lighting, no shadows on background, no text, no other "
                  "objects, isolated object",
        "image": "assets/models/concept/taxi_concept.jpg",
        "out": "assets/models/tripo/taxi.glb",
    },
    "palm_cluster": {
        "prompt": "single cluster of three tropical palm trees on a small "
                  "patch of sand, centered on plain solid white background, "
                  "even studio lighting, no shadows on background, no other "
                  "objects, isolated object, game asset",
        "image": "assets/models/concept/palm_cluster_concept.jpg",
        "out": "assets/models/tripo/palm_cluster.glb",
    },
}

SPACE = "TencentARC/InstantMesh"


def generate_image(prompt: str, out_path: str) -> None:
    """Concept images come from the Black Forest (FLUX) MCP tool.

    This script cannot call that tool directly; if the concept image is
    missing, print the prompt so it can be generated and placed by hand.
    """
    print(f"concept image missing: {out_path}")
    print(f"generate it with prompt:\n  {prompt}")
    sys.exit(1)


def generate_glb(image_path: str, out_path: str) -> None:
    from gradio_client import Client, handle_file

    client = Client(SPACE, verbose=False)
    img = handle_file(image_path)
    client.predict(input_image=img, api_name="/check_input_image")
    client.predict(input_image=img, do_remove_background=True,
                   api_name="/preprocess")
    client.predict(input_image=img, sample_steps=75, sample_seed=42,
                   api_name="/generate_mvs")
    result = client.predict(api_name="/make3d")
    glb = result[1] if len(result) > 1 else result[0]
    if not str(glb).endswith(".glb"):
        raise RuntimeError(f"unexpected make3d output: {result}")
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    shutil.copy(str(glb), out_path)
    print(f"wrote {out_path} ({os.path.getsize(out_path)} bytes)")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--name", choices=sorted(ASSETS))
    ap.add_argument("--image", help="override concept image path")
    ap.add_argument("--list", action="store_true")
    args = ap.parse_args()

    if args.list or not args.name:
        for name, spec in ASSETS.items():
            print(f"{name}: image={spec['image']} out={spec['out']}")
        return

    spec = ASSETS[args.name]
    image_path = args.image or spec["image"]
    if not os.path.exists(image_path):
        generate_image(spec["prompt"], image_path)
    generate_glb(image_path, spec["out"])


if __name__ == "__main__":
    main()
