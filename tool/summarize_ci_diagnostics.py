#!/usr/bin/env python3
"""Build a compact, actionable report from logs captured by the CI workflow."""
from __future__ import annotations
import argparse
import re
from pathlib import Path

LOG_DIR = Path("diagnostics")
ANALYZER = re.compile(r"^(error|warning|info) - (.+?):(\d+):(\d+) - (.+)$", re.IGNORECASE)
SOURCE_LOCATION = re.compile(r"(?:file://)?((?:lib|test|tool)/[^:\s)]+\.dart):(\d+):(\d+)")
TEST_FAILURE = re.compile(r"^\s*(?:✖|❌)?\s*(.+?)\s+\[E\]\s*$")
SUMMARY_FAILURE = re.compile(r"^\s*(?:Failing tests:|Some tests failed\.|Test failed\.)")

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default="diagnostics/report.md")
    args = parser.parse_args()
    logs = sorted(LOG_DIR.glob("*.log"))
    findings = []
    failed_tests = []
    raw_markers = []

    for log in logs:
        try:
            lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
        except OSError:
            continue
        for line_number, line in enumerate(lines, start=1):
            match = ANALYZER.search(line)
            if match:
                severity, path, source_line, column, message = match.groups()
                findings.append((severity.lower(), path, int(source_line), int(column), message))
                continue
            location = SOURCE_LOCATION.search(line)
            if location and ("Exception" in line or "Error" in line or "TestFailure" in line or re.search(r"#\d+\s", line)):
                path, source_line, column = location.groups()
                findings.append(("error", path, int(source_line), int(column), f"Ubicación en stack trace ({log.name}:{line_number})"))
            failure = TEST_FAILURE.match(line)
            if failure:
                failed_tests.append(failure.group(1).strip())
            if SUMMARY_FAILURE.search(line):
                raw_markers.append(f"{log.name}:{line_number}: {line.strip()}")

    unique = []
    seen = set()
    for item in findings:
        key = (item[1], item[2], item[3], item[4])
        if key not in seen:
            seen.add(key)
            unique.append(item)

    report = [
        "# Diagnóstico automático de eShokAbarrotes", "",
        f"- Registros analizados: {len(logs)}",
        "- Los logs completos están en este mismo artefacto.", "",
        "## Errores localizados", ""
    ]
    if unique:
        for severity, path, line, column, message in unique:
            report.append(f"- **{severity.upper()}** {path}:{line}:{column}: {message}")
            safe_message = message.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
            print(f"::{severity} file={path},line={line},col={column}::{safe_message}")
    else:
        report.append("No se detectaron ubicaciones Dart estructuradas en los logs capturados.")

    report.extend(["", "## Pruebas fallidas", ""])
    report.extend([f"- {name}" for name in sorted(set(failed_tests))] or ["No se identificaron nombres de pruebas fallidas."])
    report.extend(["", "## Marcadores de fallo", ""])
    report.extend([f"- {marker}" for marker in raw_markers] or ["No se encontraron marcadores generales de fallo."])
    report.extend(["", "## Archivos de registro", ""])
    report.extend([f"- {log.as_posix()}" for log in logs])
    report.extend([
        "", "## Cómo usarlo", "",
        "1. Abrir report.md para ubicar archivo, línea y columna.",
        "2. Abrir el log de la etapa correspondiente para ver el contexto completo.",
        "3. En errores de pruebas, revisar el primer stack trace y el nombre de la prueba.", ""
    ])
    output = Path(args.output)
    output.parent.mkdir(parents=True, exist_ok=True)
    output.write_text("\n".join(report), encoding="utf-8")
    print(f"Reporte de diagnóstico generado: {output}")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
