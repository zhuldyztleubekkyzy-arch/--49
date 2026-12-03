"""ЛЗ 13. Dorama Alem жобасының апталық статус-есебі.

Барлық сандарды осы скрипт GitHub API арқылы есептейді, ал тіл моделі
тек дайын сандардың айналасында мәтін құрастырады.

Іске қосу:
    python scripts/weekly_status.py                      # соңғы 7 күн
    python scripts/weekly_status.py --since 2026-11-26 --until 2026-12-02

Модель:
    * GitHub Actions ішінде — GitHub Models (GITHUB_TOKEN, permissions: models: read);
    * жергілікті — Ollama (OLLAMA_HOST орнатылса, мысалы http://localhost:11434).
Тек стандартты кітапхана қолданылады, pip install қажет емес.
"""
from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import pathlib
import time
import urllib.error
import urllib.request

REPO = os.environ.get("GITHUB_REPOSITORY", "zhuldyztleubekkyzy-arch/--49")
API = "https://api.github.com"
TOKEN = os.environ.get("GITHUB_TOKEN", "")
ROOT = pathlib.Path(__file__).resolve().parent.parent
PROMPT_FILE = ROOT / "scripts" / "prompt_template.txt"
REPORTS = ROOT / "reports"
# Есептің өз workflow-ы CI статистикасына кірмейді
SELF_WORKFLOW = "Weekly status report"
GH_MODEL = os.environ.get("GH_MODEL", "openai/gpt-4o-mini")
OLLAMA_MODEL = os.environ.get("OLLAMA_MODEL", "qwen2.5:7b")


# ---------------------------------------------------------------- GitHub API
def gh(path: str, params: dict | None = None) -> list | dict:
    """GET сұрауы; тізімдер үшін барлық беттерді жинайды."""
    query = "&".join(f"{k}={v}" for k, v in (params or {}).items())
    url = f"{API}/repos/{REPO}{path}" + (f"?{query}" if query else "")
    headers = {"Accept": "application/vnd.github+json", "User-Agent": "weekly-status-script"}
    if TOKEN:
        headers["Authorization"] = f"Bearer {TOKEN}"
    out: list = []
    while url:
        req = urllib.request.Request(url, headers=headers)
        with urllib.request.urlopen(req, timeout=30) as r:
            data = json.load(r)
            link = r.headers.get("Link", "")
        if not isinstance(data, list):
            return data
        out.extend(data)
        url = next((p.split(";")[0].strip(" <>") for p in link.split(",") if 'rel="next"' in p), None)
    return out


def parse(ts: str) -> dt.datetime:
    return dt.datetime.fromisoformat(ts.replace("Z", "+00:00"))


def in_period(ts: str | None, start: dt.datetime, end: dt.datetime) -> bool:
    return bool(ts) and start <= parse(ts) < end


# ------------------------------------------------------------ фактілер (сандар)
def collect_facts(since: dt.date, until: dt.date) -> dict:
    tz = dt.timezone(dt.timedelta(hours=5))  # Алматы уақыты
    start = dt.datetime.combine(since, dt.time.min, tz)
    end = dt.datetime.combine(until + dt.timedelta(days=1), dt.time.min, tz)

    commits = gh("/commits", {"since": start.isoformat(), "until": end.isoformat(), "per_page": 100})
    files = added = deleted = 0
    for c in commits:
        detail = gh(f"/commits/{c['sha']}")
        added += detail["stats"]["additions"]
        deleted += detail["stats"]["deletions"]
        files += len(detail.get("files", []))
    authors = sorted({(c.get("author") or {}).get("login") or c["commit"]["author"]["name"] for c in commits})

    issues_all = [i for i in gh("/issues", {"state": "all", "per_page": 100}) if "pull_request" not in i]
    open_issues = [i for i in issues_all if i["state"] == "open" and parse(i["created_at"]) < end]
    oldest = min(open_issues, key=lambda i: i["created_at"], default=None)

    pulls = gh("/pulls", {"state": "all", "per_page": 100})
    releases = [r for r in gh("/releases", {"per_page": 100}) if in_period(r.get("published_at"), start, end)]

    runs = gh("/actions/runs", {"per_page": 100})
    runs = [r for r in runs.get("workflow_runs", [])
            if in_period(r["created_at"], start, end) and r["name"] != SELF_WORKFLOW]

    return {
        "period": f"{since:%Y-%m-%d} — {until:%Y-%m-%d}",
        "project": "Dorama Alem 2.0 (Flutter: Android, iOS, веб)",
        "commits": len(commits),
        "commit_messages": [c["commit"]["message"].splitlines()[0] for c in commits],
        "authors": len(authors),
        "files_changed": files,
        "lines_added": added,
        "lines_deleted": deleted,
        "issues_opened": sum(in_period(i["created_at"], start, end) for i in issues_all),
        "issues_closed": sum(in_period(i.get("closed_at"), start, end) for i in issues_all),
        "issues_open_total": len(open_issues),
        "oldest_open_issue": None if not oldest else {
            "number": oldest["number"],
            "title": oldest["title"],
            "age_days": (end - parse(oldest["created_at"])).days,
            "comments": oldest["comments"],
        },
        "prs_opened": sum(in_period(p["created_at"], start, end) for p in pulls),
        "prs_merged": sum(in_period(p.get("merged_at"), start, end) for p in pulls),
        "releases": [r["tag_name"] for r in releases],
        "ci_runs": len(runs),
        "ci_success": sum(r["conclusion"] == "success" for r in runs),
        "ci_failed": sum(r["conclusion"] == "failure" for r in runs),
        "milestone": None,  # репозиторийде milestone жоқ
        "risks_top": None,  # тәуекелдер тізілімі трекерде жүргізілмейді
    }


