import requests

BASE_URL = "http://127.0.0.1:8000"


def _get_json(path: str):
    response = requests.get(f"{BASE_URL}{path}", timeout=5)
    response.raise_for_status()
    return response.json()


def _patch_json(path: str, payload: dict):
    response = requests.patch(f"{BASE_URL}{path}", json=payload, timeout=5)
    response.raise_for_status()
    return response.json()


def get_flags():
    return _get_json("/flags/")


def get_configs():
    return _get_json("/configs/")


def toggle_flag(flag_id: int, current_status: bool):
    return _patch_json(
        f"/flags/{flag_id}",
        {"enabled": not current_status},
    )


def refresh_flag(flag_id: int, enabled: bool):
    return _patch_json(
        f"/flags/{flag_id}",
        {"enabled": enabled},
    )