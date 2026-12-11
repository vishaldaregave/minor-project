"""FastAPI router for Authority Intelligence (Phase U9), Case Workflow (T3-4), and Establishments (Phase 7.4/7.5)."""

from __future__ import annotations

from datetime import datetime, timezone
import logging
from typing import Any

from fastapi import APIRouter, Depends, HTTPException, Query, status

from backend.app.api.dependencies import (
    get_authority_case_service,
    get_authority_intelligence_service,
    get_establishment_service,
)
from backend.app.api.errors import ErrorCode
from backend.app.api.schemas import (
    AuthorityLocationResponse,
    AuthorityOverviewResponse,
    AuthorityPriorityItemResponse,
    AuthorityPriorityQueueResponse,
    AuthorityRiskSignalResponse,
    ManufacturerIntelligenceListResponse,
    ManufacturerIntelligenceResponse,
    ProductIntelligenceListResponse,
    ProductIntelligenceResponse,
    TopViolatedRequirementResponse,
    TopViolationCategoryResponse,
)
from backend.app.auth import AuthenticatedUser, get_current_user
from backend.app.services.authority.case_service import AuthorityCaseService
from backend.app.services.authority.dependencies import require_authority_user
from backend.app.services.authority.errors import (
    AuthorityError,
    AuthorityInactiveError,
    AuthorityJurisdictionDeniedError,
    AuthorityNotProvisionedError,
    AuthorityRoleDeniedError,
    CaseNotFoundError,
    InvalidAssignmentError,
    InvalidCaseNoteError,
    InvalidJurisdictionScopeError,
    InvalidStatusTransitionError,
)
from backend.app.services.authority.intelligence import AuthorityIntelligenceService
from backend.app.services.authority.models import (
    AuthorityPrincipal,
    AuthorityPriorityItem,
)
from backend.app.services.authority.schemas import (
    AuditEventResponse,
    CaseAssignRequest,
    CaseAssignResponse,
    CaseAuditTimelineResponse,
    CaseDetailResponse,
    CaseListResponse,
    CaseNoteResponse,
    CaseNotesListResponse,
    CaseStatusTransitionRequest,
    CaseStatusTransitionResponse,
    CaseSummaryResponse,
    CreateCaseNoteRequest,
    VerifyCaseJurisdictionRequest,
    VerifyCaseJurisdictionResponse,
)
from backend.app.services.consumer_issues.models import ConsumerIssue
from backend.app.services.establishment.errors import (
    DuplicateEstablishmentError,
    EstablishmentConcurrencyError,
    EstablishmentError,
    EstablishmentInactiveError,
    EstablishmentNotFoundError,
    EstablishmentRepositoryError,
    EstablishmentUnverifiedError,
    InvalidEstablishmentDataError,
)
from backend.app.services.establishment.models import RetailEstablishment
from backend.app.services.establishment.schemas import (
    CreateEstablishmentRequest,
    EstablishmentAuditEventResponse,
    EstablishmentAuditTimelineResponse,
    EstablishmentResponse,
    PaginatedEstablishmentsResponse,
    ReviewEstablishmentRequest,
)
from backend.app.services.establishment.service import EstablishmentService
from backend.app.services.inspection.errors import InspectionNotFoundError

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/authority", tags=["Authority"])


# =====================================================================
# Mapping Helpers
# =====================================================================

def _map_priority_item(item: AuthorityPriorityItem) -> AuthorityPriorityItemResponse:
    """Convert domain AuthorityPriorityItem to Pydantic schema."""
    loc_resp = None
    if item.location:
        loc_resp = AuthorityLocationResponse(
            state_code=item.location.get("state_code"),
            district_code=item.location.get("district_code"),
            state_name=item.location.get("state_name"),
            district_name=item.location.get("district_name"),
        )

    signals_resp = [
        AuthorityRiskSignalResponse(
            code=s.code,
            severity=s.severity,
            explanation=s.explanation,
            source=s.source,
            evidence_ids=s.evidence_ids,
            requirement_ids=s.requirement_ids,
        )
        for s in item.risk_signals
    ]

    return AuthorityPriorityItemResponse(
        inspection_id=item.inspection_id,
        priority=item.priority.value if hasattr(item.priority, "value") else str(item.priority),
        priority_score=item.priority_score,
        reasons=item.reasons,
        canonical_status=item.canonical_status,
        risk_signal=item.risk_signal,
        compliance_score=item.compliance_score,
        rating=item.rating,
        failed_requirement_count=item.failed_requirement_count,
        review_required_count=item.review_required_count,
        not_visible_count=item.not_visible_count,
        risk_signals=signals_resp,
        product_summary=item.product_summary,
        identity_confidence=item.identity_confidence,
        location=loc_resp,
        created_at=item.created_at,
    )


