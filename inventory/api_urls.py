# inventory/api_urls.py
from django.urls import path, include
from rest_framework.routers import DefaultRouter
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView

from . import api_views

router = DefaultRouter()
router.register(r"items", api_views.InventoryItemViewSet, basename="api-item")
router.register(r"categories", api_views.CategoryViewSet, basename="api-category")
router.register(r"tags", api_views.ApplicationTagViewSet, basename="api-tag")
router.register(r"tag-types", api_views.TagTypeViewSet, basename="api-tagtype")
router.register(r"storage-locations", api_views.StorageLocationViewSet, basename="api-storage")
router.register(r"overviews", api_views.OverviewViewSet, basename="api-overview")
router.register(r"borrow", api_views.BorrowedItemViewSet, basename="api-borrow")
router.register(r"attachments", api_views.ItemAttachmentViewSet, basename="api-attachment")
router.register(r"comments", api_views.ItemCommentViewSet, basename="api-comment")

urlpatterns = [
    path("login/", TokenObtainPairView.as_view(), name="api-login"),
    path("refresh/", TokenRefreshView.as_view(), name="api-refresh"),

    path("borrow/<int:pk>/return/",
         api_views.BorrowedItemViewSet.as_view({"post": "return_item"}),
         name="api-borrow-return"),

    path("admin/", include("inventory.admin_api_urls")),
]

urlpatterns += router.urls
