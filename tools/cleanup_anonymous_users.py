#!/usr/bin/env python3
"""Навици (navici-1969) — scheduled retention cleanup of abandoned ANONYMOUS profiles.

Reinstall / "clear data" / `pm clear` mint a fresh anonymous uid every time, so the
old anonymous accounts (Auth user + their whole `users/{uid}` Firestore subtree) pile
up forever — an anonymous account can never be signed back into, so its data is dead
weight. This job deletes an anonymous Auth user whose LAST ACTIVITY is older than the
retention window, together with its entire `users/{uid}` document and subcollections
(months / habits / meta).

SAFETY — this script is DRY-RUN by default. It only lists candidates to the log.
Nothing is deleted unless you pass --apply (or set APPLY=1). A registered account
(email / Google / Apple) is NEVER a candidate: only users with no email, no phone and
no linked provider qualify.

"Last activity" = the newest of the Auth metadata timestamps
(last_refresh > last_sign_in > creation). Firestore talks require a fresh ID token, so
Auth's last-refresh time tracks real app use well.

Usage (local, dry-run):
  python tools/cleanup_anonymous_users.py \
      --service-account C:/Users/Admin/keys/navici-firebase-admin.json

Usage (local, REAL deletion — only after explicit approval):
  python tools/cleanup_anonymous_users.py \
      --service-account C:/Users/Admin/keys/navici-firebase-admin.json --apply

In GitHub Actions the credential comes from the FIREBASE_SERVICE_ACCOUNT_JSON secret
(see .github/workflows/retention-cleanup.yml). Credentials are NEVER printed.
"""
import argparse
import datetime as dt
import json
import os
import sys

import firebase_admin
from firebase_admin import auth, credentials, firestore

RETENTION_DAYS_DEFAULT = 365  # ~12 months
# Abort before deleting if the candidate set is larger than this (guards against a
# bug or a misconfigured clock wiping live users). Deliberately low — raise it on a
# manual run via --max-delete / the max_delete workflow input when a bigger first
# sweep is expected.
MAX_DELETE_DEFAULT = 50


def _init_app(service_account_path: str | None) -> str:
    """Initialise the Admin SDK from a file path, an inline-JSON env var, or ADC.
    Returns the resolved project id. Never logs the key material."""
    inline = os.environ.get("FIREBASE_SERVICE_ACCOUNT_JSON")
    if service_account_path:
        cred = credentials.Certificate(service_account_path)
    elif inline:
        cred = credentials.Certificate(json.loads(inline))
    else:
        # Application Default Credentials (e.g. GOOGLE_APPLICATION_CREDENTIALS path).
        cred = credentials.ApplicationDefault()
    app = firebase_admin.initialize_app(cred)
    return app.project_id or os.environ.get("GOOGLE_CLOUD_PROJECT") or "(unknown)"


def _is_anonymous(user: auth.UserRecord) -> bool:
    """True only for a pure anonymous account: no email, no phone, no linked provider."""
    return (
        not user.email
        and not user.phone_number
        and not (user.provider_data or [])
    )


def _last_activity_ms(user: auth.UserRecord) -> int:
    md = user.user_metadata
    candidates = [
        getattr(md, "last_refresh_timestamp", None),
        md.last_sign_in_timestamp,
        md.creation_timestamp,
    ]
    return max(c for c in candidates if c)  # ms since epoch


