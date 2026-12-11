"""SQLite persistence for the BookHive Sprint 1 REST API."""

from __future__ import annotations

from contextlib import contextmanager
import hashlib
import json
import os
import sqlite3
import time
from typing import Any, Iterator

DEFAULT_DB_PATH = os.environ.get(
    "BOOKHIVE_DB_PATH",
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "bookhive_backend.db"),
)


def _now_ms() -> int:
    return int(time.time() * 1000)


def _hash_password(password: str) -> str:
    return hashlib.sha256(password.encode("utf-8")).hexdigest()


class BookHiveBackendDB:
    """Thread-safe SQLite wrapper backing all BookHive Sprint 1 endpoints."""

    def __init__(self, db_path: str = DEFAULT_DB_PATH) -> None:
        self.db_path = db_path
        self._init_schema()

    @contextmanager
    def _connect(self) -> Iterator[sqlite3.Connection]:
        conn = sqlite3.connect(self.db_path, check_same_thread=False)
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA foreign_keys = ON;")
        try:
            yield conn
            conn.commit()
        except Exception:
            conn.rollback()
            raise
        finally:
            conn.close()

    def _init_schema(self) -> None:
        with self._connect() as conn:
            conn.executescript(
                """
                CREATE TABLE IF NOT EXISTS users (
                    id TEXT PRIMARY KEY,
                    full_name TEXT NOT NULL,
                    username TEXT NOT NULL,
                    email TEXT NOT NULL UNIQUE,
                    phone TEXT NOT NULL,
                    password_hash TEXT NOT NULL,
                    bio TEXT NOT NULL,
                    city TEXT NOT NULL,
                    member_since_year INTEGER NOT NULL,
                    favorite_genres_json TEXT NOT NULL,
                    seller_rating REAL NOT NULL,
                    seller_review_count INTEGER NOT NULL,
                    books_sold INTEGER NOT NULL,
                    response_rate TEXT NOT NULL,
                    avg_reply_time TEXT NOT NULL,
                    rating_breakdown_json TEXT NOT NULL,
                    recent_feedback_json TEXT NOT NULL,
                    yearly_goal_target INTEGER NOT NULL,
                    monthly_goal_target INTEGER NOT NULL,
                    updated_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS books (
                    id TEXT PRIMARY KEY,
                    title TEXT NOT NULL,
                    author TEXT NOT NULL,
                    description TEXT NOT NULL,
                    genre TEXT NOT NULL,
                    tags_json TEXT NOT NULL,
                    language TEXT NOT NULL,
                    year INTEGER NOT NULL,
                    pages INTEGER NOT NULL,
                    average_rating REAL NOT NULL,
                    rating_count INTEGER NOT NULL,
                    rating_breakdown_json TEXT NOT NULL,
                    lowest_price_da INTEGER,
                    badge_text TEXT,
                    cover_start_color INTEGER NOT NULL,
                    cover_end_color INTEGER NOT NULL,
                    cover_text_color INTEGER NOT NULL,
                    cover_top_label TEXT NOT NULL,
                    user_rating INTEGER,
                    updated_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS book_reviews (
                    id TEXT PRIMARY KEY,
                    book_id TEXT NOT NULL,
                    author_name TEXT NOT NULL,
                    author_initials TEXT NOT NULL,
                    city TEXT NOT NULL,
                    rating INTEGER NOT NULL,
                    comment TEXT NOT NULL,
                    time_ago TEXT NOT NULL,
                    created_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS library_entries (
                    book_id TEXT PRIMARY KEY,
                    user_id TEXT NOT NULL,
                    status TEXT NOT NULL,
                    current_page INTEGER NOT NULL,
                    custom_total_pages INTEGER,
                    chapter_label TEXT,
                    last_read_label TEXT,
                    finished_date_label TEXT,
                    personal_rating INTEGER,
                    updated_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS reading_notes (
                    id TEXT PRIMARY KEY,
                    book_id TEXT NOT NULL,
                    page_number INTEGER,
                    text TEXT NOT NULL,
                    date_label TEXT NOT NULL,
                    is_private INTEGER NOT NULL DEFAULT 1,
                    updated_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS listings (
                    id TEXT PRIMARY KEY,
                    book_id TEXT NOT NULL,
                    title TEXT NOT NULL,
                    author TEXT NOT NULL,
                    description TEXT NOT NULL,
                    genre TEXT NOT NULL,
                    condition TEXT NOT NULL,
                    format TEXT NOT NULL,
                    language TEXT NOT NULL,
                    type TEXT NOT NULL,
                    status TEXT NOT NULL,
                    price_da INTEGER,
                    exchange_note TEXT,
                    seller_id TEXT NOT NULL,
                    seller_name TEXT NOT NULL,
                    seller_username TEXT NOT NULL,
                    seller_city TEXT NOT NULL,
                    seller_phone TEXT NOT NULL,
                    seller_rating REAL NOT NULL,
                    seller_review_count INTEGER NOT NULL,
                    cover_start_color INTEGER NOT NULL,
                    cover_end_color INTEGER NOT NULL,
                    cover_text_color INTEGER NOT NULL,
                    updated_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS posts (
                    id TEXT PRIMARY KEY,
                    author_id TEXT NOT NULL,
                    author_name TEXT NOT NULL,
                    author_initials TEXT NOT NULL,
                    time_ago TEXT NOT NULL,
                    text TEXT NOT NULL,
                    tagged_book_id TEXT,
                    tagged_book_title TEXT,
                    has_photo_placeholder INTEGER NOT NULL DEFAULT 0,
                    photo_caption TEXT,
                    is_spoiler INTEGER NOT NULL DEFAULT 0,
                    likes_count INTEGER NOT NULL DEFAULT 0,
                    is_liked INTEGER NOT NULL DEFAULT 0,
                    updated_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS post_comments (
                    id TEXT PRIMARY KEY,
                    post_id TEXT NOT NULL,
                    author_name TEXT NOT NULL,
                    author_initials TEXT NOT NULL,
                    text TEXT NOT NULL,
                    time_ago TEXT NOT NULL,
                    created_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS notifications (
                    id TEXT PRIMARY KEY,
                    type TEXT NOT NULL,
                    group_label TEXT NOT NULL,
                    actor_initials TEXT NOT NULL,
                    actor_name TEXT NOT NULL,
                    body_prefix TEXT NOT NULL,
                    primary_bold TEXT,
                    middle_text TEXT,
                    secondary_bold TEXT,
                    body_suffix TEXT,
                    category_tag TEXT,
                    action_label TEXT,
                    contact_phone TEXT,
                    time_ago TEXT,
                    target_book_id TEXT,
                    target_listing_id TEXT,
                    proposal_note TEXT,
                    is_read INTEGER NOT NULL DEFAULT 0,
                    created_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS fcm_tokens (
                    token TEXT PRIMARY KEY,
                    user_id TEXT NOT NULL,
                    platform TEXT NOT NULL,
                    device_label TEXT NOT NULL,
                    updated_at INTEGER NOT NULL
                );

                CREATE TABLE IF NOT EXISTS push_log (
                    id TEXT PRIMARY KEY,
                    token TEXT NOT NULL,
                    title TEXT NOT NULL,
                    body TEXT NOT NULL,
                    payload_json TEXT NOT NULL,
                    status TEXT NOT NULL,
                    created_at INTEGER NOT NULL
                );
                """
            )

    # ---- Serialization helpers ----

    @staticmethod
    def _row_to_user(row: sqlite3.Row) -> dict[str, Any]:
        breakdown = {int(k): int(v) for k, v in json.loads(row["rating_breakdown_json"]).items()}
        return {
            "id": row["id"],
            "fullName": row["full_name"],
            "username": row["username"],
            "email": row["email"],
            "phone": row["phone"],
            "bio": row["bio"],
            "city": row["city"],
            "memberSinceYear": row["member_since_year"],
            "favoriteGenres": json.loads(row["favorite_genres_json"]),
            "sellerRating": row["seller_rating"],
            "sellerReviewCount": row["seller_review_count"],
            "booksSold": row["books_sold"],
            "responseRate": row["response_rate"],
            "avgReplyTime": row["avg_reply_time"],
            "ratingBreakdown": {str(k): v for k, v in breakdown.items()},
            "recentFeedback": json.loads(row["recent_feedback_json"]),
            "yearlyGoalTarget": row["yearly_goal_target"],
            "monthlyGoalTarget": row["monthly_goal_target"],
        }

    @staticmethod
    def _row_to_book(row: sqlite3.Row, reviews: list[dict[str, Any]]) -> dict[str, Any]:
        return {
            "id": row["id"],
            "title": row["title"],
            "author": row["author"],
            "description": row["description"],
            "genre": row["genre"],
            "tags": json.loads(row["tags_json"]),
            "language": row["language"],
            "year": row["year"],
            "pages": row["pages"],
            "averageRating": row["average_rating"],
            "ratingCount": row["rating_count"],
            "ratingBreakdown": json.loads(row["rating_breakdown_json"]),
            "lowestPriceDa": row["lowest_price_da"],
            "badgeText": row["badge_text"],
            "coverStartColor": row["cover_start_color"],
            "coverEndColor": row["cover_end_color"],
            "coverTextColor": row["cover_text_color"],
            "coverTopLabel": row["cover_top_label"],
            "userRating": row["user_rating"],
            "reviews": reviews,
        }

    @staticmethod
    def _row_to_listing(row: sqlite3.Row) -> dict[str, Any]:
        return {
            "id": row["id"],
            "bookId": row["book_id"],
            "title": row["title"],
            "author": row["author"],
            "description": row["description"],
            "genre": row["genre"],
            "condition": row["condition"],
            "format": row["format"],
            "language": row["language"],
            "type": row["type"],
            "status": row["status"],
            "priceDa": row["price_da"],
            "exchangeNote": row["exchange_note"],
            "sellerId": row["seller_id"],
            "sellerName": row["seller_name"],
            "sellerUsername": row["seller_username"],
            "sellerCity": row["seller_city"],
            "sellerPhone": row["seller_phone"],
            "sellerRating": row["seller_rating"],
            "sellerReviewCount": row["seller_review_count"],
            "coverStartColor": row["cover_start_color"],
            "coverEndColor": row["cover_end_color"],
            "coverTextColor": row["cover_text_color"],
        }

    # ---- Auth & Users ----

    def login(self, email: str, password: str) -> dict[str, Any]:
        clean_email = email.strip().lower()
        if not clean_email or len(password.strip()) < 4:
            raise ValueError("Please enter a valid email and password.")
        with self._connect() as conn:
            row = conn.execute(
                "SELECT * FROM users WHERE LOWER(email) = ? OR LOWER(username) = ?",
                (clean_email, clean_email),
            ).fetchone()
            if row is None or row["password_hash"] != _hash_password(password.strip()):
                raise ValueError("Invalid email or password.")
            return self._row_to_user(row)

    def signup(self, full_name: str, email: str, phone: str, password: str) -> dict[str, Any]:
        if len(full_name.strip()) < 2 or "@" not in email or len(password) < 4:
            raise ValueError("Invalid signup details.")
        clean_email = email.strip()
        handle = "".join(ch for ch in full_name.lower() if ch.isalnum()) or "reader"
        if len(handle) < 4:
            handle = handle.ljust(4, "x")
        now = _now_ms()
        user_id = f"u_{now}"
        clean_phone = phone.strip()
        with self._connect() as conn:
            existing = conn.execute(
                "SELECT * FROM users WHERE LOWER(email) = ?",
                (clean_email.lower(),),
            ).fetchone()
            if existing is not None:
                raise ValueError("An account with this email already exists.")
            conn.execute(
                """
                INSERT INTO users VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
                """,
                (
                    user_id,
                    full_name.strip(),
                    handle,
                    clean_email,
                    clean_phone,
                    _hash_password(password),
                    "",
                    "",
                    0,
                    json.dumps([]),
                    0.0,
                    0,
                    0,
                    "",
                    "",
                    json.dumps({}),
                    json.dumps([]),
                    24,
                    3,
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
            assert row is not None
            return self._row_to_user(row)

    def update_profile(self, payload: dict[str, Any]) -> dict[str, Any]:
        user_id = payload.get("id", "")
        if not user_id:
            raise ValueError("User ID is required.")
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
            if row is None:
                raise LookupError("User not found")
            conn.execute(
                """
                UPDATE users
                SET full_name = ?, bio = ?, phone = ?, city = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    payload.get("fullName", row["full_name"]).strip(),
                    payload.get("bio", row["bio"]).strip(),
                    payload.get("phone", row["phone"]).strip(),
                    payload.get("city", row["city"]).strip(),
                    _now_ms(),
                    user_id,
                ),
            )
            updated = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
            assert updated is not None
            return self._row_to_user(updated)

    def get_readers(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM users ORDER BY member_since_year ASC").fetchall()
            return [self._row_to_user(r) for r in rows]

    def get_reader_by_id(self, user_id: str) -> dict[str, Any] | None:
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM users WHERE id = ?", (user_id,)).fetchone()
            return self._row_to_user(row) if row else None

    # ---- Books & Reviews ----

    def get_books(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            book_rows = conn.execute("SELECT * FROM books").fetchall()
            review_rows = conn.execute(
                "SELECT * FROM book_reviews ORDER BY created_at DESC"
            ).fetchall()
            reviews_by_book: dict[str, list[dict[str, Any]]] = {}
            for r in review_rows:
                reviews_by_book.setdefault(r["book_id"], []).append(
                    {
                        "id": r["id"],
                        "bookId": r["book_id"],
                        "authorName": r["author_name"],
                        "authorInitials": r["author_initials"],
                        "city": r["city"],
                        "rating": r["rating"],
                        "comment": r["comment"],
                        "timeAgo": r["time_ago"],
                    }
                )
            return [self._row_to_book(b, reviews_by_book.get(b["id"], [])) for b in book_rows]

    def get_book_by_id(self, book_id: str) -> dict[str, Any] | None:
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM books WHERE id = ?", (book_id,)).fetchone()
            if row is None:
                return None
            reviews = [
                {
                    "id": r["id"],
                    "bookId": r["book_id"],
                    "authorName": r["author_name"],
                    "authorInitials": r["author_initials"],
                    "city": r["city"],
                    "rating": r["rating"],
                    "comment": r["comment"],
                    "timeAgo": r["time_ago"],
                }
                for r in conn.execute(
                    "SELECT * FROM book_reviews WHERE book_id = ? ORDER BY created_at DESC",
                    (book_id,),
                ).fetchall()
            ]
            return self._row_to_book(row, reviews)

    def rate_book(self, book_id: str, rating: int) -> dict[str, Any]:
        rating = max(1, min(5, int(rating)))
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM books WHERE id = ?", (book_id,)).fetchone()
            if row is None:
                raise LookupError("Book not found")
            had_rating = row["user_rating"] is not None
            new_count = row["rating_count"] if had_rating else row["rating_count"] + 1
            total_score = (row["average_rating"] * row["rating_count"]) - (row["user_rating"] or 0) + rating
            new_avg = round(total_score / max(1, new_count), 1)
            conn.execute(
                "UPDATE books SET user_rating = ?, rating_count = ?, average_rating = ?, updated_at = ? WHERE id = ?",
                (rating, new_count, new_avg, _now_ms(), book_id),
            )
        book = self.get_book_by_id(book_id)
        assert book is not None
        return book

    def add_review(
        self, book_id: str, author_name: str, author_initials: str, city: str, rating: int, comment: str
    ) -> dict[str, Any]:
        now = _now_ms()
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM books WHERE id = ?", (book_id,)).fetchone()
            if row is None:
                raise LookupError("Book not found")
            conn.execute(
                "INSERT INTO book_reviews VALUES (?,?,?,?,?,?,?,?,?)",
                (
                    f"rev_{now}",
                    book_id,
                    author_name,
                    author_initials,
                    city,
                    max(1, min(5, int(rating))),
                    comment.strip(),
                    "Just now",
                    now,
                ),
            )
            conn.execute(
                "UPDATE books SET user_rating = ?, updated_at = ? WHERE id = ?",
                (max(1, min(5, int(rating))), now, book_id),
            )
        book = self.get_book_by_id(book_id)
        assert book is not None
        return book

    # ---- Library & Notes ----

    def get_library(self) -> list[dict[str, Any]]:
        books_by_id = {b["id"]: b for b in self.get_books()}
        with self._connect() as conn:
            entries = conn.execute("SELECT * FROM library_entries ORDER BY updated_at DESC").fetchall()
            notes_rows = conn.execute("SELECT * FROM reading_notes ORDER BY updated_at DESC").fetchall()
            notes_by_book: dict[str, list[dict[str, Any]]] = {}
            for n in notes_rows:
                notes_by_book.setdefault(n["book_id"], []).append(
                    {
                        "id": n["id"],
                        "bookId": n["book_id"],
                        "pageNumber": n["page_number"],
                        "text": n["text"],
                        "dateLabel": n["date_label"],
                        "isPrivate": bool(n["is_private"]),
                    }
                )
            result = []
            for e in entries:
                book = books_by_id.get(e["book_id"])
                if book is None:
                    continue
                result.append(
                    {
                        "book": book,
                        "status": e["status"],
                        "currentPage": e["current_page"],
                        "customTotalPages": e["custom_total_pages"],
                        "chapterLabel": e["chapter_label"],
                        "lastReadLabel": e["last_read_label"],
                        "finishedDateLabel": e["finished_date_label"],
                        "personalRating": e["personal_rating"],
                        "notes": notes_by_book.get(e["book_id"], []),
                    }
                )
            return result

    def upsert_library_entry(self, book_id: str, payload: dict[str, Any]) -> list[dict[str, Any]]:
        now = _now_ms()
        with self._connect() as conn:
            existing = conn.execute(
                "SELECT * FROM library_entries WHERE book_id = ?", (book_id,)
            ).fetchone()
            book_row = conn.execute("SELECT pages, user_rating FROM books WHERE id = ?", (book_id,)).fetchone()
            if book_row is None:
                raise LookupError("Book not found")
            status = payload.get("status", existing["status"] if existing else "wantToRead")
            custom_total = payload.get(
                "customTotalPages",
                existing["custom_total_pages"] if existing else None,
            )
            total_pages = custom_total if (custom_total and custom_total > 0) else book_row["pages"]
            current_page = payload.get("currentPage")
            if current_page is None:
                if status == "finished":
                    current_page = total_pages
                elif existing is not None:
                    current_page = max(0, min(existing["current_page"], total_pages))
                else:
                    current_page = 1 if status == "reading" else 0
            else:
                current_page = max(0, min(int(current_page), total_pages))
                if total_pages > 0 and current_page >= total_pages:
                    status = "finished"

            chapter_label = payload.get(
                "chapterLabel",
                existing["chapter_label"] if existing else ("Chapter 1" if status == "reading" else None),
            )
            last_read_label = payload.get(
                "lastReadLabel",
                "Updated just now" if status == "reading" else (existing["last_read_label"] if existing else None),
            )
            finished_date_label = payload.get(
                "finishedDateLabel",
                "Today" if status == "finished" else (existing["finished_date_label"] if existing else None),
            )
            personal_rating = payload.get(
                "personalRating",
                book_row["user_rating"] or (existing["personal_rating"] if existing else 5),
            )

            conn.execute(
                """
                INSERT INTO library_entries (
                    book_id, user_id, status, current_page, custom_total_pages,
                    chapter_label, last_read_label, finished_date_label, personal_rating, updated_at
                ) VALUES (?,?,?,?,?,?,?,?,?,?)
                ON CONFLICT(book_id) DO UPDATE SET
                    status = excluded.status,
                    current_page = excluded.current_page,
                    custom_total_pages = excluded.custom_total_pages,
                    chapter_label = excluded.chapter_label,
                    last_read_label = excluded.last_read_label,
                    finished_date_label = excluded.finished_date_label,
                    personal_rating = excluded.personal_rating,
                    updated_at = excluded.updated_at
                """,
                (
                    book_id,
                    payload.get("userId", ""),
                    status,
                    current_page,
                    custom_total,
                    chapter_label,
                    last_read_label,
                    finished_date_label,
                    personal_rating,
                    now,
                ),
            )
        return self.get_library()

    def remove_library_entry(self, book_id: str) -> list[dict[str, Any]]:
        with self._connect() as conn:
            conn.execute("DELETE FROM reading_notes WHERE book_id = ?", (book_id,))
            conn.execute("DELETE FROM library_entries WHERE book_id = ?", (book_id,))
        return self.get_library()

    def add_note(self, book_id: str, page_number: int | None, text: str) -> list[dict[str, Any]]:
        now = _now_ms()
        with self._connect() as conn:
            conn.execute(
                "INSERT INTO reading_notes VALUES (?,?,?,?,?,?,?)",
                (f"note_{now}", book_id, page_number, text.strip(), "Just now", 1, now),
            )
        return self.get_library()

    def edit_note(
        self, book_id: str, note_id: str, page_number: int | None, text: str
    ) -> list[dict[str, Any]]:
        with self._connect() as conn:
            conn.execute(
                "UPDATE reading_notes SET page_number = ?, text = ?, date_label = ?, updated_at = ? WHERE id = ? AND book_id = ?",
                (page_number, text.strip(), "Edited just now", _now_ms(), note_id, book_id),
            )
        return self.get_library()

    def delete_note(self, book_id: str, note_id: str) -> list[dict[str, Any]]:
        with self._connect() as conn:
            conn.execute(
                "DELETE FROM reading_notes WHERE id = ? AND book_id = ?", (note_id, book_id)
            )
        return self.get_library()

    # ---- Store Listings ----

    def get_listings(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM listings ORDER BY updated_at DESC").fetchall()
            return [self._row_to_listing(r) for r in rows]

    def add_listing(self, payload: dict[str, Any]) -> dict[str, Any]:
        now = _now_ms()
        listing_id = payload.get("id") or f"l_{now}"
        with self._connect() as conn:
            conn.execute(
                """
                INSERT OR REPLACE INTO listings VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
                """,
                (
                    listing_id,
                    payload.get("bookId", ""),
                    payload["title"],
                    payload["author"],
                    payload["description"],
                    payload.get("genre", ""),
                    payload.get("condition", ""),
                    payload.get("format", ""),
                    payload.get("language", ""),
                    payload.get("type", "sale"),
                    payload.get("status", "available"),
                    payload.get("priceDa"),
                    payload.get("exchangeNote"),
                    payload.get("sellerId", ""),
                    payload.get("sellerName", ""),
                    payload.get("sellerUsername", ""),
                    payload.get("sellerCity", ""),
                    payload.get("sellerPhone", ""),
                    float(payload.get("sellerRating", 0)),
                    int(payload.get("sellerReviewCount", 0)),
                    int(payload.get("coverStartColor", 0xFFD9958F)),
                    int(payload.get("coverEndColor", 0xFFB56B65)),
                    int(payload.get("coverTextColor", 0xFF2B1412)),
                    now,
                ),
            )
            row = conn.execute("SELECT * FROM listings WHERE id = ?", (listing_id,)).fetchone()
            assert row is not None
            return self._row_to_listing(row)

    def update_listing(self, listing_id: str, payload: dict[str, Any]) -> dict[str, Any]:
        with self._connect() as conn:
            existing = conn.execute("SELECT * FROM listings WHERE id = ?", (listing_id,)).fetchone()
            if existing is None:
                raise LookupError("Listing not found")
            conn.execute(
                """
                UPDATE listings
                SET description = ?, condition = ?, price_da = ?, exchange_note = ?, status = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    payload.get("description", existing["description"]),
                    payload.get("condition", existing["condition"]),
                    payload.get("priceDa", existing["price_da"]),
                    payload.get("exchangeNote", existing["exchange_note"]),
                    payload.get("status", existing["status"]),
                    _now_ms(),
                    listing_id,
                ),
            )
            row = conn.execute("SELECT * FROM listings WHERE id = ?", (listing_id,)).fetchone()
            assert row is not None
            return self._row_to_listing(row)

    def delete_listing(self, listing_id: str) -> None:
        with self._connect() as conn:
            conn.execute("DELETE FROM listings WHERE id = ?", (listing_id,))

    # ---- Community Posts ----

    def _hydrate_posts(self, conn: sqlite3.Connection, post_rows: list[sqlite3.Row]) -> list[dict[str, Any]]:
        comments_rows = conn.execute(
            "SELECT * FROM post_comments ORDER BY created_at ASC"
        ).fetchall()
        comments_by_post: dict[str, list[dict[str, Any]]] = {}
        for c in comments_rows:
            comments_by_post.setdefault(c["post_id"], []).append(
                {
                    "id": c["id"],
                    "authorName": c["author_name"],
                    "authorInitials": c["author_initials"],
                    "text": c["text"],
                    "timeAgo": c["time_ago"],
                }
            )
        return [
            {
                "id": p["id"],
                "authorId": p["author_id"],
                "authorName": p["author_name"],
                "authorInitials": p["author_initials"],
                "timeAgo": p["time_ago"],
                "text": p["text"],
                "taggedBookId": p["tagged_book_id"],
                "taggedBookTitle": p["tagged_book_title"],
                "hasPhotoPlaceholder": bool(p["has_photo_placeholder"]),
                "photoCaption": p["photo_caption"],
                "isSpoiler": bool(p["is_spoiler"]),
                "likesCount": p["likes_count"],
                "isLiked": bool(p["is_liked"]),
                "comments": comments_by_post.get(p["id"], []),
            }
            for p in post_rows
        ]

    def get_posts(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM posts ORDER BY updated_at DESC").fetchall()
            return self._hydrate_posts(conn, rows)

    def create_post(self, payload: dict[str, Any]) -> dict[str, Any]:
        now = _now_ms()
        post_id = payload.get("id") or f"p_{now}"
        has_photo = 1 if payload.get("hasPhoto", False) else 0
        with self._connect() as conn:
            conn.execute(
                "INSERT INTO posts VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                (
                    post_id,
                    payload.get("authorId", ""),
                    payload.get("authorName", ""),
                    payload.get("authorInitials", ""),
                    "Just now · You",
                    payload["text"].strip(),
                    payload.get("taggedBookId"),
                    payload.get("taggedBookTitle"),
                    has_photo,
                    payload.get("photoCaption") if has_photo else None,
                    1 if payload.get("isSpoiler", False) else 0,
                    0,
                    0,
                    now,
                ),
            )
            rows = conn.execute("SELECT * FROM posts WHERE id = ?", (post_id,)).fetchall()
            return self._hydrate_posts(conn, rows)[0]

    def edit_post(self, post_id: str, payload: dict[str, Any]) -> dict[str, Any]:
        with self._connect() as conn:
            old = conn.execute("SELECT * FROM posts WHERE id = ?", (post_id,)).fetchone()
            if old is None:
                raise LookupError("Post not found")
            has_photo = (
                (1 if payload["hasPhoto"] else 0)
                if "hasPhoto" in payload
                else old["has_photo_placeholder"]
            )
            is_spoiler = (
                (1 if payload["isSpoiler"] else 0)
                if "isSpoiler" in payload
                else old["is_spoiler"]
            )
            conn.execute(
                """
                UPDATE posts
                SET text = ?, tagged_book_id = ?, tagged_book_title = ?,
                    has_photo_placeholder = ?, photo_caption = ?, is_spoiler = ?, updated_at = ?
                WHERE id = ?
                """,
                (
                    payload.get("text", old["text"]).strip(),
                    payload.get("taggedBookId", old["tagged_book_id"]),
                    payload.get("taggedBookTitle", old["tagged_book_title"]),
                    has_photo,
                    payload.get("photoCaption", old["photo_caption"]) if has_photo else None,
                    is_spoiler,
                    _now_ms(),
                    post_id,
                ),
            )
            rows = conn.execute("SELECT * FROM posts WHERE id = ?", (post_id,)).fetchall()
            return self._hydrate_posts(conn, rows)[0]

    def delete_post(self, post_id: str) -> None:
        with self._connect() as conn:
            conn.execute("DELETE FROM post_comments WHERE post_id = ?", (post_id,))
            conn.execute("DELETE FROM posts WHERE id = ?", (post_id,))

    def toggle_like(self, post_id: str) -> dict[str, Any]:
        with self._connect() as conn:
            old = conn.execute("SELECT * FROM posts WHERE id = ?", (post_id,)).fetchone()
            if old is None:
                raise LookupError("Post not found")
            next_liked = 0 if old["is_liked"] else 1
            next_count = max(0, old["likes_count"] + (1 if next_liked else -1))
            conn.execute(
                "UPDATE posts SET is_liked = ?, likes_count = ? WHERE id = ?",
                (next_liked, next_count, post_id),
            )
            rows = conn.execute("SELECT * FROM posts WHERE id = ?", (post_id,)).fetchall()
            return self._hydrate_posts(conn, rows)[0]

    def add_post_comment(
        self, post_id: str, author_name: str, author_initials: str, text: str
    ) -> dict[str, Any]:
        now = _now_ms()
        with self._connect() as conn:
            old = conn.execute("SELECT * FROM posts WHERE id = ?", (post_id,)).fetchone()
            if old is None:
                raise LookupError("Post not found")
            conn.execute(
                "INSERT INTO post_comments VALUES (?,?,?,?,?,?,?)",
                (f"pc_{now}", post_id, author_name, author_initials, text.strip(), "Just now", now),
            )
            rows = conn.execute("SELECT * FROM posts WHERE id = ?", (post_id,)).fetchall()
            return self._hydrate_posts(conn, rows)[0]

    # ---- Notifications & FCM ----

    def get_notifications(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM notifications ORDER BY created_at DESC").fetchall()
            return [
                {
                    "id": n["id"],
                    "type": n["type"],
                    "groupLabel": n["group_label"],
                    "actorInitials": n["actor_initials"],
                    "actorName": n["actor_name"],
                    "bodyPrefix": n["body_prefix"],
                    "primaryBold": n["primary_bold"],
                    "middleText": n["middle_text"],
                    "secondaryBold": n["secondary_bold"],
                    "bodySuffix": n["body_suffix"],
                    "categoryTag": n["category_tag"],
                    "actionLabel": n["action_label"],
                    "contactPhone": n["contact_phone"],
                    "timeAgo": n["time_ago"],
                    "targetBookId": n["target_book_id"],
                    "targetListingId": n["target_listing_id"],
                    "proposalNote": n["proposal_note"],
                    "isRead": bool(n["is_read"]),
                }
                for n in rows
            ]

    def mark_notification_read(self, notif_id: str) -> list[dict[str, Any]]:
        with self._connect() as conn:
            conn.execute("UPDATE notifications SET is_read = 1 WHERE id = ?", (notif_id,))
        return self.get_notifications()

    def mark_all_notifications_read(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            conn.execute("UPDATE notifications SET is_read = 1")
        return self.get_notifications()

    def register_fcm_token(
        self, token: str, user_id: str = "", platform: str = "android", device_label: str = ""
    ) -> dict[str, Any]:
        now = _now_ms()
        with self._connect() as conn:
            conn.execute(
                """
                INSERT INTO fcm_tokens (token, user_id, platform, device_label, updated_at)
                VALUES (?,?,?,?,?)
                ON CONFLICT(token) DO UPDATE SET
                    user_id = excluded.user_id,
                    platform = excluded.platform,
                    device_label = excluded.device_label,
                    updated_at = excluded.updated_at
                """,
                (token, user_id, platform, device_label, now),
            )
        return {
            "token": token,
            "userId": user_id,
            "platform": platform,
            "deviceLabel": device_label,
            "updatedAt": now,
        }

    def get_fcm_tokens(self) -> list[dict[str, Any]]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM fcm_tokens ORDER BY updated_at DESC").fetchall()
            return [
                {
                    "token": r["token"],
                    "userId": r["user_id"],
                    "platform": r["platform"],
                    "deviceLabel": r["device_label"],
                    "updatedAt": r["updated_at"],
                }
                for r in rows
            ]

    def record_push_and_notification(
        self, token: str, title: str, body: str, payload: dict[str, Any], status: str
    ) -> dict[str, Any]:
        now = _now_ms()
        push_id = f"push_{now}"
        notif_id = f"notif_{now}"
        with self._connect() as conn:
            conn.execute(
                "INSERT INTO push_log VALUES (?,?,?,?,?,?,?)",
                (push_id, token, title, body, json.dumps(payload), status, now),
            )
            conn.execute(
                "INSERT INTO notifications VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)",
                (
                    notif_id,
                    "listingSaved",
                    "TODAY",
                    "BH",
                    title,
                    f" — {body}",
                    None,
                    None,
                    None,
                    None,
                    "PUSH",
                    "Tap to view",
                    None,
                    "Just now",
                    payload.get("bookId"),
                    payload.get("listingId"),
                    None,
                    0,
                    now,
                ),
            )
        return {
            "pushId": push_id,
            "notificationId": notif_id,
            "token": token,
            "title": title,
            "body": body,
            "status": status,
        }

    def snapshot(self) -> dict[str, Any]:
        return {
            "syncedAt": _now_ms(),
            "books": self.get_books(),
            "readers": self.get_readers(),
            "library": self.get_library(),
            "listings": self.get_listings(),
            "posts": self.get_posts(),
            "notifications": self.get_notifications(),
        }