def _map_case_summary_response(case: ConsumerIssue) -> CaseSummaryResponse:
    """Convert ConsumerIssue domain model to CaseSummaryResponse."""
    return CaseSummaryResponse(
        id=case.id,
        user_id=case.user_id,
        inspection_id=case.inspection_id,
        saved_product_id=case.saved_product_id,
        issue_type=case.issue_type,
        title=case.title,
        status=case.status,
        department=case.department,
        state_code=case.state_code,
        district_code=case.district_code,
        jurisdiction_verified=case.jurisdiction_verified,
        establishment_id=case.establishment_id,
        jurisdiction_provenance=case.jurisdiction_provenance or "UNVERIFIED",
        jurisdiction_verified_at=case.jurisdiction_verified_at,
        jurisdiction_verified_by=case.jurisdiction_verified_by,
        assigned_officer_id=case.assigned_officer_id,
        assigned_at=case.assigned_at,
        assigned_by=case.assigned_by,
        created_at=case.created_at,
        updated_at=case.updated_at or case.created_at,
    )


def _map_case_detail_response(case: ConsumerIssue) -> CaseDetailResponse:
    """Convert ConsumerIssue domain model to CaseDetailResponse."""
    return CaseDetailResponse(
        id=case.id,
        user_id=case.user_id,
        inspection_id=case.inspection_id,
        saved_product_id=case.saved_product_id,
        issue_type=case.issue_type,
        title=case.title,
        description=case.description,
        status=case.status,
        resolution_notes=case.resolution_notes,
        evidence_images=case.evidence_images,
        department=case.department,
        state_code=case.state_code,
        district_code=case.district_code,
        jurisdiction_verified=case.jurisdiction_verified,
        establishment_id=case.establishment_id,
        jurisdiction_provenance=case.jurisdiction_provenance or "UNVERIFIED",
        jurisdiction_verified_at=case.jurisdiction_verified_at,
        jurisdiction_verified_by=case.jurisdiction_verified_by,
        assigned_officer_id=case.assigned_officer_id,
        assigned_at=case.assigned_at,
        assigned_by=case.assigned_by,
        created_at=case.created_at,
        updated_at=case.updated_at or case.created_at,
    )


def _map_establishment_response(est: RetailEstablishment) -> EstablishmentResponse:
    """Convert RetailEstablishment domain model to EstablishmentResponse."""
    return EstablishmentResponse(
        id=est.id,
        trade_name=est.trade_name,
        legal_name=est.legal_name,
        gstin=est.gstin,
        lm_license_number=est.lm_license_number,
        shop_establishment_number=est.shop_establishment_number,
        state_code=est.state_code,
        district_code=est.district_code,
        pincode=est.pincode,
        physical_address=est.physical_address,
        verification_status=est.verification_status,
        verification_provenance=est.verification_provenance,
        verification_authority_id=est.verification_authority_id,
        verification_date=est.verification_date,
        verification_notes=est.verification_notes,
        is_active=est.is_active,
        created_by=est.created_by,
        updated_by=est.updated_by,
        created_at=est.created_at,
        updated_at=est.updated_at or est.created_at,
    )


