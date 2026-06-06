# inventory/admin_api_urls.py
from django.urls import path
from .admin_views import (
    AdminSettingsAPI,
    AdminUsersAPI,
    AdminUserProfileAPI,
)

urlpatterns = [
    path("settings/", AdminSettingsAPI.as_view(), name="admin-settings"),
    path("users/", AdminUsersAPI.as_view(), name="admin-users"),
    path("user-profiles/", AdminUserProfileAPI.as_view(), name="admin-user-profiles"),
    path("settings/<int:pk>/", AdminSettingsAPI.as_view(), name="admin-settings-detail"),
    path("user-profiles/<int:pk>/", AdminUserProfileAPI.as_view(), name="admin-user-profile-detail"),
]
