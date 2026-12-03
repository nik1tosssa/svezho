"""Development entry point: python run.py (also runnable directly from PyCharm)."""

import argparse
import ipaddress
import socket
import subprocess
import sys
from pathlib import Path

import uvicorn

BACKEND_DIR = Path(__file__).resolve().parent


def local_ip() -> str | None:
    """Find the active LAN address without sending requests to an external server."""
    if sys.platform == "darwin":
        # VPN may own the default route. Advertise a physical LAN interface,
        # never a tunnel address that the phone cannot reach over Wi-Fi.
        interfaces = ["en0"] + [
            name for _, name in socket.if_nameindex() if name.startswith("en") and name != "en0"
        ]
        for interface in interfaces:
            try:
                result = subprocess.run(
                    ["/usr/sbin/ipconfig", "getifaddr", interface],
                    capture_output=True,
                    text=True,
                    timeout=2,
                    check=True,
                )
                address = ipaddress.IPv4Address(result.stdout.strip())
                if (
                    not address.is_loopback
                    and not address.is_unspecified
                    and not address.is_link_local
                ):
                    return str(address)
            except (OSError, ValueError, subprocess.SubprocessError):
                continue
        return None
    try:
        # UDP connect chooses the default route locally; no datagram is sent.
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
            probe.connect(("192.0.2.1", 80))
            address = ipaddress.IPv4Address(probe.getsockname()[0])
            if not address.is_loopback and not address.is_unspecified:
                return str(address)
    except (OSError, ValueError):
        pass
    return None


def main() -> None:
    parser = argparse.ArgumentParser(description="Свежо: сервер для локальной сети")
    parser.add_argument("--port", type=int, default=8000)
    parser.add_argument("--no-reload", action="store_true", help="Отключить автоперезапуск")
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error("Порт должен быть от 1 до 65535")
    address = local_ip()
    print(f"\nНа компьютере: http://127.0.0.1:{args.port}/docs", flush=True)
    if address:
        print(f"На телефоне в поле подключения: {address}:{args.port}", flush=True)
        print(f"Проверка с телефона: http://{address}:{args.port}/api/v1/health\n", flush=True)
    else:
        print("IP сети определить не удалось. Подключитесь к Wi-Fi или Ethernet.\n", flush=True)
    uvicorn.run(
        "app.main:app",
        host="0.0.0.0",
        port=args.port,
        reload=not args.no_reload,
        reload_dirs=[str(BACKEND_DIR / "app")] if not args.no_reload else None,
        app_dir=str(BACKEND_DIR),
    )


if __name__ == "__main__":
    main()