def _translate_authority_or_establishment_error(exc: Exception) -> HTTPException:
    """Map domain errors from AuthorityCaseService / EstablishmentService to HTTPException."""
    if isinstance(exc, HTTPException):
        return exc

    if isinstance(exc, (AuthorityInactiveError, AuthorityJurisdictionDeniedError, AuthorityRoleDeniedError, AuthorityNotProvisionedError)):
        return HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail={
                "code": ErrorCode.FORBIDDEN.value,
                "message": exc.message,
                "details": exc.details,
            },
        )

    if isinstance(exc, CaseNotFoundError):
        return HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail={
                "code": ErrorCode.CONSUMER_ISSUE_NOT_FOUND.value,
                "message": exc.message,
                "details": exc.details,
            },
        )

    if isinstance(exc, EstablishmentNotFoundError):
        return HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail={
                "code": ErrorCode.ESTABLISHMENT_NOT_FOUND.value,
                "message": exc.message,
                "details": exc.details,
            },
        )

    if isinstance(exc, DuplicateEstablishmentError):
        return HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={
                "code": ErrorCode.DUPLICATE_ESTABLISHMENT.value,
                "message": exc.message,
                "details": exc.details,
            },
        )

    if isinstance(exc, EstablishmentConcurrencyError):
        return HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail={
                "code": ErrorCode.CONCURRENT_UPDATE_CONFLICT.value,
                "message": exc.message,
                "details": exc.details,
            },
        )

    if isinstance(exc, (InvalidAssignmentError, InvalidStatusTransitionError)):
        is_conflict = bool(exc.details.get("conflict"))
        return HTTPException(
            status_code=status.HTTP_409_CONFLICT if is_conflict else 422,
            detail={
                "code": ErrorCode.INVALID_INSPECTION_STATE.value if is_conflict else ErrorCode.INVALID_REQUEST.value,
                "message": exc.message,
                "details": exc.details,
            },
        )

    if isinstance(
        exc,
        (
            InvalidCaseNoteError,
            InvalidJurisdictionScopeError,
            EstablishmentUnverifiedError,
            EstablishmentInactiveError,
            InvalidEstablishmentDataError,
        ),
    ):
        err_code = exc.details.get("code") or ErrorCode.INVALID_REQUEST.value
        return HTTPException(
            status_code=422,
            detail={
                "code": str(err_code),
                "message": exc.message,
                "details": exc.details,
            },
        )

    if isinstance(exc, EstablishmentRepositoryError):
        logger.error("Establishment repository failure: %s", exc)
        return HTTPException(
            status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
            detail={
                "code": ErrorCode.INTERNAL_ERROR.value,
                "message": "An internal database error occurred while processing the establishment request.",
                "details": {},
            },
        )

    logger.error("Unexpected authority workflow failure: %s", exc, exc_info=True)
    return HTTPException(
        status_code=status.HTTP_500_INTERNAL_SERVER_ERROR,
        detail={
            "code": ErrorCode.INTERNAL_ERROR.value,
            "message": "An unexpected internal server error occurred.",
            "details": {},
        },
    )


# =====================================================================
# Phase U9 — Authority Intelligence Endpoints
# =====================================================================

@router.get("/intelligence/priorities", response_model=AuthorityPriorityQueueResponse)
def get_priorities_queue(
    min_priority: str | None = Query(
        default=None,
        description="Filter by minimum priority level: CRITICAL, HIGH, MEDIUM, LOW, INFORMATIONAL",
    ),
    status: str | None = Query(
        default=None,
        description="Filter by canonical inspection status: PASS, FAIL, REVIEW_REQUIRED",
    ),
    state_code: str | None = Query(
        default=None,
        description="Filter by 2-letter state code (e.g. MH, DL)",
    ),
    district_code: str | None = Query(
        default=None,
        description="Filter by district code (e.g. PUN)",
    ),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    current_user: AuthenticatedUser = Depends(get_current_user),
    authority_service: AuthorityIntelligenceService = Depends(get_authority_intelligence_service),
) -> AuthorityPriorityQueueResponse:
    """Retrieve prioritized inspection enforcement queue for authority review."""
    items, total = authority_service.get_priority_queue(
        min_priority=min_priority,
        status_filter=status,
        state_filter=state_code,
        district_filter=district_code,
        limit=limit,
        offset=offset,
    )

    return AuthorityPriorityQueueResponse(
        total_count=total,
        items=[_map_priority_item(item) for item in items],
    )


