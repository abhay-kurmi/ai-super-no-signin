"""Streaming file upload service supporting large resumable video uploads up to 2 GB."""
from __future__ import annotations

import hashlib
import json
import shutil
import uuid
from pathlib import Path

from fastapi import HTTPException, UploadFile

from app.core.config import settings
from app.core.security import sanitize_filename

STREAM_READ_SIZE = 1024 * 1024  # 1 MB buffered read — never loads 2 GB into RAM


def init_chunked_upload(
    installation_id: str,
    filename: str,
    total_size: int,
    total_chunks: int,
    mime_type: str = "application/octet-stream",
) -> dict:
    if total_size <= 0 or total_size > settings.max_upload_bytes:
        raise HTTPException(
            status_code=413,
            detail=f"File size must be between 1 byte and {settings.max_upload_bytes} bytes (2 GB max).",
        )
    if total_chunks <= 0 or total_chunks > 2048:
        raise HTTPException(status_code=400, detail="total_chunks must be between 1 and 2048.")

    display_name, safe_name, category = sanitize_filename(filename)
    upload_id = uuid.uuid4().hex
    session_dir = Path(settings.upload_dir, "chunks", upload_id)
    session_dir.mkdir(parents=True, exist_ok=True)
    meta = {
        "upload_id": upload_id,
        "installation_id": installation_id,
        "display_name": display_name,
        "safe_name": safe_name,
        "category": category,
        "total_size": total_size,
        "total_chunks": total_chunks,
        "mime_type": mime_type,
        "received_chunks": [],
    }
    (session_dir / "meta.json").write_text(json.dumps(meta), encoding="utf-8")
    return meta


async def save_upload_chunk(upload_id: str, installation_id: str, chunk_index: int, chunk: UploadFile) -> dict:
    session_dir = Path(settings.upload_dir, "chunks", upload_id)
    meta_path = session_dir / "meta.json"
    if not meta_path.exists():
        raise HTTPException(status_code=404, detail="Upload session not found.")
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    if meta["installation_id"] != installation_id:
        raise HTTPException(status_code=403, detail="Upload session belongs to another installation.")
    if chunk_index < 0 or chunk_index >= meta["total_chunks"]:
        raise HTTPException(status_code=400, detail="Invalid chunk index.")

    part_path = session_dir / f"part_{chunk_index:05d}"
    written = 0
    with part_path.open("wb") as out:
        while True:
            buf = await chunk.read(STREAM_READ_SIZE)
            if not buf:
                break
            written += len(buf)
            if written > settings.chunk_max_bytes:
                out.close()
                part_path.unlink(missing_ok=True)
                raise HTTPException(status_code=413, detail="Chunk exceeds max chunk size.")
            out.write(buf)

    received = set(meta.get("received_chunks", []))
    received.add(chunk_index)
    meta["received_chunks"] = sorted(received)
    meta_path.write_text(json.dumps(meta), encoding="utf-8")
    return {"upload_id": upload_id, "chunk_index": chunk_index, "bytes_written": written, "received_chunks": meta["received_chunks"]}


def finalize_chunked_upload(upload_id: str, installation_id: str) -> dict:
    session_dir = Path(settings.upload_dir, "chunks", upload_id)
    meta_path = session_dir / "meta.json"
    if not meta_path.exists():
        raise HTTPException(status_code=404, detail="Upload session not found.")
    meta = json.loads(meta_path.read_text(encoding="utf-8"))
    if meta["installation_id"] != installation_id:
        raise HTTPException(status_code=403, detail="Upload session belongs to another installation.")
    expected = list(range(meta["total_chunks"]))
    if sorted(meta.get("received_chunks", [])) != expected:
        raise HTTPException(status_code=400, detail="Missing chunks; cannot finalize upload.")

    dest_path = Path(settings.upload_dir) / meta["safe_name"]
    digest = hashlib.sha256()
    total_bytes = 0
    with dest_path.open("wb") as out:
        for i in expected:
            part_path = session_dir / f"part_{i:05d}"
            with part_path.open("rb") as inp:
                while True:
                    buf = inp.read(STREAM_READ_SIZE)
                    if not buf:
                        break
                    total_bytes += len(buf)
                    if total_bytes > settings.max_upload_bytes:
                        out.close()
                        dest_path.unlink(missing_ok=True)
                        raise HTTPException(status_code=413, detail="Combined upload exceeds 2 GB limit.")
                    digest.update(buf)
                    out.write(buf)

    shutil.rmtree(session_dir, ignore_errors=True)
    return {
        "filename": meta["display_name"],
        "safe_name": meta["safe_name"],
        "category": meta["category"],
        "mime_type": meta["mime_type"],
        "size_bytes": total_bytes,
        "sha256": digest.hexdigest(),
        "storage_path": str(dest_path),
    }


async def save_single_upload(upload: UploadFile) -> dict:
    display_name, safe_name, category = sanitize_filename(upload.filename or "upload.txt")
    dest_path = Path(settings.upload_dir) / safe_name
    digest = hashlib.sha256()
    total_bytes = 0
    with dest_path.open("wb") as out:
        while True:
            buf = await upload.read(STREAM_READ_SIZE)
            if not buf:
                break
            total_bytes += len(buf)
            if total_bytes > settings.max_upload_bytes:
                out.close()
                dest_path.unlink(missing_ok=True)
                raise HTTPException(status_code=413, detail="File exceeds 2 GB max upload limit.")
            digest.update(buf)
            out.write(buf)
    return {
        "filename": display_name,
        "safe_name": safe_name,
        "category": category,
        "mime_type": upload.content_type or "application/octet-stream",
        "size_bytes": total_bytes,
        "sha256": digest.hexdigest(),
        "storage_path": str(dest_path),
    }
