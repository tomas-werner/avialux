"""Strict public contracts for the integration workspace; no arbitrary table names."""
from datetime import date
from decimal import Decimal, InvalidOperation
import json
import re
from typing import Annotated, Any, Literal
from uuid import UUID

from pydantic import BaseModel, BeforeValidator, ConfigDict, Field, StrictBool, StrictInt, StringConstraints, field_validator, model_validator

ModuleId = Literal['dossier','collecte','fiabilisation','modele_plan','strategie','retraitements','analyse_financiere','diagnostic','risques','juridique_fiscal','ingenierie','fpa','reporting']
Action = Literal['read','write','submit','review','approve','publish','export']
Target = Literal['draft','submitted','reviewed','approved','published']
ResourceName = Literal['sections','metrics','checks','balance','risks','obligations','funding','scenarios','scenario_values']
Revision = Annotated[StrictInt, Field(ge=1, le=9223372036854775806)]
ShortText = Annotated[str, StringConstraints(strict=True, max_length=200)]
Description = Annotated[str, StringConstraints(strict=True, max_length=20000)]
Code = Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=80)]


def exact_decimal(value):
    if not isinstance(value, str) or not re.fullmatch(r'-?[0-9]{1,20}(?:\.[0-9]{1,8})?', value):
        raise ValueError('Un nombre décimal doit être une chaîne, sans exposant, avec au plus 20 chiffres entiers et 8 décimales.')
    result = Decimal(value)
    if not result.is_finite() or abs(result) >= Decimal('1e20'):
        raise ValueError('Montant décimal hors limites.')
    return result

DecimalValue = Annotated[Decimal, BeforeValidator(exact_decimal)]


class Contract(BaseModel):
    model_config = ConfigDict(extra='forbid')


class Expected(Contract):
    expected_revision: Revision


class PeriodCreate(Contract):
    label: Annotated[str, StringConstraints(strict=True, max_length=80)]
    start_date: date
    end_date: date
    kind: Literal['annual','interim','forecast']
    currency: Annotated[str, StringConstraints(strict=True, pattern=r'^[A-Z]{3}$')]

    @model_validator(mode='after')
    def chronological(self):
        if self.end_date < self.start_date:
            raise ValueError('La fin de période précède son début.')
        return self


class PeriodPatch(Expected):
    label: Annotated[str, StringConstraints(strict=True, max_length=80)] | None = None
    status: Literal['open','closed'] | None = None


class ModulePatch(Expected):
    enabled: StrictBool


class PermissionSet(Contract):
    user_id: UUID
    module_id: ModuleId
    actions: list[Action] = Field(max_length=7)
    expected_revisions: dict[str, Revision]

    @field_validator('actions')
    @classmethod
    def unique_actions(cls, values):
        if len(set(values)) != len(values):
            raise ValueError('Actions dupliquées.')
        if any(action != 'read' for action in values) and 'read' not in values:
            raise ValueError('Les actions métier exigent aussi le droit de lecture.')
        return values


class VersionCreate(Contract):
    title: ShortText
    parent_version_id: UUID | None = None


class VersionPatch(Expected):
    title: ShortText


class RecordCreate(Expected):
    data: dict[str, Any]


class RecordPatch(RecordCreate):
    expected_record_revision: Revision


class RecordDelete(Expected):
    expected_record_revision: Revision
    reason: Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=4000)]


class Transition(Expected):
    target: Target
    comment: Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=4000)]


class DependencyCreate(Expected):
    source_period_id: UUID
    source_module_id: ModuleId
    source_version_id: UUID
    purpose: Annotated[str, StringConstraints(strict=True, max_length=4000)] = ''


class Preferences(Contract):
    density: Literal['comfortable','compact']
    accent: Literal['blue','plum','teal']
    formPresentation: Literal['dialog','drawer']
    sidebarCollapsed: StrictBool
    portfolioView: Literal['list','cards']
    portfolioColumns: list[Literal['sector','city','year','status','source']] = Field(max_length=5)
    showKpis: StrictBool

    @field_validator('portfolioColumns')
    @classmethod
    def unique_columns(cls, values):
        if len(values) != len(set(values)):
            raise ValueError('Colonnes dupliquées.')
        return values


class PreferenceSave(Contract):
    expected_revision: Revision | None
    preferences: Preferences
    theme: Literal['light','dark','system']
    locale: Literal['fr','en','ar']


class RecordFields(Contract):
    is_active: StrictBool = True


class SectionFields(RecordFields):
    section_code: Code
    title: ShortText = ''
    narrative: Description = ''
    payload: dict[str, Any] = Field(default_factory=dict)
    visibility: Literal['internal','published'] = 'internal'

    @field_validator('payload')
    @classmethod
    def bounded_json(cls, value):
        try:
            size = len(json.dumps(value, ensure_ascii=False, allow_nan=False).encode('utf-8'))
        except (ValueError, TypeError, RecursionError) as exc:
            raise ValueError('JSON non fini ou trop complexe.') from exc
        if size > 32768:
            raise ValueError('Contenu structuré limité à 32 Kio.')
        return value


class MetricFields(RecordFields):
    metric_code: Code
    value: DecimalValue | None = None
    unit: Literal['amount','ratio','percent','days','count']
    currency: Annotated[str, StringConstraints(strict=True, pattern=r'^[A-Z]{3}$')] | None = None
    value_status: Literal['available','missing','not_applicable'] = 'available'
    missing_reason: ShortText | None = None
    method_version: Code = 'manual-v1'
    as_of: date

    @model_validator(mode='after')
    def coherent(self):
        if self.value_status == 'available' and self.value is None:
            raise ValueError('Une valeur disponible doit être renseignée.')
        if self.value_status != 'available' and (self.value is not None or not (self.missing_reason or '').strip()):
            raise ValueError('Une valeur absente exige une raison et une valeur nulle.')
        if self.unit != 'amount' and self.currency is not None:
            raise ValueError('La devise est réservée aux montants.')
        return self


