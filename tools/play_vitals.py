#!/usr/bin/env python3
"""Query Google Play crash & ANR rates for a versionCode via the Play Developer
Reporting API (playdeveloperreporting.googleapis.com).

Usage:
  python tools/play_vitals.py --version-code 49 --days 7 \
      --service-account C:/Users/Admin/keys/play-service-account.json

The service account needs "View app information (read-only)" in Play Console and
the https://www.googleapis.com/auth/playdeveloperreporting scope.
"""
import argparse
import datetime as dt

from google.oauth2 import service_account
from googleapiclient.discovery import build

SCOPES = ["https://www.googleapis.com/auth/playdeveloperreporting"]
PKG_DEFAULT = "com.ivoexp.habits"


def _date(d):
    return {"year": d.year, "month": d.month, "day": d.day}


def _daily_freshness(resource, name):
    """Latest DAILY end date the metric set has data for (end dates past it 400)."""
    info = resource.get(name=name).execute().get("freshnessInfo", {})
    for f in info.get("freshnesses", []):
        if f.get("aggregationPeriod") == "DAILY":
            t = f.get("latestEndTime", {})
            return dt.date(t["year"], t["month"], t["day"])
    return None


def _query(resource, name, metrics, vc, start, end):
    body = {
        "dimensions": ["versionCode"],
        "metrics": metrics,
        "timelineSpec": {
            "aggregationPeriod": "DAILY",
            "startTime": _date(start),
            "endTime": _date(end),
        },
        "filter": f"versionCode = {vc}",
    }
    return resource.query(name=name, body=body).execute()


def _rows(resp):
    """Yield (day_str, {metric: value}) for each returned row."""
    for row in resp.get("rows", []):
        t = row.get("startTime", {})
        day = f"{t.get('year'):04d}-{t.get('month'):02d}-{t.get('day'):02d}" if t else "?"
        vals = {}
        for m in row.get("metrics", []):
            dv = m.get("decimalValue", {}).get("value")
            vals[m["metric"]] = dv
        yield day, vals


def _report(title, resp, rate_metric):
    print(f"\n=== {title} ===")
    rows = list(_rows(resp))
    if not rows:
        print("  (няма данни за този versionCode в периода — нормално при пресен rollout)")
        return
    for day, vals in rows:
        rate = vals.get(rate_metric)
        users = vals.get("distinctUsers")
        rate_pct = f"{float(rate) * 100:.3f}%" if rate not in (None, "") else "n/a"
        print(f"  {day}:  {rate_metric}={rate_pct}   distinctUsers={users}")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--version-code", type=int, required=True)
    p.add_argument("--days", type=int, default=7)
    p.add_argument("--service-account", default=r"C:/Users/Admin/keys/play-service-account.json")
    p.add_argument("--package", default=PKG_DEFAULT)
    a = p.parse_args()

    creds = service_account.Credentials.from_service_account_file(a.service_account, scopes=SCOPES)
    svc = build("playdeveloperreporting", "v1beta1", credentials=creds, cache_discovery=False)

    crash_set = f"apps/{a.package}/crashRateMetricSet"
    anr_set = f"apps/{a.package}/anrRateMetricSet"
    # The API rejects an end date past the metric set's freshness → clamp to it.
    fresh = _daily_freshness(svc.vitals().crashrate(), crash_set) or dt.date.today()
    end = min(dt.date.today(), fresh)  # endTime is inclusive, must be <= freshness
    start = end - dt.timedelta(days=a.days)
    print(f"App {a.package} — versionCode {a.version_code} — "
          f"{start} … {end} (DAILY, freshness {fresh})")

    crash = _query(
        svc.vitals().crashrate(), crash_set,
        ["crashRate", "userPerceivedCrashRate", "distinctUsers"],
        a.version_code, start, end)
    _report("CRASHES (userPerceivedCrashRate)", crash, "userPerceivedCrashRate")

    anr = _query(
        svc.vitals().anrrate(), anr_set,
        ["anrRate", "userPerceivedAnrRate", "distinctUsers"],
        a.version_code, start, end)
    _report("ANR (userPerceivedAnrRate)", anr, "userPerceivedAnrRate")


if __name__ == "__main__":
    raise SystemExit(main())