@router.get("/intelligence/inspections/{inspection_id}", response_model=AuthorityPriorityItemResponse)
def get_inspection_detail_intelligence(
    inspection_id: str,
    current_user: AuthenticatedUser = Depends(get_current_user),
    authority_service: AuthorityIntelligenceService = Depends(get_authority_intelligence_service),
) -> AuthorityPriorityItemResponse:
    """Retrieve typed intelligence and priority ranking for a single inspection."""
    try:
        item = authority_service.get_inspection_detail_intelligence(inspection_id=inspection_id)
        return _map_priority_item(item)
    except InspectionNotFoundError as e:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail={
                "code": "INSPECTION_NOT_FOUND",
                "message": str(e),
                "details": {"inspection_id": inspection_id},
            },
        )


@router.get("/intelligence/manufacturers", response_model=ManufacturerIntelligenceListResponse)
def get_manufacturer_intelligence(
    min_inspections: int = Query(default=1, ge=1),
    search: str | None = Query(default=None, description="Search manufacturer by name substring"),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    current_user: AuthenticatedUser = Depends(get_current_user),
    authority_service: AuthorityIntelligenceService = Depends(get_authority_intelligence_service),
) -> ManufacturerIntelligenceListResponse:
    """Retrieve aggregated compliance profiles across manufacturers with verified identity."""
    summaries, total = authority_service.get_manufacturer_summaries(
        min_inspections=min_inspections,
        search=search,
        limit=limit,
        offset=offset,
    )

    items = [
        ManufacturerIntelligenceResponse(
            manufacturer_name=s.manufacturer_name,
            inspection_count=s.inspection_count,
            pass_count=s.pass_count,
            fail_count=s.fail_count,
            review_count=s.review_count,
            observed_issue_rate=s.observed_issue_rate,
            repeat_issue_count=s.repeat_issue_count,
            top_violation_categories=[
                TopViolationCategoryResponse(
                    category=c["category"],
                    failure_count=c["failure_count"],
                )
                for c in s.top_violation_categories
            ],
            identity_confidence=s.identity_confidence,
            trend=s.trend.value if hasattr(s.trend, "value") else str(s.trend),
            last_inspected_at=s.last_inspected_at,
            disclaimer=s.disclaimer,
        )
        for s in summaries
    ]

    return ManufacturerIntelligenceListResponse(
        total_count=total,
        items=items,
    )


@router.get("/intelligence/products", response_model=ProductIntelligenceListResponse)
def get_product_intelligence(
    commodity: str | None = Query(default=None, description="Filter by legal metrology commodity"),
    brand: str | None = Query(default=None, description="Filter by brand name"),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    current_user: AuthenticatedUser = Depends(get_current_user),
    authority_service: AuthorityIntelligenceService = Depends(get_authority_intelligence_service),
) -> ProductIntelligenceListResponse:
    """Retrieve aggregated compliance profiles across products and commodities."""
    summaries, total = authority_service.get_product_summaries(
        commodity_filter=commodity,
        brand_filter=brand,
        limit=limit,
        offset=offset,
    )

    items = [
        ProductIntelligenceResponse(
            product_key=p.product_key,
            brand=p.brand,
            generic_name=p.generic_name,
            commodity=p.commodity,
            barcode=p.barcode,
            inspection_count=p.inspection_count,
            pass_count=p.pass_count,
            fail_count=p.fail_count,
            review_count=p.review_count,
            observed_issue_rate=p.observed_issue_rate,
            top_violation_categories=[
                TopViolationCategoryResponse(
                    category=c["category"],
                    failure_count=c["failure_count"],
                )
                for c in p.top_violation_categories
            ],
            identity_confidence=p.identity_confidence,
            trend=p.trend.value if hasattr(p.trend, "value") else str(p.trend),
            last_inspected_at=p.last_inspected_at,
        )
        for p in summaries
    ]

    return ProductIntelligenceListResponse(
        total_count=total,
        items=items,
    )


