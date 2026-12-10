"""Automated integration tests for the BookHive Sprint 1 REST API."""

from __future__ import annotations

import json
import os
import tempfile
import threading
import unittest
import urllib.request

from server import create_server


class BookHiveApiTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        os.environ["BOOKHIVE_QUIET_LOGS"] = "1"
        cls._tmp = tempfile.TemporaryDirectory()
        cls.db_path = os.path.join(cls._tmp.name, "test_bookhive.db")
        cls.server = create_server(host="127.0.0.1", port=0, db_path=cls.db_path)
        cls.port = cls.server.server_address[1]
        cls.base_url = f"http://127.0.0.1:{cls.port}"
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls) -> None:
        cls.server.shutdown()
        cls.server.server_close()
        cls._tmp.cleanup()

    def _req(self, method: str, path: str, body: dict | None = None) -> tuple[int, dict]:
        data = json.dumps(body).encode("utf-8") if body is not None else None
        headers = {"Content-Type": "application/json"} if body is not None else {}
        req = urllib.request.Request(
            f"{self.base_url}{path}", data=data, headers=headers, method=method
        )
        with urllib.request.urlopen(req, timeout=5) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))

    def test_health_and_seed_snapshot(self) -> None:
        status, health = self._req("GET", "/health")
        self.assertEqual(status, 200)
        self.assertEqual(health["status"], "ok")

        status, books_res = self._req("GET", "/api/books")
        self.assertEqual(status, 200)
        self.assertGreaterEqual(len(books_res["books"]), 14)

    def test_auth_login_and_profile_update(self) -> None:
        status, res = self._req(
            "POST",
            "/api/auth/login",
            {"email": "lina.noui@bookhive.dz", "password": "bookhive123"},
        )
        self.assertEqual(status, 200)
        self.assertEqual(res["user"]["id"], "u_lina")

        status, updated = self._req(
            "PUT",
            "/api/auth/profile",
            {"id": "u_lina", "fullName": "Lina Noui", "bio": "Sprint 1 API reader"},
        )
        self.assertEqual(status, 200)
        self.assertEqual(updated["user"]["bio"], "Sprint 1 API reader")

    def test_library_progress_and_notes_crud(self) -> None:
        status, res = self._req(
            "PUT",
            "/api/library/b_midnight",
            {"status": "reading", "currentPage": 150},
        )
        self.assertEqual(status, 200)
        midnight = next(e for e in res["entries"] if e["book"]["id"] == "b_midnight")
        self.assertEqual(midnight["currentPage"], 150)

        status, res = self._req(
            "POST",
            "/api/library/b_midnight/notes",
            {"pageNumber": 150, "text": "Great chapter!"},
        )
        self.assertEqual(status, 201)
        midnight = next(e for e in res["entries"] if e["book"]["id"] == "b_midnight")
        self.assertTrue(any(n["text"] == "Great chapter!" for n in midnight["notes"]))

    def test_store_listing_and_community_post_crud(self) -> None:
        status, created = self._req(
            "POST",
            "/api/listings",
            {
                "bookId": "b_circe",
                "title": "Circe",
                "author": "Madeline Miller",
                "description": "Hardcover copy",
                "genre": "Fantasy",
                "condition": "Like new",
                "type": "sale",
                "priceDa": 1600,
                "sellerId": "u_lina",
            },
        )
        self.assertEqual(status, 201)
        listing_id = created["listing"]["id"]

        status, deleted = self._req("DELETE", f"/api/listings/{listing_id}")
        self.assertEqual(status, 200)
        self.assertTrue(deleted["deleted"])

        status, post_res = self._req(
            "POST",
            "/api/posts",
            {"authorId": "u_lina", "authorName": "Lina Noui", "authorInitials": "LN", "text": "Hello Hive!"},
        )
        self.assertEqual(status, 201)
        post_id = post_res["post"]["id"]

        status, liked = self._req("POST", f"/api/posts/{post_id}/like", {})
        self.assertEqual(status, 200)
        self.assertEqual(liked["post"]["likesCount"], 1)

    def test_fcm_register_and_test_push_and_sync(self) -> None:
        status, reg = self._req(
            "POST",
            "/api/fcm/register",
            {"token": "dev-local-pixel7", "userId": "u_lina", "platform": "android"},
        )
        self.assertEqual(status, 200)
        self.assertEqual(reg["registered"]["token"], "dev-local-pixel7")

        status, push = self._req(
            "POST",
            "/api/fcm/test-push",
            {"token": "dev-local-pixel7", "title": "BookHive Demo", "body": "Sprint 1 Push OK"},
        )
        self.assertEqual(status, 200)
        self.assertEqual(push["push"]["title"], "BookHive Demo")
        self.assertTrue(any(n["actorName"] == "BookHive Demo" for n in push["notifications"]))

        status, sync_res = self._req("POST", "/api/sync", {"mutations": []})
        self.assertEqual(status, 200)
        self.assertIn("books", sync_res)
        self.assertIn("notifications", sync_res)


if __name__ == "__main__":
    unittest.main()