def main() -> int:
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--service-account", default=None,
                   help="Path to the Firebase Admin service-account JSON "
                        "(else FIREBASE_SERVICE_ACCOUNT_JSON env, else ADC)")
    p.add_argument("--retention-days", type=int,
                   default=int(os.environ.get("RETENTION_DAYS", RETENTION_DAYS_DEFAULT)),
                   help=f"Inactivity window in days (default {RETENTION_DAYS_DEFAULT} ≈ 12 months)")
    p.add_argument("--max-delete", type=int,
                   default=int(os.environ.get("MAX_DELETE", MAX_DELETE_DEFAULT)),
                   help="Abort before deleting if more candidates than this (safety cap)")
    p.add_argument("--apply", action="store_true",
                   default=os.environ.get("APPLY", "").lower() in ("1", "true", "yes"),
                   help="Actually delete. WITHOUT this flag the script only lists (dry-run).")
    args = p.parse_args()

    project_id = _init_app(args.service_account)
    db = firestore.client()

    now = dt.datetime.now(dt.timezone.utc)
    cutoff = now - dt.timedelta(days=args.retention_days)
    cutoff_ms = int(cutoff.timestamp() * 1000)

    mode = "APPLY (REAL DELETION)" if args.apply else "DRY-RUN (list only)"
    print(f"== Навици retention cleanup ==")
    print(f"project         : {project_id}")
    print(f"mode            : {mode}")
    print(f"retention window: {args.retention_days} days")
    print(f"cutoff (UTC)    : {cutoff.isoformat()}  (delete anon users inactive before this)")
    print(f"run at (UTC)    : {now.isoformat()}")
    print("-" * 72)

    scanned = 0
    anon = 0
    candidates: list[tuple[str, str]] = []  # (uid, last_activity_iso)

    page = auth.list_users()
    while page:
        for user in page.users:
            scanned += 1
            if not _is_anonymous(user):
                continue
            anon += 1
            last_ms = _last_activity_ms(user)
            if last_ms < cutoff_ms:
                last_iso = dt.datetime.fromtimestamp(
                    last_ms / 1000, dt.timezone.utc).isoformat()
                candidates.append((user.uid, last_iso))
        page = page.get_next_page()

    candidates.sort(key=lambda c: c[1])  # oldest first
    print(f"scanned users      : {scanned}")
    print(f"anonymous users    : {anon}")
    print(f"inactive candidates: {len(candidates)}")
    print("-" * 72)
    for uid, last_iso in candidates:
        print(f"  CANDIDATE uid={uid}  last_activity={last_iso}")
    print("-" * 72)

    if not candidates:
        print("Nothing to delete. Done.")
        return 0

    if not args.apply:
        print(f"DRY-RUN: {len(candidates)} profile(s) WOULD be deleted. "
              f"Re-run with --apply (or APPLY=1) to delete for real.")
        return 0

    if len(candidates) > args.max_delete:
        print(f"ABORT: {len(candidates)} candidates exceeds the safety cap "
              f"(--max-delete={args.max_delete}). Nothing deleted. "
              f"Re-run with a higher cap only if this is expected.",
              file=sys.stderr)
        return 2

    # --- real deletion -------------------------------------------------------
    # Firestore subtree first (so a crash can't leave an auth-less orphan tree),
    # then the Auth user.
    deleted_fs = 0
    deleted_auth = 0
    failures = 0
    uids_ok_firestore: list[str] = []
    for uid, _ in candidates:
        try:
            db.recursive_delete(db.collection("users").document(uid))
            deleted_fs += 1
            uids_ok_firestore.append(uid)
        except Exception as e:  # noqa: BLE001 - log & continue, don't abort the batch
            failures += 1
            print(f"  ERROR firestore uid={uid}: {e}", file=sys.stderr)

    # Batch-delete the Auth users (up to 1000 per call) whose data we cleared.
    for i in range(0, len(uids_ok_firestore), 1000):
        chunk = uids_ok_firestore[i:i + 1000]
        try:
            result = auth.delete_users(chunk)
            deleted_auth += result.success_count
            if result.failure_count:
                failures += result.failure_count
                for err in result.errors:
                    print(f"  ERROR auth idx={err.index}: {err.reason}", file=sys.stderr)
        except Exception as e:  # noqa: BLE001
            failures += len(chunk)
            print(f"  ERROR auth batch: {e}", file=sys.stderr)

    print("-" * 72)
    print(f"Firestore subtrees deleted: {deleted_fs}")
    print(f"Auth users deleted        : {deleted_auth}")
    print(f"failures                  : {failures}")
    print("Done.")
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
