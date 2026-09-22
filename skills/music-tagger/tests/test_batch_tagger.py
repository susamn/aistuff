"""scripts/batch-tagger.py: update_tags() via mutagen, not ffmpeg.

See SKILL.md and the module docstring for why: ffmpeg's -c copy -metadata
remux was found to silently truncate a real file's audio while reporting
success, on a file with an unusual mp3 frame structure.
"""
import json

from conftest import import_script

bt = import_script("batch-tagger.py")


def _read(path, key):
    from mutagen import File as MutagenFile
    return MutagenFile(path, easy=True).get(key)


def test_bare_string_mapping_sets_artist(tmp_path, tiny_mp3):
    mapping = tmp_path / "mapping.json"
    mapping.write_text(json.dumps({tiny_mp3.name: "Some Artist"}))

    code = bt.update_tags(str(tmp_path), str(mapping))

    assert code == 0
    assert _read(tiny_mp3, "artist") == ["Some Artist"]


def test_dict_mapping_sets_multiple_tags(tmp_path, tiny_mp3):
    mapping = tmp_path / "mapping.json"
    mapping.write_text(json.dumps(
        {tiny_mp3.name: {"artist": "A", "album": "B"}}))

    code = bt.update_tags(str(tmp_path), str(mapping))

    assert code == 0
    assert _read(tiny_mp3, "artist") == ["A"]
    assert _read(tiny_mp3, "album") == ["B"]


def test_preserves_other_existing_tags(tmp_path, tiny_mp3):
    from mutagen import File as MutagenFile
    audio = MutagenFile(tiny_mp3, easy=True)
    audio["title"] = "Original Title"
    audio.save()

    mapping = tmp_path / "mapping.json"
    mapping.write_text(json.dumps({tiny_mp3.name: "New Artist"}))
    bt.update_tags(str(tmp_path), str(mapping))

    assert _read(tiny_mp3, "title") == ["Original Title"]
    assert _read(tiny_mp3, "artist") == ["New Artist"]


def test_does_not_touch_audio_bytes(tmp_path, tiny_mp3):
    from mutagen.id3 import ID3
    import hashlib

    def true_audio_md5(path):
        id3 = ID3(path)
        data = path.read_bytes()
        end = len(data)
        if data[-128:-125] == b"TAG":
            end -= 128
        return hashlib.md5(data[id3.size:end]).hexdigest()

    before = true_audio_md5(tiny_mp3)
    mapping = tmp_path / "mapping.json"
    mapping.write_text(json.dumps({tiny_mp3.name: "Artist"}))
    bt.update_tags(str(tmp_path), str(mapping))
    after = true_audio_md5(tiny_mp3)

    assert before == after


def test_missing_file_reported_not_crashed(tmp_path):
    mapping = tmp_path / "mapping.json"
    mapping.write_text(json.dumps({"does-not-exist.mp3": "Artist"}))

    code = bt.update_tags(str(tmp_path), str(mapping))

    assert code == 1  # some failed


def test_unsupported_mapping_type_reported(tmp_path, tiny_mp3):
    mapping = tmp_path / "mapping.json"
    mapping.write_text(json.dumps({tiny_mp3.name: 12345}))

    code = bt.update_tags(str(tmp_path), str(mapping))

    assert code == 1


def test_bad_mapping_json_cannot_run(tmp_path):
    mapping = tmp_path / "mapping.json"
    mapping.write_text("not json")

    code = bt.update_tags(str(tmp_path), str(mapping))

    assert code == 2  # cannot run
