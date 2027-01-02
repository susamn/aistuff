#!/usr/bin/env python3
"""Batch-update media tags with mutagen.

stdout: one line per file acted on (data)   stderr: progress and diagnostics
exit 0 all updated · 1 some failed · 2 cannot run

Uses mutagen (patches the tag block in place) rather than ffmpeg's
`-c copy -metadata` remux: that pattern was found to silently truncate a
real file's audio to a few seconds while ffmpeg still reported success
(exit 0) on a file with an unusual mp3 frame structure. mutagen never
touches audio data - verified byte-identical audio before/after, including
past the trailing ID3v1 tag mutagen also updates for player compatibility.
"""
import json
import os
import sys

try:
    from mutagen import File as MutagenFile
except ImportError:
    def update_tags(base_path, mapping_file):
        print('{"status":"error","reason":"mutagen not found",'
              '"remedy":"pip install --user mutagen"}')
        return 2
else:
    def update_tags(base_path, mapping_file):
        try:
            with open(mapping_file) as f:
                files_to_tags = json.load(f)
        except Exception as e:
            print(f'{{"status":"error","reason":"cannot read mapping: {e}"}}')
            return 2

        updated, failed = 0, 0
        for filename, tags in files_to_tags.items():
            file_path = os.path.join(base_path, filename)
            if not os.path.exists(file_path):
                print(f"missing\t{filename}\tno such file")
                failed += 1
                continue

            if isinstance(tags, str):
                tag_dict = {"artist": tags}
            elif isinstance(tags, dict):
                tag_dict = tags
            else:
                print(f"skipped\t{filename}\tunsupported mapping type")
                failed += 1
                continue
            applied = ",".join(f"{k}={v}" for k, v in tag_dict.items())

            print(f"tagging {filename}", file=sys.stderr)
            try:
                audio = MutagenFile(file_path, easy=True)
                if audio is None:
                    raise ValueError("unrecognized or unsupported audio format")
                for key, value in tag_dict.items():
                    audio[key] = str(value)
                audio.save()
                print(f"updated\t{filename}\t{applied}")
                updated += 1
            except Exception as e:
                print(f"failed\t{filename}\t{e}")
                failed += 1

        print(f"— {updated} updated, {failed} failed", file=sys.stderr)
        return 1 if failed else 0


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("usage: batch-tagger.py <directory> <mapping_json>", file=sys.stderr)
        sys.exit(2)
    sys.exit(update_tags(sys.argv[1], sys.argv[2]))
