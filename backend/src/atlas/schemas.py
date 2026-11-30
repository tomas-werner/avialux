from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID
from pydantic import BaseModel, ConfigDict, Field, StringConstraints, StrictBool, field_validator, model_validator

from .db import aware_utc

Role = Literal["analyst", "reviewer", "director", "associate"]
Status = Literal["draft", "submitted", "reviewed", "approved", "published"]
ModuleId = Literal["dossier", "collecte", "fiabilisation", "modele_plan", "strategie", "retraitements", "analyse_financiere", "diagnostic", "risques", "juridique_fiscal", "ingenierie", "fpa", "reporting"]
ItemKind = Literal["note", "task", "assumption"]
ItemStatus = Literal["todo", "in_progress", "done"]
CodeText = Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=30)]
NameText = Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=200)]
SectorText = Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=120)]
CityText = Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=80)]
DescriptionText = Annotated[str, StringConstraints(strict=True, max_length=4000)]
CommentText = Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=2000)]


class UTCResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    @field_validator("created_at", "updated_at", "deleted_at", check_fields=False)
    @classmethod
    def dates_are_utc(cls, value):
        return aware_utc(value) if value is not None else value


class DevSessionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    persona: Role


class UserResponse(BaseModel):
    id: str
    name: str
    role: Role


class SessionResponse(BaseModel):
    user: UserResponse
    organization_id: str
    csrf_token: str


class CompanyResponse(UTCResponse):
    id: str
    organization_id: str
    code: str
    name: str
    sector: str
    city: str
    currency: str
    fiscal_year: int
    revision: int
    is_active: bool
    deleted_at: datetime | None
    updated_at: datetime


class MemberResponse(BaseModel):
    user_id: str
    name: str
    role: Role


class RevisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    expected_revision: int = Field(ge=1, strict=True)


class DeleteRequest(RevisionRequest):
    reason: CommentText


class CompanyCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    code: CodeText
    name: NameText
    sector: SectorText
    city: CityText
    fiscal_year: int = Field(ge=2000, le=2100, strict=True)
    member_ids: list[UUID] = Field(default_factory=list, max_length=500)


class CompanyPatchRequest(RevisionRequest):
    name: NameText | None = None
    sector: SectorText | None = None
    city: CityText | None = None
    is_active: StrictBool | None = None

    @field_validator("name", "sector", "city", "is_active", mode="before")
    @classmethod
    def no_explicit_null(cls, value):
        if value is None:
            raise ValueError("Une valeur modifiée ne peut pas être null.")
        return value

    @model_validator(mode="after")
    def has_change(self):
        if not (self.model_fields_set - {"expected_revision"}):
            raise ValueError("Au moins un champ à modifier est nécessaire.")
        return self


class DossierItemCreateRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    title: NameText
    description: DescriptionText = ""
    kind: ItemKind = "note"
    status: ItemStatus = "todo"
    is_active: StrictBool = True


class DossierItemPatchRequest(RevisionRequest):
    title: NameText | None = None
    description: DescriptionText | None = None
    kind: ItemKind | None = None
    status: ItemStatus | None = None
    is_active: StrictBool | None = None

    @field_validator("title", "description", "kind", "status", "is_active", mode="before")
    @classmethod
    def no_explicit_null(cls, value):
        if value is None:
            raise ValueError("Une valeur modifiée ne peut pas être null.")
        return value

    @model_validator(mode="after")
    def has_change(self):
        if not (self.model_fields_set - {"expected_revision"}):
            raise ValueError("Au moins un champ à modifier est nécessaire.")
        return self


class DossierItemResponse(UTCResponse):
    id: str
    organization_id: str
    company_id: str
    module_id: ModuleId
    title: str
    description: str
    kind: ItemKind
    status: ItemStatus
    is_active: bool
    revision: int
    deleted_at: datetime | None
    created_by: str
    updated_by: str
    created_at: datetime
    updated_at: datetime


class ImportRevisionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    expected_revision: int | None = Field(default=None, ge=1, strict=True)


class SourceResponse(BaseModel):
    filename: str
    sha256: str


class BalanceRow(BaseModel):
    account: str
    label: str
    category: str
    debit: str
    credit: str


class EditableBalanceRow(BaseModel):
    model_config = ConfigDict(extra="forbid")
    account: Annotated[str, StringConstraints(strict=True, strip_whitespace=True, min_length=1, max_length=40)]
    label: NameText
    category: Literal["fixed_assets", "inventory", "receivables", "cash", "equity", "stable_cca", "payables", "revenue", "expenses"]
    debit: Annotated[str, StringConstraints(strict=True, strip_whitespace=True, pattern=r"^[0-9]{1,14}(?:\.[0-9]{1,2})?$")]
    credit: Annotated[str, StringConstraints(strict=True, strip_whitespace=True, pattern=r"^[0-9]{1,14}(?:\.[0-9]{1,2})?$")]


class AnalysisRowsRequest(RevisionRequest):
    rows: list[EditableBalanceRow] = Field(min_length=1, max_length=2000)
    comment: CommentText


class CheckResponse(BaseModel):
    code: str
    label: str
    severity: Literal["blocking", "info"]
    passed: bool
    detail: str


class MetricsResponse(BaseModel):
    revenue: str
    expenses: str
    result: str
    total_assets: str
    equity: str
    stable_cca: str
    frng: str
    bfr: str
    net_cash: str
    net_margin: str | None


class HistoryResponse(BaseModel):
    id: str
    at: datetime
    actor: str
    action: str
    comment: str


class AuditResponse(HistoryResponse):
    company_id: str
    analysis_id: str | None
    details: dict


class AnalysisResponse(BaseModel):
    id: str
    company_id: str
    status: Status
    revision: int
    prepared_by: str
    reviewed_by: str | None
    approved_by: str | None
    updated_at: datetime
    source: SourceResponse
    rows: list[BalanceRow]
    checks: list[CheckResponse]
    metrics: MetricsResponse
    history: list[HistoryResponse]


class TransitionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    action: Literal["submit", "review", "approve", "publish", "request_changes"]
    expected_revision: int = Field(ge=1, strict=True)
    comment: str = Field(default="", max_length=2000)

