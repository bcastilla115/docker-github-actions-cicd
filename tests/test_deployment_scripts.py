"""Test rollback control flow without AWS or Docker. Not an end-to-end deployment."""
import os
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).parents[1]
REPO = "ghcr.io/bcastilla115/docker-github-actions-cicd"
pytestmark = pytest.mark.skipif(
    not shutil.which("bash") or not shutil.which("flock"),
    reason="Bash/flock tests require Linux or WSL",
)


@pytest.fixture
def staging(tmp_path):
    scripts = tmp_path / "scripts"
    scripts.mkdir()
    for filename in ("common.sh", "deploy.sh", "rollback.sh"):
        shutil.copy(ROOT / "scripts" / filename, scripts)
    (tmp_path / "image-repository").write_text(REPO + "\n")
    (tmp_path / ".env").write_text("POSTGRES_PASSWORD=test-only\n")
    (tmp_path / "compose.staging.yaml").touch()
    smoke = scripts / "smoke-test.sh"
    smoke.write_text('#!/bin/bash\n[[ "$(cat simulated-host)" == db ]]\n')
    smoke.chmod(0o700)
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    docker = bin_dir / "docker"
    docker.write_text(
        '#!/bin/bash\n'
        'if [[ "$1" == compose && " $* " == *" up "* && "${@: -1}" == app ]]; then\n'
        '  printf "%s" "$IMAGE_REF" > simulated-image\n'
        '  printf "%s" "$APP_DATABASE_HOST" > simulated-host\n'
        'elif [[ "$1" == compose && " $* " == *" stop app " ]]; then\n'
        '  rm -f simulated-image simulated-host\n'
        'fi\nexit 0\n'
    )
    docker.chmod(0o700)
    env = os.environ.copy()
    env.update(APP_DIR=str(tmp_path), PATH=f"{bin_dir}:{env['PATH']}")
    return tmp_path, env


def release(char):
    return REPO + "@sha256:" + char * 64, char * 40


def deploy(staging, char, failure="false"):
    path, env = staging
    return subprocess.run(
        ["bash", str(path / "scripts/deploy.sh"), *release(char), failure],
        env=env, capture_output=True, text=True, check=False,
    )


def test_success_then_fault_restores_last_healthy(staging):
    path, _ = staging
    assert deploy(staging, "a").returncode == 0
    assert deploy(staging, "b").returncode == 0
    result = deploy(staging, "c", "true")
    assert result.returncode == 1
    assert "Rollback PASS" in result.stdout
    assert (path / "simulated-image").read_text() == release("b")[0]
    assert (path / "simulated-host").read_text() == "db"
    assert (path / "state/current").read_text().splitlines() == list(release("b"))
    assert (path / "state/previous").read_text().splitlines() == list(release("a"))


def test_first_failed_candidate_has_no_release(staging):
    path, _ = staging
    assert deploy(staging, "a", "true").returncode == 1
    assert not (path / "state/current").exists()
    assert not (path / "simulated-image").exists()


def test_manual_rollback(staging):
    path, env = staging
    assert deploy(staging, "a").returncode == 0
    assert deploy(staging, "b").returncode == 0
    result = subprocess.run(
        ["bash", str(path / "scripts/rollback.sh")],
        env=env, capture_output=True, text=True, check=False,
    )
    assert result.returncode == 0
    assert (path / "state/current").read_text().splitlines() == list(release("a"))
    assert (path / "simulated-image").read_text() == release("a")[0]


def test_invalid_image_rejected(staging):
    assert deploy(staging, "z").returncode == 2