class CheckFields(RecordFields):
    check_code: Code
    label: ShortText = ''
    rule_version: Code = 'manual-v1'
    severity: Literal['blocking','warning','info']
    status: Literal['pending','passed','failed','waived'] = 'pending'
    evidence: Description = ''
    waiver_reason: Description | None = None

    @model_validator(mode='after')
    def justified(self):
        if self.status == 'waived' and not (self.waiver_reason or '').strip():
            raise ValueError('Une dérogation exige une justification.')
        return self


class BalanceFields(RecordFields):
    account_code: Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=30)]
    label: ShortText
    debit: DecimalValue
    credit: DecimalValue
    category: Literal['fixed_assets','inventory','receivables','cash','equity','stable_cca','payables','revenue','expenses'] | None = None

    @model_validator(mode='after')
    def normalized(self):
        for value in (self.debit, self.credit):
            if value < 0 or value > Decimal('99999999999999.99') or value.as_tuple().exponent < -2:
                raise ValueError('Montant de balance hors limite ou de précision supérieure à deux décimales.')
        if self.debit > 0 and self.credit > 0:
            raise ValueError('Une ligne normalisée ne peut être simultanément débitrice et créditrice.')
        return self


class RiskFields(RecordFields):
    risk_code: Annotated[str, StringConstraints(strict=True, min_length=1, max_length=60)]
    label: ShortText = ''
    category: ShortText = ''
    description: Description = ''
    probability: DecimalValue | None = None
    impact_amount: DecimalValue | None = None
    currency: Annotated[str, StringConstraints(strict=True, pattern=r'^[A-Z]{3}$')] | None = None
    inherent_score: Annotated[StrictInt, Field(ge=1, le=25)]
    residual_score: Annotated[StrictInt, Field(ge=1, le=25)]
    mitigation: Description = ''
    owner_label: ShortText = ''

    @model_validator(mode='after')
    def limits(self):
        if self.probability is not None and not 0 <= self.probability <= 1:
            raise ValueError('Probabilité entre zéro et un.')
        if self.impact_amount is not None and self.impact_amount < 0:
            raise ValueError('Impact non négatif requis.')
        return self


class ObligationFields(RecordFields):
    obligation_code: Code
    label: ShortText = ''
    jurisdiction: Annotated[str, StringConstraints(strict=True, pattern=r'^[A-Z]{2}$')] = 'MA'
    legal_reference: Annotated[str, StringConstraints(strict=True, max_length=2000)] = ''
    source_url: Annotated[str, StringConstraints(strict=True, max_length=2048)] = ''
    effective_from: date
    effective_to: date | None = None
    due_date: date | None = None
    tax_base: DecimalValue | None = None
    tax_rate: DecimalValue | None = None
    amount_due: DecimalValue | None = None
    currency: Annotated[str, StringConstraints(strict=True, pattern=r'^[A-Z]{3}$')] | None = None
    status: Literal['to_verify','compliant','action_required','disputed','closed'] = 'to_verify'
    notes: Description = ''

    @model_validator(mode='after')
    def limits(self):
        if self.effective_to is not None and self.effective_to < self.effective_from:
            raise ValueError('Dates d’effet incohérentes.')
        if self.tax_rate is not None and not 0 <= self.tax_rate <= 1:
            raise ValueError('Taux entre zéro et un.')
        return self


class FundingFields(RecordFields):
    option_code: Code
    label: ShortText = ''
    kind: Literal['retained_earnings','capital','associate_account','bank_loan','lease','factoring','other']
    amount: DecimalValue
    currency: Annotated[str, StringConstraints(strict=True, pattern=r'^[A-Z]{3}$')] | None = None
    annual_rate: DecimalValue | None = None
    term_months: Annotated[StrictInt, Field(ge=1, le=1200)] | None = None
    fees: DecimalValue | None = None
    repayment_profile: Description = ''
    guarantees: Description = ''

    @model_validator(mode='after')
    def limits(self):
        if self.amount < 0 or (self.fees is not None and self.fees < 0):
            raise ValueError('Montant et frais non négatifs requis.')
        if self.annual_rate is not None and not 0 <= self.annual_rate <= 1:
            raise ValueError('Taux entre zéro et un.')
        return self


class ScenarioFields(RecordFields):
    code: Annotated[str, StringConstraints(strict=True, min_length=1, max_length=60)]
    label: ShortText = ''
    kind: Literal['baseline','upside','downside','stress','monte_carlo']
    description: Description = ''


class ScenarioValueFields(RecordFields):
    scenario_id: UUID
    value_code: Code
    bucket_date: date
    value: DecimalValue
    unit: Literal['amount','ratio','percent','days','count']
    currency: Annotated[str, StringConstraints(strict=True, pattern=r'^[A-Z]{3}$')] | None = None
    value_kind: Literal['assumption','forecast','actual','variance']


RESOURCE_SCHEMAS = {
    'sections': SectionFields, 'metrics': MetricFields, 'checks': CheckFields,
    'balance': BalanceFields, 'risks': RiskFields, 'obligations': ObligationFields,
    'funding': FundingFields, 'scenarios': ScenarioFields, 'scenario_values': ScenarioValueFields,
}
