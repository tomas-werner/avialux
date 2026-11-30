"""Deliberately small, explicit normalised-balance model, not a CGNC mapper."""
import csv
from decimal import Decimal, InvalidOperation, ROUND_HALF_UP, localcontext
import io
import re

MAX_CSV_BYTES = 1024 * 1024
MAX_ROWS = 2000
MAX_AMOUNT = Decimal("99999999999999.99")
COLUMNS = ["account", "label", "category", "debit", "credit"]
CATEGORIES = {
    "fixed_assets", "inventory", "receivables", "cash", "equity",
    "stable_cca", "payables", "revenue", "expenses",
}
DEBIT_CATEGORIES = {"fixed_assets", "inventory", "receivables", "cash", "expenses"}
AMOUNT_PATTERN = re.compile(r"^[0-9]{1,14}(?:\.[0-9]{1,2})?$")


class InvalidCSV(ValueError):
    pass


def amount(value: str | None, line: int) -> str:
    if value is None:
        raise InvalidCSV(f"Ligne {line} : montant manquant ; saisir 0.00 lorsque le solde est nul.")
    value = value.strip()
    if not AMOUNT_PATTERN.fullmatch(value):
        raise InvalidCSV(f"Ligne {line} : montant invalide. Utiliser des chiffres positifs, un point décimal et au plus deux décimales.")
    try:
        parsed = Decimal(value)
    except InvalidOperation as exc:
        raise InvalidCSV(f"Ligne {line} : montant invalide.") from exc
    if not parsed.is_finite() or parsed < 0 or parsed > MAX_AMOUNT:
        raise InvalidCSV(f"Ligne {line} : montant hors limites.")
    return money(parsed)


def money(value: Decimal) -> str:
    return format(value.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP), ".2f")


def parse_csv(payload: bytes) -> list[dict[str, str]]:
    if not payload or len(payload) > MAX_CSV_BYTES:
        raise InvalidCSV("Fichier vide ou supérieur à 1 Mio.")
    try:
        content = payload.decode("utf-8-sig")
    except UnicodeDecodeError as exc:
        raise InvalidCSV("Le CSV doit être encodé en UTF-8.") from exc
    if "\x00" in content:
        raise InvalidCSV("Le fichier contient des octets interdits.")
    try:
        reader = csv.DictReader(io.StringIO(content, newline=""), delimiter=";", strict=True)
        if reader.fieldnames != COLUMNS:
            raise InvalidCSV("Colonnes attendues, dans cet ordre : account;label;category;debit;credit.")
        rows: list[dict[str, str]] = []
        accounts: set[str] = set()
        for number, raw in enumerate(reader, start=2):
            if number > MAX_ROWS + 1:
                raise InvalidCSV(f"Le lot ne peut dépasser {MAX_ROWS} lignes.")
            if None in raw or any(raw.get(key) is None for key in COLUMNS):
                raise InvalidCSV(f"Ligne {number} : nombre de colonnes incorrect.")
            account = raw["account"].strip()
            label = raw["label"].strip()
            category = raw["category"].strip()
            if not account or len(account) > 40 or not label or len(label) > 200:
                raise InvalidCSV(f"Ligne {number} : compte ou libellé manquant ou trop long.")
            if any(ord(char) < 32 or ord(char) == 127 for char in account + label):
                raise InvalidCSV(f"Ligne {number} : caractère de contrôle interdit.")
            if account in accounts:
                raise InvalidCSV(f"Ligne {number} : compte dupliqué.")
            if category not in CATEGORIES:
                raise InvalidCSV(f"Ligne {number} : catégorie non prise en charge par ce modèle.")
            debit, credit = amount(raw["debit"], number), amount(raw["credit"], number)
            if Decimal(debit) > 0 and Decimal(credit) > 0:
                raise InvalidCSV(f"Ligne {number} : un solde normalisé doit être débiteur ou créditeur, pas les deux.")
            rows.append({"account": account, "label": label, "category": category, "debit": debit, "credit": credit})
            accounts.add(account)
    except (csv.Error, OverflowError) as exc:
        raise InvalidCSV("Structure CSV invalide.") from exc
    missing = CATEGORIES - {row["category"] for row in rows}
    if missing:
        raise InvalidCSV("Catégories absentes : " + ", ".join(sorted(missing)) + ". Une valeur nulle doit être renseignée explicitement.")
    return rows


def compute(rows: list[dict[str, str]]) -> tuple[dict[str, str | None], list[dict]]:
    with localcontext() as context:
        context.prec = 36
        balances = {category: Decimal("0") for category in CATEGORIES}
        total_debit = total_credit = Decimal("0")
        for row in rows:
            debit, credit = Decimal(row["debit"]), Decimal(row["credit"])
            total_debit += debit
            total_credit += credit
            balances[row["category"]] += (debit - credit) if row["category"] in DEBIT_CATEGORIES else (credit - debit)
        revenue, expenses = balances["revenue"], balances["expenses"]
        result = revenue - expenses
        equity = balances["equity"] + result
        assets = sum((balances[category] for category in ("fixed_assets", "inventory", "receivables", "cash")), Decimal("0"))
        frng = equity + balances["stable_cca"] - balances["fixed_assets"]
        bfr = balances["inventory"] + balances["receivables"] - balances["payables"]
        cash = balances["cash"]
        metrics = {
            "revenue": money(revenue), "expenses": money(expenses), "result": money(result),
            "total_assets": money(assets), "equity": money(equity), "stable_cca": money(balances["stable_cca"]),
            "frng": money(frng), "bfr": money(bfr), "net_cash": money(cash),
            "net_margin": format((result / revenue).quantize(Decimal("0.0000000001")), "f").rstrip("0").rstrip(".") if revenue > 0 else None,
        }
        checks = [
            {"code": "trial_balance", "label": "Équilibre débit / crédit", "severity": "blocking", "passed": total_debit == total_credit, "detail": f"Débit {money(total_debit)} MAD ; crédit {money(total_credit)} MAD ; écart {money(total_debit-total_credit)} MAD."},
            {"code": "balance_sheet", "label": "Équilibre du bilan simplifié", "severity": "blocking", "passed": assets == equity + balances["stable_cca"] + balances["payables"], "detail": "L’équité inclut le résultat calculé ; le modèle normalisé doit couvrir toutes ses catégories."},
            {"code": "cash_identity", "label": "FRNG − BFR = trésorerie nette", "severity": "blocking", "passed": frng - bfr == cash, "detail": f"FRNG {money(frng)} − BFR {money(bfr)} ; trésorerie source {money(cash)} MAD."},
            {"code": "category_direction", "label": "Sens des catégories du modèle", "severity": "blocking", "passed": all(value >= 0 for key, value in balances.items() if key != "equity"), "detail": "Ce premier modèle exige des agrégats non négatifs hors capitaux propres ; les cas plus complexes nécessitent un retraitement explicite."},
            {"code": "declared_mapping", "label": "Mapping explicite et périmètre simplifié", "severity": "info", "passed": True, "detail": "Balance pédagogique normalisée en MAD, hors mapping automatique CGNC et hors ESG complet. Le classement stable des CCA est une hypothèse déclarée à vérifier."},
        ]
        return metrics, checks

