#!/usr/bin/env python3
"""Build actionable CI diagnostics with source locations and failed tests."""
import argparse
import json
import re
from pathlib import Path

LOG_DIR = Path("diagnostics")
ANALYZER = re.compile(r"^(error|warning|info) - (.+?):(\d+):(\d+) - (.+)$", re.I)
FILE_LOCATION = re.compile(r"((?:lib|test|tool|android|ios)/[^:\s)]+):(\d+)(?::(\d+))?")
PACKAGE_LOCATION = re.compile(r"package:[^/\s]+/(.+?\.dart)\s+(\d+):(\d+)")
TEST_FAILURE = re.compile(r"^\s*(?:✖|❌)?\s*(.+?)\s+\[E\]\s*$")
ERROR = re.compile(r"\b(error|exception|failed|failure|fatal|assertion was thrown)\b|exit code [1-9]\d*", re.I)
STAGES = {
    "android-platform.log": "Generar plataforma Android",
    "prepare-android.log": "Preparar Android y biometría",
    "dependencies.log": "Resolver dependencias",
    "drift.log": "Generar código Drift",
    "format.log": "Formato Dart",
    "analyze.log": "Análisis estático",
    "tests.log": "Pruebas",
    "apk-build.log": "Compilar APK",
    "app-version.log": "Resolver versión visible",
}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="diagnostics/report.md")
    args = parser.parse_args()
    logs = sorted(LOG_DIR.glob("*.log"))
    findings, tests = [], set()
    for log in logs:
        stage = STAGES.get(log.name, log.stem)
        content = log.read_text(encoding="utf-8", errors="replace").splitlines()
        for number, raw in enumerate(content, 1):
            line = raw.strip()
            match = ANALYZER.match(line)
            if match:
                severity, path, row, col, message = match.groups()
                findings.append({
                    "severity": severity.lower(), "stage": stage, "file": path,
                    "line": int(row), "column": int(col), "message": message,
                    "log": log.name, "log_line": number,
                })
                continue
            failed = TEST_FAILURE.match(line)
            if failed:
                tests.add(failed.group(1).strip())
            if ERROR.search(line):
                item = {
                    "severity": "error", "stage": stage, "message": line[:1500],
                    "log": log.name, "log_line": number,
                }
                # Stack traces often put the source location on the next line.
                for following in content[number:min(number + 8, len(content))]:
                    loc = PACKAGE_LOCATION.search(following) or FILE_LOCATION.search(following)
                    if loc:
                        item["file"] = loc.group(1)
                        item["line"] = int(loc.group(2))
                        item["column"] = int(loc.group(3) or 1)
                        break
                findings.append(item)

    unique, seen = [], set()
    for item in findings:
        key = (item.get("severity"), item.get("stage"), item.get("file"),
               item.get("line"), item.get("column"), item.get("message"))
        if key not in seen:
            seen.add(key)
            unique.append(item)

    outcomes = {}
    envfile = LOG_DIR / "environment.txt"
    if envfile.exists():
        for raw in envfile.read_text(encoding="utf-8", errors="replace").splitlines():
            match = re.match(r"([A-Z_]+_OUTCOME)=(\w+)", raw.strip())
            if match:
                outcomes[match.group(1).removesuffix("_OUTCOME")] = match.group(2)

    lines = [
        "# Diagnóstico automático de eShokAbarrotes", "",
        f"- Logs inspeccionados: {len(logs)}",
        f"- Hallazgos identificados: {len(unique)}",
        f"- Pruebas fallidas identificadas: {len(tests)}", "",
        "## Resultado de cada etapa", "",
    ]
    lines.extend([f"- {name}: {status}" for name, status in sorted(outcomes.items())]
                 or ["No se registraron resultados de etapas."])
    lines.extend(["", "## Errores y ubicaciones", ""])
    for item in unique:
        location = ""
        if item.get("file"):
            location = f"{item['file']}:{item.get('line', 1)}:{item.get('column', 1)}"
        message = str(item["message"])
        lines.append(f"- {item['severity'].upper()} | {item['stage']} | {location} | {message}")
        if item.get("file"):
            safe = message.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
            print(f"::{item['severity']} file={item['file']},line={item.get('line',1)},col={item.get('column',1)}::{safe}")
    if not unique:
        lines.append("No se encontraron errores textuales en los registros.")
    lines.extend(["", "## Pruebas fallidas", ""])
    lines.extend([f"- {name}" for name in sorted(tests)] or ["No se detectaron pruebas fallidas."])
    lines.extend(["", "## Registros completos", ""])
    lines.extend([f"- {log.as_posix()}" for log in logs])
    lines.extend(["", "Cada hallazgo conserva etapa, ubicación, mensaje y log de origen.", ""])
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n".join(lines), encoding="utf-8")
    (output.parent / "report.json").write_text(json.dumps({
        "summary": {"logs": len(logs), "findings": len(unique), "failed_tests": len(tests)},
        "stage_outcomes": outcomes, "findings": unique,
        "failed_tests": sorted(tests), "logs": [str(p) for p in logs],
    }, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Diagnóstico guardado en {output} y diagnostics/report.json")


if __name__ == "__main__":
    main()
