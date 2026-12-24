"""Penyimpanan objek untuk gambar struk terenkripsi dan berkas ekspor (PRD 5.1, PDP-07).

Antarmuka kecil agar adaptor S3 atau GCS dapat dipasang tanpa mengubah pemanggil. Hanya adaptor
`local` (folder di server) yang tersedia; konten yang masuk sudah dienkripsi oleh pemanggil.
"""

from pathlib import Path
from typing import Protocol

from app.core.config import get_settings


class ObjectStorage(Protocol):
    def put(self, key: str, data: bytes) -> None: ...
    def get(self, key: str) -> bytes: ...
    def delete(self, key: str) -> bool: ...
    def exists(self, key: str) -> bool: ...


class LocalDirStorage:
    def __init__(self, root: str | Path) -> None:
        self.root = Path(root).resolve()

    def _path(self, key: str) -> Path:
        path = (self.root / key).resolve()
        if self.root != path and self.root not in path.parents:
            raise ValueError("kunci objek di luar folder penyimpanan")
        return path

    def put(self, key: str, data: bytes) -> None:
        path = self._path(key)
        path.parent.mkdir(parents=True, exist_ok=True)
        tmp = path.with_suffix(path.suffix + ".tmp")
        tmp.write_bytes(data)
        tmp.replace(path)

    def get(self, key: str) -> bytes:
        return self._path(key).read_bytes()

    def delete(self, key: str) -> bool:
        path = self._path(key)
        if not path.exists():
            return False
        path.unlink()
        return True

    def exists(self, key: str) -> bool:
        return self._path(key).exists()


def get_storage() -> ObjectStorage:
    return LocalDirStorage(get_settings().storage_dir)