@router.get("/intelligence/overview", response_model=AuthorityOverviewResponse)
def get_authority_overview(
    current_user: AuthenticatedUser = Depends(get_current_user),
    authority_service: AuthorityIntelligenceService = Depends(get_authority_intelligence_service),
) -> AuthorityOverviewResponse:
    """Retrieve high-level overview metrics for authority decision support dashboard."""
    metrics = authority_service.get_overview_metrics()

    return AuthorityOverviewResponse(
        total_completed_inspections=metrics.total_completed_inspections,
        critical_priority_count=metrics.critical_priority_count,
        high_priority_count=metrics.high_priority_count,
        medium_priority_count=metrics.medium_priority_count,
        low_priority_count=metrics.low_priority_count,
        overall_observed_issue_rate=metrics.overall_observed_issue_rate,
        active_manufacturers_tracked=metrics.active_manufacturers_tracked,
        top_violated_requirements=[
            TopViolatedRequirementResponse(
                requirement=r["requirement"],
                failure_count=r["failure_count"],
            )
            for r in metrics.top_violated_requirements
        ],
        generated_at=metrics.generated_at,
    )


# =====================================================================
# T3-4 — Authority Case Investigation Workflow Endpoints
# =====================================================================

@router.get("/cases", response_model=CaseListResponse)
def list_authority_cases(
    status_filter: str | None = Query(default=None, alias="status"),
    issue_type: str | None = Query(default=None),
    assigned: bool | None = Query(default=None),
    my_cases: bool = Query(default=False),
    limit: int = Query(default=20, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> CaseListResponse:
    """List verified consumer complaints strictly bounded by officer department & jurisdiction."""
    try:
        cases, total = case_service.list_cases(
            authority=authority,
            status=status_filter,
            issue_type=issue_type,
            assigned=assigned,
            my_cases=my_cases,
            limit=limit,
            offset=offset,
        )
        return CaseListResponse(
            items=[_map_case_summary_response(c) for c in cases],
            total=total,
            limit=limit,
            offset=offset,
        )
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.get("/cases/{case_id}", response_model=CaseDetailResponse)
def get_authority_case_detail(
    case_id: str,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> CaseDetailResponse:
    """Retrieve detailed case record enforcing jurisdiction boundaries."""
    try:
        case = case_service.get_case_details(authority=authority, case_id=case_id)
        return _map_case_detail_response(case)
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.post("/cases/{case_id}/assign", response_model=CaseAssignResponse)
def assign_authority_case(
    case_id: str,
    request: CaseAssignRequest,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> CaseAssignResponse:
    """Assign primary investigating officer (self-assignment with optimistic concurrency guard)."""
    try:
        saved_case, audit_event = case_service.assign_officer(
            authority=authority,
            case_id=case_id,
            target_officer_id=request.officer_user_id,
            expected_assigned_officer_id=request.expected_assigned_officer_id,
            expect_unassigned=request.expect_unassigned,
        )
        return CaseAssignResponse(
            case_id=saved_case.id,
            assigned_officer_id=saved_case.assigned_officer_id or authority.user_id,
            assigned_by=saved_case.assigned_by or authority.user_id,
            assigned_at=saved_case.assigned_at or audit_event.created_at,
            event_id=audit_event.id,
        )
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.get("/cases/{case_id}/notes", response_model=CaseNotesListResponse)
def list_case_notes(
    case_id: str,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> CaseNotesListResponse:
    """List confidential internal investigation notes for a case."""
    try:
        notes = case_service.list_investigation_notes(authority=authority, case_id=case_id)
        items = [
            CaseNoteResponse(
                id=n.id,
                issue_id=n.issue_id,
                author_id=n.author_id,
                note_text=n.note_text,
                is_internal=n.is_internal,
                created_at=n.created_at,
                updated_at=n.updated_at or n.created_at,
            )
            for n in notes
        ]
        return CaseNotesListResponse(items=items, total=len(items))
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.post("/cases/{case_id}/notes", response_model=CaseNoteResponse, status_code=status.HTTP_201_CREATED)
def add_case_note(
    case_id: str,
    request: CreateCaseNoteRequest,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> CaseNoteResponse:
    """Add a confidential investigation note atomically with audit logging."""
    try:
        note, _ = case_service.add_investigation_note(
            authority=authority,
            case_id=case_id,
            note_text=request.note_text,
        )
        return CaseNoteResponse(
            id=note.id,
            issue_id=note.issue_id,
            author_id=note.author_id,
            note_text=note.note_text,
            is_internal=note.is_internal,
            created_at=note.created_at,
            updated_at=note.updated_at or note.created_at,
        )
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.patch("/cases/{case_id}/status", response_model=CaseStatusTransitionResponse)
def transition_case_status(
    case_id: str,
    request: CaseStatusTransitionRequest,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> CaseStatusTransitionResponse:
    """Transition case lifecycle status with mandatory concurrency guard & audit trail."""
    try:
        saved_case, audit_event = case_service.transition_status(
            authority=authority,
            case_id=case_id,
            new_status=request.new_status,
            resolution_notes=request.resolution_notes,
            expected_status=request.expected_status,
        )
        return CaseStatusTransitionResponse(
            case_id=saved_case.id,
            previous_status=audit_event.previous_state or "",
            new_status=saved_case.status,
            resolution_notes=saved_case.resolution_notes,
            updated_at=saved_case.updated_at or audit_event.created_at,
            event_id=audit_event.id,
        )
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.get("/cases/{case_id}/audit-timeline", response_model=CaseAuditTimelineResponse)
def get_case_audit_timeline(
    case_id: str,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> CaseAuditTimelineResponse:
    """Retrieve immutable audit timeline for an authorized case."""
    try:
        events = case_service.list_audit_events(authority=authority, case_id=case_id)
        items = [
            AuditEventResponse(
                id=e.id,
                issue_id=e.issue_id,
                actor_id=e.actor_id,
                actor_role=e.actor_role,
                event_type=e.event_type,
                previous_state=e.previous_state,
                new_state=e.new_state,
                metadata=e.metadata,
                created_at=e.created_at,
            )
            for e in events
        ]
        return CaseAuditTimelineResponse(items=items, total=len(items))
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.post("/cases/{case_id}/verify-jurisdiction", response_model=VerifyCaseJurisdictionResponse)
def verify_case_jurisdiction(
    case_id: str,
    request: VerifyCaseJurisdictionRequest,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    case_service: AuthorityCaseService = Depends(get_authority_case_service),
) -> VerifyCaseJurisdictionResponse:
    """Atomically verify complaint jurisdiction against a verified retail establishment."""
    try:
        saved_case, audit_event = case_service.verify_case_jurisdiction(
            authority=authority,
            case_id=case_id,
            establishment_id=request.establishment_id,
            provenance=request.provenance,
            verification_notes=request.verification_notes,
        )
        verified_at = saved_case.jurisdiction_verified_at or audit_event.created_at
        verified_by = saved_case.jurisdiction_verified_by or authority.user_id
        return VerifyCaseJurisdictionResponse(
            case_id=saved_case.id,
            establishment_id=saved_case.establishment_id or request.establishment_id,
            state_code=saved_case.state_code or "",
            district_code=saved_case.district_code or "",
            jurisdiction_verified=saved_case.jurisdiction_verified,
            jurisdiction_provenance=saved_case.jurisdiction_provenance or request.provenance,
            verified_at=verified_at,
            verified_by=verified_by,
            audit_event_id=audit_event.id,
            jurisdiction_verified_at=verified_at,
            jurisdiction_verified_by=verified_by,
            event_id=audit_event.id,
        )
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


# =====================================================================
# Phase 7.4 / 7.5 — Retail Establishment Management Endpoints
# =====================================================================

@router.post("/establishments", response_model=EstablishmentResponse, status_code=status.HTTP_201_CREATED)
def create_establishment(
    request: CreateEstablishmentRequest,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    est_service: EstablishmentService = Depends(get_establishment_service),
) -> EstablishmentResponse:
    """Onboard a new retail commercial premises in PENDING verification status."""
    try:
        est = est_service.create_establishment(authority=authority, data=request)
        return _map_establishment_response(est)
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.get("/establishments", response_model=PaginatedEstablishmentsResponse)
def list_establishments(
    district_code: str | None = Query(default=None),
    verification_status: str | None = Query(default=None),
    is_active: bool | None = Query(default=None),
    limit: int = Query(default=50, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    authority: AuthorityPrincipal = Depends(require_authority_user),
    est_service: EstablishmentService = Depends(get_establishment_service),
) -> PaginatedEstablishmentsResponse:
    """List establishments scoped strictly to officer's authorized state and districts."""
    try:
        items, total = est_service.list_establishments(
            authority=authority,
            district_code=district_code,
            verification_status=verification_status,
            is_active=is_active,
            limit=limit,
            offset=offset,
        )
        return PaginatedEstablishmentsResponse(
            items=[_map_establishment_response(est) for est in items],
            total=total,
            limit=limit,
            offset=offset,
        )
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.get("/establishments/{establishment_id}", response_model=EstablishmentResponse)
def get_establishment(
    establishment_id: str,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    est_service: EstablishmentService = Depends(get_establishment_service),
) -> EstablishmentResponse:
    """Retrieve details of a single retail establishment."""
    try:
        est = est_service.get_establishment(authority=authority, establishment_id=establishment_id)
        return _map_establishment_response(est)
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.post("/establishments/{establishment_id}/review", response_model=EstablishmentResponse)
def review_establishment(
    establishment_id: str,
    request: ReviewEstablishmentRequest,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    est_service: EstablishmentService = Depends(get_establishment_service),
) -> EstablishmentResponse:
    """Atomically review (VERIFY, SUSPEND, REVOKE) a retail establishment with optimistic locking."""
    try:
        updated_est, _ = est_service.review_establishment(
            authority=authority,
            establishment_id=establishment_id,
            action=request.action,
            expected_status=request.expected_status,
            notes=request.get_notes(),
            provenance=request.provenance,
        )
        return _map_establishment_response(updated_est)
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc


@router.get("/establishments/{establishment_id}/audit-timeline", response_model=EstablishmentAuditTimelineResponse)
def get_establishment_audit_timeline(
    establishment_id: str,
    authority: AuthorityPrincipal = Depends(require_authority_user),
    est_service: EstablishmentService = Depends(get_establishment_service),
) -> EstablishmentAuditTimelineResponse:
    """Retrieve chronological audit timeline for an establishment within officer jurisdiction."""
    try:
        events = est_service.get_establishment_audit_timeline(
            authority=authority,
            establishment_id=establishment_id,
        )
        mapped = []
        for e in events:
            created_raw = e.get("created_at")
            if isinstance(created_raw, str):
                created_dt = datetime.fromisoformat(created_raw.replace("Z", "+00:00"))
            elif isinstance(created_raw, datetime):
                created_dt = created_raw
            else:
                created_dt = datetime.now(timezone.utc)
            mapped.append(
                EstablishmentAuditEventResponse(
                    id=str(e["id"]),
                    establishment_id=str(e.get("establishment_id", establishment_id)),
                    actor_id=str(e.get("actor_id", "")),
                    actor_role=str(e.get("actor_role", "authority")),
                    action=str(e.get("action", "")),
                    event_type=str(e.get("event_type", "")),
                    previous_status=str(e.get("previous_status", "")),
                    new_status=str(e.get("new_status", "")),
                    previous_is_active=bool(e.get("previous_is_active", True)),
                    new_is_active=bool(e.get("new_is_active", True)),
                    notes=e.get("notes"),
                    provenance=str(e.get("provenance", "MANUAL")),
                    metadata=e.get("metadata") or {},
                    created_at=created_dt,
                )
            )
        return EstablishmentAuditTimelineResponse(
            establishment_id=establishment_id,
            items=mapped,
            total=len(mapped),
        )
    except Exception as exc:
        raise _translate_authority_or_establishment_error(exc) from exc
