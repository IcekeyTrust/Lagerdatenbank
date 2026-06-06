from django.http import FileResponse, Http404
from django.conf import settings
from django.urls import path
import os

def apk_download(request):
    apk_path = os.path.join(settings.STATIC_ROOT, "apk", "inventory_app.apk")
    if os.path.exists(apk_path):
        return FileResponse(open(apk_path, "rb"), as_attachment=True, filename="inventory_app.apk")
    raise Http404("APK nicht gefunden")

urlpatterns = [
    path("apk/", apk_download, name="apk-download"),
]
