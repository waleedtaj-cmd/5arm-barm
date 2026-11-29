"""Check the physically laid-out Latin text in real Arabic receipt PDFs."""
from pathlib import Path
import subprocess
import unicodedata

expected = ["Market 24/7", "Fresh Milk 500ml", "Coca Cola 500ml", "BILL-AB12CD34", "2026-11-28", "12:34", "20.00", "40.00", "55.00"]
for size in ("58", "80", "A4"):
    path = Path(f"build/test-receipts/arabic-{size}.pdf")
    output = subprocess.check_output(["pdftotext", "-layout", str(path), "-"], text=True)
    output = unicodedata.normalize("NFKC", output)
    plain = " ".join("".join(c for c in output if unicodedata.category(c) != "Cf").split())
    for value in expected:
        if value not in plain:
            raise AssertionError(f"{path}: missing or reversed text {value!r}. Extracted: {plain!r}")
    print(f"PASS {path}: English names, mixed store name, identifier, date and numbers retain their order")
