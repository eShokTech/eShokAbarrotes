#!/usr/bin/env python3
"""Produce a structured diagnostic report for every CI failure."""
import argparse
import json
import re
from pathlib import Path

LOG_DIR = Path("diagnostics")
ANALYZER = re.compile(r"^(error|warning|info) - (.+?):(\d+):(\d+) - (.+)$", re.I)
LOCATION = re.compile(r"((?:lib|test|tool|android|ios)/[^:\s)]+):(\d+)(?::(\d+))?")
TEST_FAILURE = re.compile(r"^\s*(?:✖|❌)?\s*(.+?)\s+\[E\]\s*$")
ERROR = re.compile(r"\b(error|exception|failed|failure|fatal)\b|exit code [1-9]\d*", re.I)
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
    findings = []
    tests = set()
    for log in logs:
        stage = STAGES.get(log.name, log.stem)
        for number, raw in enumerate(log.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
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
            test = TEST_FAILURE.match(line)
            if test:
                tests.add(test.group(1).strip())
            if ERROR.search(line):
                location = LOCATION.search(line)
                item = {
                    "severity": "error", "stage": stage, "message": line[:1500],
                    "log": log.name, "log_line": number,
                }
                if location:
                    item.update({
                        "file": location.group(1), "line": int(location.group(2)),
                        "column": int(location.group(3) or 1),
                    })
                findings.append(item)

    unique = []
    seen = set()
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
        f"- Hallazgos identificados: {len(unique)}", "",
        "## Resultado de cada etapa", "",
    ]
    lines.extend([f"- {name}: {status}" for name, status in sorted(outcomes.items())]
                 or ["No se registraron estados de etapas."])
    lines.extend(["", "## Errores y ubicaciones", ""])
    if unique:
        for item in unique:
            where = ""
            if item.get("file"):
                where = f"{item['file']}:{item.get('line', 1)}:{item.get('column', 1)}"
            message = str(item["message"])
            lines.append(
                f"- {str(item['severity']).upper()} | {item['stage']} | "
                f"{where} | {message}"
            )
            if item.get("file"):
                safe = message.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
                print(f"::{item['severity']} file={item['file']},line={item.get('line',1)},col={item.get('column',1)}::{safe}")
    else:
        lines.append("No se encontraron errores textuales en los registros capturados.")
    lines.extend(["", "## Pruebas fallidas", ""])
    lines.extend([f"- {name}" for name in sorted(tests)] or ["No se detectaron nombres de pruebas fallidas."])
    lines.extend(["", "## Registros completos", ""])
    lines.extend([f"- {log.as_posix()}" for log in logs])
    lines.extend([
        "", "Cada hallazgo conserva etapa, archivo, línea, columna, mensaje y log de origen.",
        "El reporte JSON permite procesar los fallos automáticamente.", "",
    ])
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n".join(lines), encoding="utf-8")
    (output.parent / "report.json").write_text(json.dumps({
        "summary": {"logs": len(logs), "findings": len(unique)},
        "stage_outcomes": outcomes, "findings": unique,
        "failed_tests": sorted(tests), "logs": [str(p) for p in logs],
    }, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"Diagnóstico guardado en {output} y diagnostics/report.json")


if __name__ == "__main__":
    main()
