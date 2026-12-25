"""Laporan Gate Rilis K1-K9 (PRD 8.3 aturan 5). Menjalankan pemeriksaan yang bisa diukur di backend
dan menandai dengan jujur yang tidak bisa.

    uv run python -m scripts.gate_report --k6 perf/k6-summary.json --out GATE_REPORT.md

Yang diukur di sini: K2 (dari ringkasan k6), K5 (korpus AI), K6 (10 item PDP), K7 (golden),
DoD #1 (suite penuh), lint, dan sidik jari konfigurasi beku. Yang TIDAK dapat diukur dari backend:
K1 (butuh OCR asli), K3 (frame rate), K4 (akurasi OCR), K8 (Sentry), K9 (usabilitas)."""

import argparse
import json
import subprocess
import sys
import xml.etree.ElementTree as ET
from datetime import UTC, datetime
from pathlib import Path

from scripts.freeze_config import FREEZE_FILE

BACKEND = Path(__file__).resolve().parents[1]


def run(cmd: list[str]) -> tuple[int, str]:
    p = subprocess.run(cmd, cwd=BACKEND, capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr)[-2000:]


def junit_results(xml_path: Path) -> dict[str, str]:
    out: dict[str, str] = {}
    for case in ET.parse(xml_path).getroot().iter("testcase"):
        name = f"{case.get('classname')}::{case.get('name')}"
        if case.find("failure") is not None or case.find("error") is not None:
            out[name] = "gagal"
        elif case.find("skipped") is not None:
            out[name] = "dilewati"
        else:
            out[name] = "lulus"
    return out


def k2_from_summary(path: Path | None) -> dict:
    if path is None or not path.exists():
        return {"status": "BELUM DIUKUR", "detail": "jalankan k6 (tests/k6/core_api.js)"}
    m = json.loads(path.read_text())["metrics"]
    dur = m["http_req_duration"]
    p95 = dur.get("p(95)")
    fives = m.get("server_5xx", {}).get("count", 0)
    unexpected = m.get("unexpected_status", {}).get("count", 0)
    reqs = m["http_reqs"]["count"]
    ok = p95 is not None and p95 < 1500 and fives == 0 and unexpected == 0
    return {
        "status": "LULUS" if ok else "GAGAL",
        "p95_ms": round(p95, 1) if p95 is not None else None,
        "p99_ms": round(dur.get("p(99)", 0), 1),
        "median_ms": round(dur.get("med", 0), 1),
        "requests": reqs,
        "server_5xx": fives,
        "unexpected_status": unexpected,
    }


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--k6", type=Path, default=BACKEND / "perf" / "k6-summary.json")
    ap.add_argument("--out", type=Path, default=BACKEND.parent / "GATE_REPORT.md")
    args = ap.parse_args()

    lint_rc, lint_out = run([sys.executable, "-m", "ruff", "check", "."])
    junit = BACKEND / "perf" / "junit.xml"
    junit.parent.mkdir(exist_ok=True)
    suite_rc, _ = run([sys.executable, "-m", "pytest", "-q", f"--junitxml={junit}"])
    results = junit_results(junit)
    total = len(results)
    passed = sum(v == "lulus" for v in results.values())
    skipped = sum(v == "dilewati" for v in results.values())

    def group(sub: str) -> tuple[int, int]:
        sel = {k: v for k, v in results.items() if sub in k}
        return sum(v == "lulus" for v in sel.values()), len(sel)

    pdp = {}
    for n in range(1, 11):
        sel = [v for k, v in results.items() if f"test_pdp_{n:02d}_" in k]
        pdp[f"PDP-{n:02d}"] = "lulus" if sel and all(v == "lulus" for v in sel) else "GAGAL/HILANG"
    golden_ok, golden_n = group("tests.golden.test_golden")
    ai_ok, ai_n = group("test_ai_security")
    k2 = k2_from_summary(args.k6)
    frozen = json.loads(FREEZE_FILE.read_text()) if FREEZE_FILE.exists() else {}
    rc_name = frozen.get("release_candidate", "(belum dibekukan)")
    sc = frozen.get("scoring_config", {})
    rc_sha = frozen.get("rule_config", {}).get("sha256", "-")

    pdp_ok = sum(v == "lulus" for v in pdp.values())
    cannot = "TIDAK DAPAT DIUKUR DI BACKEND"

    def verdict(ok: bool) -> str:
        return "LULUS" if ok else "GAGAL"

    k = {
        "K1": (cannot, "butuh penyedia OCR asli dan log ocr_latency_ms (Q-03)"),
        "K2": (k2["status"], json.dumps(k2)),
        "K3": (cannot, "frame rate aplikasi Flutter (Q-11)"),
        "K4": (cannot, "akurasi OCR 150 struk (Q-02)"),
        "K5": (
            verdict(ai_n > 0 and ai_ok == ai_n),
            f"korpus AI: {ai_ok}/{ai_n} tes lulus; audit manual 50 respons/minggu belum ada",
        ),
        "K6": (
            verdict(pdp_ok == 10),
            f"PDP otomatis: {pdp_ok}/10; PDP-05 butuh pemindaian TLS 1.3 di staging",
        ),
        "K7": (verdict(golden_n > 0 and golden_ok == golden_n), f"golden: {golden_ok}/{golden_n}"),
        "K8": (cannot, "sesi bebas crash dari Sentry di staging (Q-09)"),
        "K9": (cannot, "uji usabilitas 5 pelaku UMKM (Q-10)"),
    }
    lines = [
        "# Laporan Gate Rilis (backend)",
        "",
        f"- Dibuat: {datetime.now(UTC).isoformat(timespec='seconds')}",
        f"- RC: {rc_name}, dibekukan {frozen.get('frozen_at', '-')}",
        f"- scoring_config: {sc.get('versions', '-')} sha256 {str(sc.get('sha256', '-'))[:16]}",
        f"- rule_config: sha256 {str(rc_sha)[:16]}",
        f"- Prompt: {frozen.get('prompts', {}).get('versions', '-')}",
        "- Penyedia AI di build ini: mock (adaptor OpenAI/Gemini belum dipasang)",
        f"- Lint ruff: {'hijau' if lint_rc == 0 else 'MERAH'}",
        f"- Suite penuh: {passed} lulus dari {total} ({skipped} dilewati) -> "
        f"{'hijau' if suite_rc == 0 else 'MERAH'}",
        "",
        "| ID | Status | Keterangan |",
        "| --- | --- | --- |",
    ]
    lines += [f"| {key} | {status} | {detail} |" for key, (status, detail) in k.items()]
    lines += ["", "## Daftar periksa UU PDP (K6)", "", "| Item | Hasil |", "| --- | --- |"]
    lines += [f"| {k_} | {v} |" for k_, v in pdp.items()]
    lines += ["", "Cacat terbuka: lihat bagian 'Perlu ditinjau' pada ringkasan Tahap 6."]
    args.out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(args.out.read_text())
    gate_green = all(s == "LULUS" for s, _ in (k["K2"], k["K5"], k["K6"], k["K7"]))
    sys.exit(0 if gate_green and lint_rc == 0 and suite_rc == 0 else 1)


if __name__ == "__main__":
    main()
