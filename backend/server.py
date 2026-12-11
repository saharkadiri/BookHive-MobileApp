"""BookHive Sprint 1 REST API Server (stdlib HTTP + SQLite + FCM dispatch)."""

from __future__ import annotations

import json
import os
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import Any
from urllib.parse import urlparse

from db import BookHiveBackendDB


def _send_fcm_if_configured(token: str, title: str, body: str, data: dict[str, Any]) -> str:
    """Dispatch a real FCM push using the configured server key."""
    server_key = os.environ.get("FCM_SERVER_KEY", "").strip()
    if not server_key:
        raise RuntimeError("FCM_SERVER_KEY is not configured.")
    if not token or token.startswith("dev-local-"):
        raise ValueError("A real FCM registration token is required.")

    req = urllib.request.Request(
        "https://fcm.googleapis.com/fcm/send",
        data=json.dumps(
            {
                "to": token,
                "notification": {"title": title, "body": body},
                "data": {k: str(v) for k, v in data.items()},
            }
        ).encode("utf-8"),
        headers={
            "Authorization": f"key={server_key}",
            "Content-Type": "application/json",
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=5) as resp:
            return f"fcm_sent_{resp.status}"
    except urllib.error.URLError as exc:
        raise RuntimeError(f"FCM delivery failed: {exc.reason}") from exc


class BookHiveHandler(BaseHTTPRequestHandler):
    db: BookHiveBackendDB

    def log_message(self, format: str, *args: Any) -> None:
        if os.environ.get("BOOKHIVE_QUIET_LOGS") != "1":
            super().log_message(format, *args)

    def _send_json(self, status: int, payload: Any) -> None:
        raw = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
        self.end_headers()
        self.wfile.write(raw)

    def _read_json(self) -> dict[str, Any]:
        length = int(self.headers.get("Content-Length", "0") or 0)
        if length <= 0:
            return {}
        raw = self.rfile.read(length).decode("utf-8")
        if not raw.strip():
            return {}
        data = json.loads(raw)
        if not isinstance(data, dict):
            raise ValueError("JSON body must be an object.")
        return data

    def do_OPTIONS(self) -> None:
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type, Authorization")
        self.end_headers()

    def do_GET(self) -> None:
        path = urlparse(self.path).path.rstrip("/") or "/"
        parts = [p for p in path.split("/") if p]
        try:
            if path == "/health":
                self._send_json(
                    200,
                    {
                        "status": "ok",
                        "service": "bookhive-sprint1-api",
                        "dbPath": self.db.db_path,
                    },
                )
            elif path == "/api/books":
                self._send_json(200, {"books": self.db.get_books()})
            elif len(parts) == 3 and parts[:2] == ["api", "books"]:
                book = self.db.get_book_by_id(parts[2])
                if book is None:
                    self._send_json(404, {"error": "Book not found"})
                else:
                    self._send_json(200, {"book": book})
            elif path == "/api/readers":
                self._send_json(200, {"readers": self.db.get_readers()})
            elif len(parts) == 3 and parts[:2] == ["api", "readers"]:
                reader = self.db.get_reader_by_id(parts[2])
                if reader is None:
                    self._send_json(404, {"error": "Reader not found"})
                else:
                    self._send_json(200, {"reader": reader})
            elif path == "/api/library":
                self._send_json(200, {"entries": self.db.get_library()})
            elif path == "/api/listings":
                self._send_json(200, {"listings": self.db.get_listings()})
            elif path == "/api/posts":
                self._send_json(200, {"posts": self.db.get_posts()})
            elif path == "/api/notifications":
                self._send_json(200, {"notifications": self.db.get_notifications()})
            elif path == "/api/fcm/tokens":
                self._send_json(200, {"tokens": self.db.get_fcm_tokens()})
            elif path == "/api/sync":
                self._send_json(200, self.db.snapshot())
            else:
                self._send_json(404, {"error": f"Unknown endpoint: {path}"})
        except Exception as exc:
            self._send_json(500, {"error": str(exc)})

    def do_POST(self) -> None:
        path = urlparse(self.path).path.rstrip("/") or "/"
        parts = [p for p in path.split("/") if p]
        try:
            body = self._read_json()

            if path == "/api/auth/login":
                user = self.db.login(body.get("email", ""), body.get("password", ""))
                self._send_json(200, {"user": user, "message": "Welcome back to BookHive!"})
            elif path == "/api/auth/signup":
                user = self.db.signup(
                    body.get("fullName", ""),
                    body.get("email", ""),
                    body.get("phone", ""),
                    body.get("password", ""),
                )
                self._send_json(201, {"user": user, "message": "Account created successfully!"})
            elif len(parts) == 4 and parts[:2] == ["api", "books"] and parts[3] == "rate":
                book = self.db.rate_book(parts[2], int(body["rating"]))
                self._send_json(200, {"book": book})
            elif len(parts) == 4 and parts[:2] == ["api", "books"] and parts[3] == "reviews":
                book = self.db.add_review(
                    parts[2],
                    body.get("authorName", ""),
                    body.get("authorInitials", ""),
                    body.get("city", ""),
                    int(body["rating"]),
                    body.get("comment", ""),
                )
                self._send_json(201, {"book": book})
            elif len(parts) == 4 and parts[:2] == ["api", "library"] and parts[3] == "notes":
                entries = self.db.add_note(
                    parts[2], body.get("pageNumber"), body.get("text", "")
                )
                self._send_json(201, {"entries": entries})
            elif path == "/api/listings":
                listing = self.db.add_listing(body)
                self._send_json(201, {"listing": listing})
            elif path == "/api/posts":
                post = self.db.create_post(body)
                self._send_json(201, {"post": post})
            elif len(parts) == 4 and parts[:2] == ["api", "posts"] and parts[3] == "like":
                post = self.db.toggle_like(parts[2])
                self._send_json(200, {"post": post})
            elif len(parts) == 4 and parts[:2] == ["api", "posts"] and parts[3] == "comments":
                post = self.db.add_post_comment(
                    parts[2],
                    body.get("authorName", ""),
                    body.get("authorInitials", ""),
                    body.get("text", ""),
                )
                self._send_json(201, {"post": post})
            elif path == "/api/notifications/read-all":
                items = self.db.mark_all_notifications_read()
                self._send_json(200, {"notifications": items})
            elif len(parts) == 4 and parts[:2] == ["api", "notifications"] and parts[3] == "read":
                items = self.db.mark_notification_read(parts[2])
                self._send_json(200, {"notifications": items})
            elif path == "/api/fcm/register":
                token = str(body.get("token", "")).strip()
                if not token:
                    raise ValueError("FCM token is required")
                record = self.db.register_fcm_token(
                    token=token,
                    user_id=str(body.get("userId", "")),
                    platform=str(body.get("platform", "android")),
                    device_label=str(body.get("deviceLabel", "")),
                )
                self._send_json(200, {"registered": record, "message": "Device token registered"})
            elif path == "/api/fcm/test-push":
                tokens = self.db.get_fcm_tokens()
                target_token = str(body.get("token") or (tokens[0]["token"] if tokens else ""))
                if not target_token:
                    raise ValueError("A registered FCM token is required.")
                title = str(body.get("title", "")).strip()
                msg_body = str(body.get("body", "")).strip()
                if not title or not msg_body:
                    raise ValueError("A notification title and body are required.")
                payload = body.get("data") if isinstance(body.get("data"), dict) else {}
                status = _send_fcm_if_configured(target_token, title, msg_body, payload)
                result = self.db.record_push_and_notification(
                    target_token, title, msg_body, payload, status
                )
                self._send_json(200, {"push": result, "notifications": self.db.get_notifications()})
            elif path == "/api/sync":
                # Apply any queued mutations sent by the offline-first client
                mutations = body.get("mutations", [])
                applied = 0
                if isinstance(mutations, list):
                    for m in mutations:
                        if not isinstance(m, dict):
                            continue
                        kind = m.get("type")
                        data = m.get("payload") or {}
                        if kind == "library_status" and m.get("bookId"):
                            self.db.upsert_library_entry(m["bookId"], data)
                            applied += 1
                        elif kind == "listing_create":
                            self.db.add_listing(data)
                            applied += 1
                        elif kind == "post_create":
                            self.db.create_post(data)
                            applied += 1
                snap = self.db.snapshot()
                snap["appliedMutations"] = applied
                self._send_json(200, snap)
            else:
                self._send_json(404, {"error": f"Unknown endpoint: {path}"})
        except ValueError as exc:
            self._send_json(400, {"error": str(exc)})
        except LookupError as exc:
            self._send_json(404, {"error": str(exc)})
        except Exception as exc:
            self._send_json(500, {"error": str(exc)})

    def do_PUT(self) -> None:
        path = urlparse(self.path).path.rstrip("/") or "/"
        parts = [p for p in path.split("/") if p]
        try:
            body = self._read_json()
            if path == "/api/auth/profile":
                user = self.db.update_profile(body)
                self._send_json(200, {"user": user})
            elif len(parts) == 3 and parts[:2] == ["api", "library"]:
                entries = self.db.upsert_library_entry(parts[2], body)
                self._send_json(200, {"entries": entries})
            elif len(parts) == 5 and parts[:2] == ["api", "library"] and parts[3] == "notes":
                entries = self.db.edit_note(
                    parts[2], parts[4], body.get("pageNumber"), body.get("text", "")
                )
                self._send_json(200, {"entries": entries})
            elif len(parts) == 3 and parts[:2] == ["api", "listings"]:
                listing = self.db.update_listing(parts[2], body)
                self._send_json(200, {"listing": listing})
            elif len(parts) == 3 and parts[:2] == ["api", "posts"]:
                post = self.db.edit_post(parts[2], body)
                self._send_json(200, {"post": post})
            else:
                self._send_json(404, {"error": f"Unknown endpoint: {path}"})
        except ValueError as exc:
            self._send_json(400, {"error": str(exc)})
        except LookupError as exc:
            self._send_json(404, {"error": str(exc)})
        except Exception as exc:
            self._send_json(500, {"error": str(exc)})

    def do_DELETE(self) -> None:
        path = urlparse(self.path).path.rstrip("/") or "/"
        parts = [p for p in path.split("/") if p]
        try:
            if len(parts) == 3 and parts[:2] == ["api", "library"]:
                entries = self.db.remove_library_entry(parts[2])
                self._send_json(200, {"entries": entries})
            elif len(parts) == 5 and parts[:2] == ["api", "library"] and parts[3] == "notes":
                entries = self.db.delete_note(parts[2], parts[4])
                self._send_json(200, {"entries": entries})
            elif len(parts) == 3 and parts[:2] == ["api", "listings"]:
                self.db.delete_listing(parts[2])
                self._send_json(200, {"deleted": True})
            elif len(parts) == 3 and parts[:2] == ["api", "posts"]:
                self.db.delete_post(parts[2])
                self._send_json(200, {"deleted": True})
            else:
                self._send_json(404, {"error": f"Unknown endpoint: {path}"})
        except Exception as exc:
            self._send_json(500, {"error": str(exc)})


def create_server(host: str = "0.0.0.0", port: int = 8000, db_path: str | None = None) -> ThreadingHTTPServer:
    db = BookHiveBackendDB(db_path=db_path) if db_path else BookHiveBackendDB()

    class _BoundHandler(BookHiveHandler):
        pass

    _BoundHandler.db = db
    return ThreadingHTTPServer((host, port), _BoundHandler)


if __name__ == "__main__":
    host = os.environ.get("BOOKHIVE_HOST", "0.0.0.0")
    port = int(os.environ.get("BOOKHIVE_PORT", "8000"))
    server = create_server(host=host, port=port)
    print(f"BookHive Sprint 1 API listening on http://{host}:{port} (DB: {BookHiveHandler.db.db_path if hasattr(BookHiveHandler, 'db') else 'bookhive_backend.db'})")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\nShutting down BookHive Sprint 1 API.")
        server.server_close()
