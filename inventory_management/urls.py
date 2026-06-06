# inventory_management/urls.py

"""inventory_management URL Configuration"""

from django.urls import path, include
from django.conf import settings
from django.conf.urls.static import static

from inventory import views
from .admin_site import superuser_admin_site

urlpatterns = [
    # 🔧 Custom Admin (nur Superuser)
    path('admin/', superuser_admin_site.urls),

    # 🔄 API-Endpunkt für externe Steuerung
    path('api/mark-item/<int:item_id>/', views.MarkItemAPI.as_view(), name='mark-item-api'),

    # 🌐 App-Routen
    path('', include('inventory.urls')),
]

# 🖼️ Medien-Dateien im Debug-Modus bereitstellen
if settings.DEBUG:
    urlpatterns += static(settings.MEDIA_URL, document_root=settings.MEDIA_ROOT)

# APK-Download
urlpatterns += [
    path("api/download/", include("inventory_management.download_urls")),
]

# == JWT Auth Endpoints für Mobile App ==
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
urlpatterns += [
    path("api/login/", TokenObtainPairView.as_view(), name="api-login"),
    path("api/refresh/", TokenRefreshView.as_view(), name="api-refresh"),
]

# == REST API für Mobile App (Serializer + ViewSets) ==
from inventory_management.api_urls import urlpatterns as api_urlpatterns
urlpatterns += [
    path("api/", include(api_urlpatterns)),
]
