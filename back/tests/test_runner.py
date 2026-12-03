import sys
from unittest.mock import patch

import run


def test_runner_binds_all_interfaces_even_when_ip_cannot_be_detected(capsys):
    with (
        patch.object(sys, "argv", ["run.py", "--no-reload"]),
        patch.object(run, "local_ip", return_value=None),
        patch.object(run.uvicorn, "run") as start,
    ):
        run.main()
    assert start.call_args.kwargs["host"] == "0.0.0.0"
    assert start.call_args.kwargs["port"] == 8000
    assert start.call_args.kwargs["app_dir"] == str(run.BACKEND_DIR)
    assert start.call_args.kwargs["reload"] is False


def test_runner_prints_current_address_and_supports_custom_port(capsys):
    with (
        patch.object(sys, "argv", ["run.py", "--port", "8001"]),
        patch.object(run, "local_ip", return_value="192.168.1.229"),
        patch.object(run.uvicorn, "run") as start,
    ):
        run.main()
    assert "192.168.1.229:8001" in capsys.readouterr().out
    assert start.call_args.kwargs["reload"] is True
    assert start.call_args.kwargs["port"] == 8001


def test_mac_uses_physical_wifi_address_even_with_vpn():
    import subprocess

    with (
        patch.object(run.sys, "platform", "darwin"),
        patch.object(run.socket, "if_nameindex", return_value=[(1, "en0"), (2, "utun4")]),
        patch.object(
            run.subprocess,
            "run",
            return_value=subprocess.CompletedProcess([], 0, stdout="192.168.1.229\n"),
        ) as command,
    ):
        assert run.local_ip() == "192.168.1.229"
        assert command.call_args.args[0][-1] == "en0"
