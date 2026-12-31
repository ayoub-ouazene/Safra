from fastapi import APIRouter

from app.api.v1.health import router as health_router
from app.modules.announcements.router import router as announcements_router
from app.modules.admin.router import router as admin_router
from app.modules.memories.router import router as memories_router
from app.modules.auth.router import router as auth_router
from app.modules.billing.router import router as billing_router
from app.modules.files.router import router as files_router
from app.modules.forms.router import router as forms_router
from app.modules.notifications.router import router as notifications_router
from app.modules.profiles.router import router as profiles_router
from app.modules.reservations.locations import router as locations_router
from app.modules.reservations.router import router as reservations_router
from app.modules.trips.geocoding import router as geocoding_router
from app.modules.trips.router import router as trips_router
from app.modules.reviews.router import router as reviews_router
from app.modules.reports.router import router as reports_router
from app.modules.reminders.router import router as reminders_router
from app.modules.pricing.router import router as pricing_router

router = APIRouter()

router.include_router(geocoding_router)
router.include_router(health_router)
router.include_router(admin_router)
router.include_router(announcements_router)
router.include_router(memories_router)
router.include_router(auth_router)
router.include_router(billing_router)
router.include_router(files_router)
router.include_router(forms_router)
router.include_router(notifications_router)
router.include_router(profiles_router)
router.include_router(reservations_router)
router.include_router(locations_router)
router.include_router(trips_router)
router.include_router(reports_router)
router.include_router(reviews_router)
router.include_router(reminders_router)
router.include_router(pricing_router)
