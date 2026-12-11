#!/usr/bin/env python3
"""Навици (navici-1969) — READ-ONLY health check of the data-model-v2 cloud
migration, for watching a production rollout (first used for vc49 / 1.4.17).

It scans profiles whose `users/{uid}/meta/schema` document was written in the
last N days (i.e. migrated recently by the build under watch) and reports three
migration-regression signals, with counts + a few shortened example uids:

  (a) LOST STREAK  — a `users/{uid}/habits/{id}` doc with `baselineDate == null`
      OR `streakBaseline == 0` while the OLD `users/{uid}.payload` blob still has
      a `streak > 0` record for the same habit id (the pre-migration streak was
      not carried into the habit doc).
  (b) REPAIR NOT DONE — `users/{uid}/meta/schema.baselineRepair != 2`
      (CloudDocsSync.baselineRepairVersion). Benign on an EMPTY profile (no
      habits / no payload): the flag is simply not stamped yet, nothing to lose.
  (c) NO PROGRESS — the profile has no `users/{uid}/months/*` documents although
      its payload shows activity (any habit with streak>0 or completedTimes>0).

NOTHING is written. No personal data is printed (uids are shortened).

Access: a gcloud access token for an account with Firestore read on navici-1969
(the project owner). Either export TOKEN, or just have `gcloud auth login` done
and the script mints one via `gcloud auth print-access-token`. The configured
gcloud project does NOT matter — the token is account-scoped.

Usage:
  python tools/vc49_migration_check.py                 # last 3 days, owner uid excluded
  python tools/vc49_migration_check.py --days 3
  python tools/vc49_migration_check.py --as-of 2026-12-14   # anchor the window
  python tools/vc49_migration_check.py --exclude-uid UID    # repeatable; replaces default

Data model (ЕТАП 2):
  users/{uid}.payload            → legacy backup JSON string (pre-v2 blob)
  users/{uid}/meta/schema        → { version, baselineRepair }
  users/{uid}/habits/{id}        → { streakBaseline, baselineDate, goalBaseline, ... }
  users/{uid}/months/{yyyy-MM}   → { "dd": { habitId: count } }
"""
import argparse
import datetime as dt
import json
import os
import subprocess
import sys
import urllib.error
import urllib.parse
import urllib.request

PROJECT = "navici-1969"
BASE = (f"https://firestore.googleapis.com/v1/projects/{PROJECT}"
        "/databases/(default)/documents")
# The project owner's own test profile — excluded from the sample by default so a
# dev's hand-made data never skews the rollout read. Override with --exclude-uid.
DEFAULT_EXCLUDE = ["SUuS6RGHI5XSB0e3DMPgQXz9Sb13"]
REPAIR_VERSION = 2  # == CloudDocsSync.baselineRepairVersion


def _token():
    tok = os.environ.get("TOKEN")
    if tok:
        return tok.strip()
    try:
        return subprocess.check_output(
            ["gcloud", "auth", "print-access-token"],
            text=True, stderr=subprocess.DEVNULL).strip()
    except Exception:
        sys.exit("Няма токен: export TOKEN=... или `gcloud auth login` "
                 "(акаунт със Firestore четене на navici-1969).")


class Fs:
    def __init__(self, token):
        self.h = {"Authorization": f"Bearer {token}"}

    def _get(self, url):
        req = urllib.request.Request(url, headers=self.h)
        try:
            with urllib.request.urlopen(req) as r:
                return json.load(r), 200
        except urllib.error.HTTPError as e:
            return None, e.code

    @staticmethod
    def val(v):
        if v is None or "nullValue" in v:
            return None
        if "stringValue" in v:
            return v["stringValue"]
        if "integerValue" in v:
            return int(v["integerValue"])
        if "doubleValue" in v:
            return float(v["doubleValue"])
        if "booleanValue" in v:
            return v["booleanValue"]
        if "mapValue" in v:
            return {k: Fs.val(x) for k, x in v["mapValue"].get("fields", {}).items()}
        if "arrayValue" in v:
            return [Fs.val(x) for x in v["arrayValue"].get("values", [])]
        return None

    def ids(self, coll_url):
        """(doc_id, updateTime) for every doc in a collection (names only)."""
        token = None
        while True:
            q = {"pageSize": "300", "mask.fieldPaths": "__name__"}
            if token:
                q["pageToken"] = token
            data, code = self._get(coll_url + "?" + urllib.parse.urlencode(q))
            if code != 200 or not data:
                return
            for d in data.get("documents", []):
                yield d["name"].split("/")[-1], d.get("updateTime")
            token = data.get("nextPageToken")
            if not token:
                return

    def docs(self, coll_url):
        """Full documents (with fields) for a collection."""
        out, token = [], None
        while True:
            q = {"pageSize": "300"}
            if token:
                q["pageToken"] = token
            data, code = self._get(coll_url + "?" + urllib.parse.urlencode(q))
            if code != 200 or not data:
                return out
            out.extend(data.get("documents", []))
            token = data.get("nextPageToken")
            if not token:
                return out

    def doc_field(self, doc_path, field):
        d, code = self._get(f"{BASE}/{doc_path}?mask.fieldPaths={field}")
        if code != 200 or not d:
            return None
        return self.val((d.get("fields") or {}).get(field))

    def doc(self, doc_path):
        return self._get(f"{BASE}/{doc_path}")