# ------------------------------------------------------------------- модель
def generate(prompt: str) -> tuple[str, str]:
    if os.environ.get("OLLAMA_HOST"):
        body = {"model": OLLAMA_MODEL, "prompt": prompt, "stream": False, "options": {"temperature": 0.2}}
        req = urllib.request.Request(os.environ["OLLAMA_HOST"].rstrip("/") + "/api/generate",
                                     data=json.dumps(body).encode(), headers={"Content-Type": "application/json"})
        with urllib.request.urlopen(req, timeout=600) as r:
            return json.load(r)["response"], f"Ollama {OLLAMA_MODEL}"
    if not TOKEN:
        raise SystemExit("Модель жоқ: GITHUB_TOKEN (GitHub Models) немесе OLLAMA_HOST орнатыңыз")
    body = {"model": GH_MODEL, "temperature": 0.2,
            "messages": [{"role": "user", "content": prompt}]}
    req = urllib.request.Request("https://models.github.ai/inference/chat/completions",
                                 data=json.dumps(body).encode(),
                                 headers={"Authorization": f"Bearer {TOKEN}", "Content-Type": "application/json",
                                          "Accept": "application/json"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.load(r)["choices"][0]["message"]["content"], f"GitHub Models {GH_MODEL}"


# --------------------------------------------------------------------- main
def main() -> None:
    ap = argparse.ArgumentParser()
    today = dt.date.today()
    ap.add_argument("--since", type=dt.date.fromisoformat, default=today - dt.timedelta(days=7))
    ap.add_argument("--until", type=dt.date.fromisoformat, default=today - dt.timedelta(days=1))
    args = ap.parse_args()

    t0 = time.monotonic()
    facts = collect_facts(args.since, args.until)
    t1 = time.monotonic()
    prompt = PROMPT_FILE.read_text(encoding="utf-8").replace(
        "{facts}", json.dumps(facts, ensure_ascii=False, indent=2))
    text, model = generate(prompt)
    t2 = time.monotonic()

    REPORTS.mkdir(exist_ok=True)
    name = f"status-{args.until:%Y-%m-%d}"
    (REPORTS / f"{name}.facts.json").write_text(json.dumps(facts, ensure_ascii=False, indent=2), encoding="utf-8")
    (REPORTS / f"{name}.md").write_text(
        f"# DRAFT — Dorama Alem статус-есебі, {facts['period']}\n\n"
        f"{text.strip()}\n\n---\n"
        f"_Черновик тіл моделімен ({model}) трекер мен репозиторий деректері бойынша "
        f"дайындалды; барлық фактілер қолмен тексерілуі тиіс, жауапты — апта кезекшісі. "
        f"Деректер жинау {t1 - t0:.1f} с, генерация {t2 - t1:.1f} с._\n",
        encoding="utf-8")
    print(f"{name}.md дайын: деректер {t1 - t0:.1f} с, модель {t2 - t1:.1f} с ({model})")


if __name__ == "__main__":
    try:
        main()
    except urllib.error.HTTPError as e:
        # GitHub Actions annotation: қате себебі run бетінде көрінеді
        print(f"::error::HTTP {e.code} {e.url}: {e.read().decode(errors='replace')[:300]}")
        raise SystemExit(1)
    except Exception as e:  # noqa: BLE001
        print(f"::error::{type(e).__name__}: {str(e)[:300]}")
        raise
