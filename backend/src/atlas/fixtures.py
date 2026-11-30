ORG_A = "10000000-0000-4000-8000-000000000001"
ORG_B = "10000000-0000-4000-8000-000000000002"
COMPANY_A = "20000000-0000-4000-8000-000000000001"
COMPANY_B = "20000000-0000-4000-8000-000000000002"
COMPANY_C = "20000000-0000-4000-8000-000000000003"
PERSONAS = {
    "analyst": ("30000000-0000-4000-8000-000000000001", "Analyste démo"),
    "reviewer": ("30000000-0000-4000-8000-000000000002", "Responsable démo"),
    "director": ("30000000-0000-4000-8000-000000000003", "Direction démo"),
    "associate": ("30000000-0000-4000-8000-000000000004", "Associé démo"),
}
EXAMPLE_CSV = """account;label;category;debit;credit
A01;Immobilisations nettes;fixed_assets;1250000.00;0.00
A02;Stocks;inventory;480000.00;0.00
A03;Créances clients;receivables;720000.00;0.00
A04;Banque;cash;350000.00;0.00
P01;Capital et réserves;equity;0.00;800000.00
P02;CCA stables dans cet exemple;stable_cca;0.00;600000.00
P03;Dettes exploitation;payables;0.00;900000.00
R01;Chiffre affaires;revenue;0.00;3200000.00
R02;Charges du lot;expenses;2700000.00;0.00
""".encode("utf-8")