def parse_payload(payload_str):
    """{habit_id: {streak, completedTimes}} from the legacy backup blob."""
    out = {}
    if not isinstance(payload_str, str) or not payload_str:
        return out
    try:
        habits_str = json.loads(payload_str).get("data", {}).get("habits")
        if not isinstance(habits_str, str):
            return out
        for e in json.loads(habits_str):
            if isinstance(e, dict) and e.get("id"):
                out[e["id"]] = {
                    "streak": int(e.get("streak") or 0),
                    "completedTimes": int(e.get("completedTimes") or 0),
                }
    except Exception:
        return out
    return out


def short(u):
    return u[:6] + "…" + u[-4:]


def main():
    ap = argparse.ArgumentParser(description="READ-ONLY vc49 migration health check.")
    ap.add_argument("--days", type=int, default=3, help="window size (default 3)")
    ap.add_argument("--as-of", default=None,
                    help="anchor the window end at this YYYY-MM-DD (default: now)")
    ap.add_argument("--exclude-uid", action="append", default=None,
                    help="uid to drop from the sample (repeatable; replaces the default)")
    args = ap.parse_args()

    if args.as_of:
        anchor = dt.datetime.fromisoformat(args.as_of).replace(tzinfo=dt.timezone.utc)
    else:
        anchor = dt.datetime.now(dt.timezone.utc)
    cutoff = anchor - dt.timedelta(days=args.days)
    exclude = set(args.exclude_uid if args.exclude_uid is not None else DEFAULT_EXCLUDE)

    fs = Fs(_token())

    all_users = [u for u, _ in fs.ids(f"{BASE}/users")]
    print(f"Проект: {PROJECT}  |  прозорец: {cutoff.date()} … {anchor.date()} "
          f"({args.days} дни)  |  изключени uid: {len(exclude)}")
    print(f"Общо users/ документи: {len(all_users)}")

    in_scope = []
    for uid in all_users:
        if uid in exclude:
            continue
        data, code = fs.doc(f"users/{uid}/meta/schema")
        if code != 200 or not data:
            continue
        try:
            updt = dt.datetime.fromisoformat(data["updateTime"].replace("Z", "+00:00"))
        except Exception:
            continue
        if updt < cutoff:
            continue
        fields = {k: fs.val(v) for k, v in data.get("fields", {}).items()}
        in_scope.append((uid, fields))

    print(f"Профили с meta/schema в прозореца (мигрирали наскоро): {len(in_scope)}")
    print()

    bad_repair, lost_streak, no_months = [], {}, []
    print("=== ДЕТАЙЛ по профил ===")
    for uid, fields in in_scope:
        payload = fs.doc_field(f"users/{uid}", "payload")
        legacy = parse_payload(payload)
        streaked = {hid for hid, d in legacy.items() if d["streak"] > 0}
        has_activity = any(d["streak"] > 0 or d["completedTimes"] > 0
                           for d in legacy.values())

        hdocs = fs.docs(f"{BASE}/users/{uid}/habits")
        null_base = 0
        sus = 0
        for hd in hdocs:
            hid = hd["name"].split("/")[-1]
            hf = {k: fs.val(v) for k, v in hd.get("fields", {}).items()}
            if hf.get("baselineDate") is None:
                null_base += 1
            if hid in streaked and (hf.get("baselineDate") is None
                                    or (hf.get("streakBaseline") or 0) == 0):
                sus += 1

        months = list(fs.ids(f"{BASE}/users/{uid}/months"))
        rep = fields.get("baselineRepair")
        if (rep or 0) != REPAIR_VERSION:
            bad_repair.append((uid, rep))
        if sus > 0:
            lost_streak[uid] = sus
        if len(months) == 0 and has_activity:
            no_months.append(uid)

        print(f"  {short(uid)}  repair={rep} ver={fields.get('version')} "
              f"payloadHabits={len(legacy)} payloadStreak>0={len(streaked)} "
              f"habitDocs={len(hdocs)} nullBaseline={null_base} months={len(months)}")
    print()

    print("=== (а) загубени серии (baselineDate==null/streakBaseline==0, payload streak>0) ===")
    print(f"  профили: {len(lost_streak)}  (подозрителни habit-дока: {sum(lost_streak.values())})")
    for uid, c in list(lost_streak.items())[:5]:
        print(f"    {short(uid)}  habits={c}")

    print("=== (б) baselineRepair != 2 ===")
    print(f"  брой: {len(bad_repair)}")
    for uid, rep in bad_repair[:5]:
        print(f"    {short(uid)}  baselineRepair={rep}")

    print("=== (в) без months/* въпреки активност в payload ===")
    print(f"  брой: {len(no_months)}")
    for uid in no_months[:5]:
        print(f"    {short(uid)}")

    print()
    problems = len(lost_streak) + len(no_months)
    if problems == 0:
        print("ЗАКЛЮЧЕНИЕ: чисто (единственото възможно (б) при празен профил е безобидно).")
    else:
        print(f"ЗАКЛЮЧЕНИЕ: ВНИМАНИЕ — {problems} профила с реален признак на регресия (виж горе).")


if __name__ == "__main__":
    main()
