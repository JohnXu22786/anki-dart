# SPDX-License-Identifier: AGPL-3.0-or-later
"""Generate a disposable Core APKG or check the browser export with anki 26.11."""
from pathlib import Path
import sys
import tempfile

from anki.collection import Collection, ExportAnkiPackageOptions, ImportAnkiPackageRequest

with tempfile.TemporaryDirectory() as directory:
    col = Collection(str(Path(directory) / "collection.anki2"))
    try:
        target = str(Path(sys.argv[2]).resolve())
        if sys.argv[1] == "generate":
            col.media.write_data("core.mp3", b"test media")
            for name, front in [("Basic", "Core front"), ("Cloze", "Core {{c1::gap}}")]:
                note = col.new_note(col.models.by_name(name))
                note.fields[:2] = [front, "[sound:core.mp3]"]
                col.add_note(note, 1)
            col.export_anki_package(out_path=target, options=ExportAnkiPackageOptions(with_media=True), limit=None)
        elif sys.argv[1] == "check":
            req = ImportAnkiPackageRequest(package_path=target)
            req.options.SetInParent()
            col.import_anki_package(req)
            assert col.find_notes("web-search-marker")
            assert (Path(col.media.dir()) / "photo.png").read_bytes() == bytes([1,2,3])
        else:
            raise ValueError("use generate or check")
    finally:
        col.close()
