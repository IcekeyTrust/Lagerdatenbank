"""
inventory_management/api_urls.py
API-Router für die Mobile App.
"""
from django.urls import path, include
from rest_framework.routers import DefaultRouter

from . import api_views

# Haupt-Router
router = DefaultRouter()
router.register(r"items", api_views.InventoryItemViewSet, basename="api-item")
router.register(r"categories", api_views.CategoryViewSet, basename="api-category")
router.register(r"tags", api_views.ApplicationTagViewSet, basename="api-tag")
router.register(r"tag-types", api_views.TagTypeViewSet, basename="api-tagtype")
router.register(r"storage-locations", api_views.StorageLocationViewSet, basename="api-storagelocation")
router.register(r"overviews", api_views.OverviewViewSet, basename="api-overview")
router.register(r"borrow", api_views.BorrowedItemViewSet, basename="api-borrow")
router.register(r"attachments", api_views.ItemAttachmentViewSet, basename="api-attachment")
router.register(r"comments", api_views.ItemCommentViewSet, basename="api-comment")
router.register(r"users", api_views.UserViewSet, basename="api-user")

# Admin-Router
admin_router = DefaultRouter()
admin_router.register(r"settings", api_views.GlobalSettingsViewSet, basename="api-admin-settings")
admin_router.register(r"user-profiles", api_views.UserProfileViewSet, basename="api-admin-userprofile")

# Alles in urlpatterns
urlpatterns = router.urls + [
    path("admin/", include(admin_router.urls)),
]
