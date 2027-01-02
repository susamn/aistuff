"""Shared fixtures for the music-tagger skill's tests."""
import importlib.util
import shutil
import subprocess
from pathlib import Path

import pytest

SCRIPTS = Path(__file__).resolve().parent.parent / "scripts"
_FIXTURE_DIR = Path(__file__).resolve().parent / "_fixture_audio"


def import_script(name):
    path = SCRIPTS / name
    modname = name.replace("-", "_").replace(".py", "")
    spec = importlib.util.spec_from_file_location(modname, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def _make_silent(path, codec):
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-y", "-v", "error", "-f", "lavfi",
         "-i", "anullsrc=r=8000:cl=mono", "-t", "1", "-c:a", codec, str(path)],
        check=True,
    )


@pytest.fixture(scope="session")
def _mp3_master():
    p = _FIXTURE_DIR / "master.mp3"
    if not p.exists():
        _make_silent(p, "libmp3lame")
    return p


@pytest.fixture(scope="session")
def _m4a_master():
    p = _FIXTURE_DIR / "master.m4a"
    if not p.exists():
        _make_silent(p, "aac")
    return p


@pytest.fixture
def tiny_mp3(tmp_path, _mp3_master):
    dest = tmp_path / "song1.mp3"
    shutil.copy(_mp3_master, dest)
    return dest


@pytest.fixture
def tiny_m4a(tmp_path, _m4a_master):
    dest = tmp_path / "song1.m4a"
    shutil.copy(_m4a_master, dest)
    return dest
