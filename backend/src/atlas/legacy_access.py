"""The historical combined response is governed by the new module permissions."""
from .integration_service import require_module_access


def require_legacy_read(db, actor, company):
    # This endpoint includes raw rows, quality checks and computed indicators.
    # Published reporting is the deliberately narrower associate entitlement.
    modules = ('reporting',) if actor.role == 'associate' else ('collecte', 'fiabilisation', 'analyse_financiere')
    for module in modules:
        require_module_access(db, actor, company, module, 'read')


def require_legacy_transition(db, actor, company, action):
    require_legacy_read(db, actor, company)
    capability = {'submit': 'submit', 'review': 'review', 'approve': 'approve', 'publish': 'publish',
                  'request_changes': 'review' if actor.role == 'reviewer' else 'approve'}[action]
    require_module_access(db, actor, company, 'reporting' if action == 'publish' else 'analyse_financiere', capability)
