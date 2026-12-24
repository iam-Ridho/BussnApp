from fastapi import FastAPI

from app.api import (
    action_plan,
    ai,
    anomalies,
    auth,
    business,
    catalog,
    diagnosis,
    growth,
    health,
    imports,
    jobs,
    me,
    problems,
    receipts,
    reports,
    sync,
    transactions,
)
from app.core.errors import register_exception_handlers
from app.core.observability import init_sentry
from app.core.security_headers import SecurityHeadersMiddleware

init_sentry()
app = FastAPI(title="BussnApp API", version="0.1.0", docs_url="/docs")
app.add_middleware(SecurityHeadersMiddleware)
register_exception_handlers(app)

app.include_router(health.router, prefix="/api/v1")
app.include_router(auth.router, prefix="/api/v1")
app.include_router(me.router, prefix="/api/v1")
app.include_router(business.router, prefix="/api/v1")
app.include_router(transactions.router, prefix="/api/v1")
app.include_router(imports.router, prefix="/api/v1")
app.include_router(sync.router, prefix="/api/v1")
app.include_router(catalog.router, prefix="/api/v1")
app.include_router(receipts.router, prefix="/api/v1")
app.include_router(reports.router, prefix="/api/v1")
app.include_router(diagnosis.router, prefix="/api/v1")
app.include_router(problems.router, prefix="/api/v1")
app.include_router(anomalies.router, prefix="/api/v1")
app.include_router(growth.router, prefix="/api/v1")
app.include_router(ai.router, prefix="/api/v1")
app.include_router(action_plan.router, prefix="/api/v1")
app.include_router(jobs.router, prefix="/api/v1")
