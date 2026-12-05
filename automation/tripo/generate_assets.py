"""Generate game-ready GLB assets with the Tripo3D API.

Usage (TRIPO_KEY must be set in the environment, never committed):
    TRIPO_KEY=tsk_... python3 automation/tripo/generate_assets.py            # all assets
    TRIPO_KEY=tsk_... python3 automation/tripo/generate_assets.py briefcase  # one asset
    TRIPO_KEY=tsk_... python3 automation/tripo/generate_assets.py --dry-run  # plan only

Downloads land in assets/models/tripo/<name>.glb, ready to import in Godot.
"""

import json
import os
import sys
import time
import urllib.request

API = "https://api.tripo3d.ai/v2/openapi"
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Safari/537.36"
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "models", "tripo")

ASSETS = {
    "briefcase": "stylized golden briefcase with subtle glowing edges, video game pickup prop, low-poly, clean topology, PBR textures",
    "taxi": "stylized yellow taxi cab with roof taxi sign, tropical open-world driving game player car, low-poly, clean topology, PBR textures, four wheels visible",
    "palm_cluster": "stylized tropical palm tree cluster with three palms, video game environment prop, low-poly, clean topology, PBR textures",
}


def request(path: str, payload: dict | None = None) -> tuple[int, dict]:
    key = os.environ["TRIPO_KEY"]
    headers = {
        "Authorization": "Bearer " + key,
        "User-Agent": UA,
        "Accept": "application/json",
    }
    data = None
    if payload is not None:
        data = json.dumps(payload).encode()
        headers["Content-Type"] = "application/json"
    req = urllib.request.Request(API + path, data=data, method="POST" if payload is not None else "GET", headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return resp.status, json.loads(resp.read().decode())
    except urllib.error.HTTPError as e:
        return e.code, json.loads(e.read().decode() or "{}")


def check_balance() -> int:
    code, body = request("/user/balance")
    if code != 200 or body.get("code") != 0:
        raise SystemExit(f"balance check failed: HTTP {code} {body}")
    balance = int(body["data"]["balance"])
    print(f"credit balance: {balance}")
    return balance


def submit(name: str, prompt: str) -> str:
    code, body = request("/task", {
        "type": "text_to_model",
        "prompt": prompt,
        "format": "glb",
    })
    if code != 200 or body.get("code") != 0:
        raise SystemExit(f"submit failed for {name}: HTTP {code} {json.dumps(body)[:300]}")
    task_id = body["data"]["task_id"]
    print(f"submitted {name}: task_id={task_id}")
    return task_id


def poll(task_id: str, timeout_s: int = 900) -> dict:
    waited = 0
    while waited < timeout_s:
        code, body = request(f"/task/{task_id}")
        if code != 200 or body.get("code") != 0:
            raise SystemExit(f"poll failed for {task_id}: HTTP {code} {json.dumps(body)[:300]}")
        data = body["data"]
        status = data.get("status")
        progress = data.get("progress", 0)
        print(f"  status={status} progress={progress:.0%} waited={waited}s")
        if status == "success":
            return data["output"]
        if status in ("failed", "cancelled", "banned"):
            raise SystemExit(f"task {task_id} ended with status={status}: {json.dumps(data)[:300]}")
        time.sleep(15)
        waited += 15
    raise SystemExit(f"task {task_id} timed out after {timeout_s}s")


def download(url: str, dest: str) -> None:
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=120) as resp, open(dest, "wb") as f:
        f.write(resp.read())
    print(f"downloaded {dest} ({os.path.getsize(dest)} bytes)")


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry-run" in sys.argv
    names = args if args else list(ASSETS)
    unknown = [n for n in names if n not in ASSETS]
    if unknown:
        raise SystemExit(f"unknown assets: {unknown}; choose from {list(ASSETS)}")

    if dry:
        for n in names:
            print(f"would generate {n}: {ASSETS[n]}")
        return

    if not os.environ.get("TRIPO_KEY"):
        raise SystemExit("set TRIPO_KEY in the environment; never commit it")

    balance = check_balance()
    if balance <= 0:
        raise SystemExit("no credits: claim or purchase credits at https://platform.tripo3d.ai, then rerun")

    os.makedirs(OUT_DIR, exist_ok=True)
    for n in names:
        task_id = submit(n, ASSETS[n])
        output = poll(task_id)
        url = output.get("pbr_model") or output.get("model")
        if not url:
            raise SystemExit(f"no model URL in output: {json.dumps(output)[:300]}")
        download(url, os.path.join(OUT_DIR, f"{n}.glb"))


if __name__ == "__main__":
    main()
