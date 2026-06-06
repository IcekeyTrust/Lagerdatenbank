"""
inventory_management/api_views.py
Django REST Framework API – Serializer + ViewSets für die Mobile App.
"""
from rest_framework import serializers, viewsets, permissions, status, filters
from rest_framework.decorators import action
from rest_framework.response import Response
from django.db.models import Q
from django.contrib.auth.models import User

from inventory.models import (
    InventoryItem, Category, ApplicationTag, TagType,
    StorageLocation, Overview, BorrowedItem, ItemAttachment, ItemComment,
)

# ──────────────────────────────────────────────
# Serializer
# ──────────────────────────────────────────────

class UserSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ["id", "username", "email"]

class TagTypeSerializer(serializers.ModelSerializer):
    class Meta:
        model = TagType
        fields = "__all__"

class ApplicationTagSerializer(serializers.ModelSerializer):
    type_name = serializers.CharField(source="type.name", read_only=True, allow_null=True)

    class Meta:
        model = ApplicationTag
        fields = ["id", "name", "type", "type_name"]

class CategorySerializer(serializers.ModelSerializer):
    item_count = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = ["id", "name", "item_count"]

    def get_item_count(self, obj):
        return InventoryItem.objects.filter(category=obj).count()

class StorageLocationSerializer(serializers.ModelSerializer):
    full_path = serializers.SerializerMethodField()
    children_count = serializers.SerializerMethodField()

    class Meta:
        model = StorageLocation
        fields = ["id", "name", "parent", "full_path", "children_count", "ha_entity_id", "nfc_token"]

    def get_full_path(self, obj):
        parts = []
        current = obj
        while current:
            parts.append(current.name)
            current = current.parent
        return " > ".join(reversed(parts))

    def get_children_count(self, obj):
        return StorageLocation.objects.filter(parent=obj).count()

class OverviewSerializer(serializers.ModelSerializer):
    category_ids = serializers.SerializerMethodField()

    class Meta:
        model = Overview
        fields = [
            "id", "name", "slug", "description", "icon_emoji", "order",
            "is_active", "show_quantity", "has_locations", "has_min_stock",
            "enable_borrow", "is_consumable_mode", "require_qr",
            "enable_quick_adjust", "enable_mark_button", "show_images",
            "show_tags", "enable_advanced_filters", "enable_comments",
            "show_order_button", "category_ids",
        ]

    def get_category_ids(self, obj):
        return list(obj.categories.values_list("id", flat=True))

class InventoryItemListSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source="category.name", read_only=True, allow_null=True)
    tags = ApplicationTagSerializer(source="application_tags", many=True, read_only=True)
    storage_location_name = serializers.CharField(source="storage_location.name", read_only=True, allow_null=True)
    storage_location_path = serializers.SerializerMethodField()
    image_url = serializers.SerializerMethodField()
    stock_status = serializers.SerializerMethodField()

    class Meta:
        model = InventoryItem
        fields = [
            "id", "name", "description", "quantity", "unit", "low_quantity",
            "category", "category_name", "tags",
            "storage_location", "storage_location_name", "storage_location_path",
            "overview", "item_type", "is_favorite", "is_active",
            "barcode_text", "image", "image_url", "stock_status",
            "variant", "location_shelf", "maintenance_date", "last_used",
        ]

    def get_storage_location_path(self, obj):
        if not obj.storage_location:
            return None
        parts = []
        current = obj.storage_location
        while current:
            parts.append(current.name)
            current = current.parent
        return " > ".join(reversed(parts))

    def get_image_url(self, obj):
        if obj.image:
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(f"/media/{obj.image}")
            return f"/media/{obj.image}"
        return None

    def get_stock_status(self, obj):
        if obj.low_quantity and obj.quantity <= 0:
            return "critical"
        if obj.low_quantity and obj.quantity < obj.low_quantity:
            return "low"
        return "ok"

class InventoryItemDetailSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source="category.name", read_only=True, allow_null=True)
    tags = ApplicationTagSerializer(source="application_tags", many=True, read_only=True)
    storage_location_detail = StorageLocationSerializer(source="storage_location", read_only=True)
    overview_name = serializers.CharField(source="overview.name", read_only=True, allow_null=True)
    image_url = serializers.SerializerMethodField()
    stock_status = serializers.SerializerMethodField()
    qr_code_url = serializers.SerializerMethodField()

    class Meta:
        model = InventoryItem
        fields = [
            "id", "name", "description", "quantity", "unit", "low_quantity",
            "category", "category_name", "tags",
            "storage_location", "storage_location_detail",
            "overview", "overview_name",
            "item_type", "is_favorite", "is_active",
            "barcode_text", "image", "image_url",
            "stock_status", "qr_code_url",
            "variant", "location_shelf",
            "maintenance_date", "last_used",
            "nfc_token", "nfc_base_choice",
            "date_created",
        ]

    def get_image_url(self, obj):
        if obj.image:
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(f"/media/{obj.image}")
            return f"/media/{obj.image}"
        return None

    def get_stock_status(self, obj):
        if obj.low_quantity and obj.quantity <= 0:
            return "critical"
        if obj.low_quantity and obj.quantity < obj.low_quantity:
            return "low"
        return "ok"

    def get_qr_code_url(self, obj):
        request = self.context.get("request")
        if request:
            return request.build_absolute_uri(f"/inventory/{obj.id}/")
        return f"/inventory/{obj.id}/"

class InventoryItemWriteSerializer(serializers.ModelSerializer):
    application_tags = serializers.PrimaryKeyRelatedField(
        queryset=ApplicationTag.objects.all(), many=True, required=False
    )

    class Meta:
        model = InventoryItem
        fields = [
            "name", "description", "quantity", "unit", "low_quantity",
            "category", "application_tags",
            "storage_location", "overview",
            "item_type", "is_favorite", "is_active",
            "barcode_text", "image",
            "variant", "location_shelf",
            "maintenance_date",
        ]

class BorrowedItemSerializer(serializers.ModelSerializer):
    item_name = serializers.CharField(source="item.name", read_only=True)
    item_id = serializers.PrimaryKeyRelatedField(
        source="item", queryset=InventoryItem.objects.all()
    )

    class Meta:
        model = BorrowedItem
        fields = [
            "id", "item", "item_id", "item_name",
            "borrower", "quantity_borrowed",
            "borrowed_at", "returned", "returned_at",
            "return_date", "comment",
        ]
        read_only_fields = ["borrowed_at", "returned_at"]

class ItemAttachmentSerializer(serializers.ModelSerializer):
    file_url = serializers.SerializerMethodField()

    class Meta:
        model = ItemAttachment
        fields = ["id", "item", "label", "file", "file_url", "attachment_type", "uploaded_at"]

    def get_file_url(self, obj):
        if obj.file:
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(f"/media/{obj.file}")
            return f"/media/{obj.file}"
        return None

class ItemCommentSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source="author.username", read_only=True)

    class Meta:
        model = ItemComment
        fields = ["id", "item", "text", "author", "author_name", "created_at", "updated_at"]
        read_only_fields = ["author", "created_at", "updated_at"]


# ──────────────────────────────────────────────
# ViewSets
# ──────────────────────────────────────────────

class CategoryViewSet(viewsets.ModelViewSet):
    queryset = Category.objects.all().order_by("name")
    serializer_class = CategorySerializer
    permission_classes = [permissions.IsAuthenticated]

class ApplicationTagViewSet(viewsets.ModelViewSet):
    queryset = ApplicationTag.objects.all().order_by("name")
    serializer_class = ApplicationTagSerializer
    permission_classes = [permissions.IsAuthenticated]
    filterset_fields = ["type"]

class TagTypeViewSet(viewsets.ModelViewSet):
    queryset = TagType.objects.all().order_by("name")
    serializer_class = TagTypeSerializer
    permission_classes = [permissions.IsAuthenticated]

class StorageLocationViewSet(viewsets.ModelViewSet):
    queryset = StorageLocation.objects.all().order_by("name")
    serializer_class = StorageLocationSerializer
    permission_classes = [permissions.IsAuthenticated]

class OverviewViewSet(viewsets.ModelViewSet):
    queryset = Overview.objects.filter(is_active=True).order_by("order")
    serializer_class = OverviewSerializer
    permission_classes = [permissions.IsAuthenticated]

class InventoryItemViewSet(viewsets.ModelViewSet):
    queryset = InventoryItem.objects.all().order_by("-date_created")
    permission_classes = [permissions.IsAuthenticated]
    filter_backends = [filters.SearchFilter]
    search_fields = ["name", "description", "barcode_text"]

    def get_serializer_class(self):
        if self.action == "list":
            return InventoryItemListSerializer
        if self.action in ("create", "update", "partial_update"):
            return InventoryItemWriteSerializer
        return InventoryItemDetailSerializer

    def get_queryset(self):
        qs = super().get_queryset()
        category = self.request.query_params.get("category")
        if category:
            qs = qs.filter(category_id=category)
        tag = self.request.query_params.get("tag")
        if tag:
            qs = qs.filter(application_tags__id=tag)
        overview = self.request.query_params.get("overview")
        if overview:
            qs = qs.filter(overview__slug=overview)
        location = self.request.query_params.get("location")
        if location:
            qs = qs.filter(storage_location_id=location)
        favorites = self.request.query_params.get("favorites")
        if favorites and favorites.lower() in ("true", "1"):
            qs = qs.filter(is_favorite=True)
        return qs

    @action(detail=True, methods=["post"])
    def adjust_quantity(self, request, pk=None):
        item = self.get_object()
        try:
            delta = int(request.data.get("delta", 0))
            item.quantity += delta
            if item.quantity < 0:
                item.quantity = 0
            item.save()
            return Response({
                "quantity": item.quantity,
                "stock_status": "ok" if not item.low_quantity or item.quantity >= item.low_quantity else "low"
            })
        except (ValueError, TypeError):
            return Response({"error": "Ungültiger Wert für delta"}, status=status.HTTP_400_BAD_REQUEST)

    @action(detail=True, methods=["post"])
    def favorite(self, request, pk=None):
        item = self.get_object()
        item.is_favorite = not item.is_favorite
        item.save()
        return Response({"is_favorite": item.is_favorite})

    @action(detail=True, methods=["post"])
    def borrow(self, request, pk=None):
        item = self.get_object()
        serializer = BorrowedItemSerializer(data={
            "item": item.id,
            "borrower": request.data.get("borrower", ""),
            "quantity_borrowed": request.data.get("quantity", 1),
            "comment": request.data.get("comment", ""),
            "return_date": request.data.get("return_date"),
        })
        if serializer.is_valid():
            borrowed = serializer.save()
            qty = int(request.data.get("quantity", 1))
            item.quantity = max(0, item.quantity - qty)
            item.save()
            return Response(BorrowedItemSerializer(borrowed).data, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

class BorrowedItemViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = BorrowedItem.objects.all().order_by("-borrowed_at")
    serializer_class = BorrowedItemSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        qs = super().get_queryset()
        item_id = self.request.query_params.get("item")
        if item_id:
            qs = qs.filter(item_id=item_id)
        only_active = self.request.query_params.get("active_only")
        if only_active and only_active.lower() in ("true", "1"):
            qs = qs.filter(returned=False)
        return qs

    @action(detail=True, methods=["post"])
    def return_item(self, request, pk=None):
        borrowed = self.get_object()
        borrowed.returned = True
        borrowed.returned_at = __import__("django").utils.timezone.now()
        borrowed.save()
        borrowed.item.quantity += borrowed.quantity_borrowed
        borrowed.item.save()
        return Response(BorrowedItemSerializer(borrowed).data)

class ItemAttachmentViewSet(viewsets.ModelViewSet):
    queryset = ItemAttachment.objects.all().order_by("-uploaded_at")
    serializer_class = ItemAttachmentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        qs = super().get_queryset()
        item_id = self.request.query_params.get("item")
        if item_id:
            qs = qs.filter(item_id=item_id)
        return qs

class ItemCommentViewSet(viewsets.ModelViewSet):
    queryset = ItemComment.objects.all().order_by("-created_at")
    serializer_class = ItemCommentSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        qs = super().get_queryset()
        item_id = self.request.query_params.get("item")
        if item_id:
            qs = qs.filter(item_id=item_id)
        return qs

    def perform_create(self, serializer):
        serializer.save(author=self.request.user)

class UserViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = User.objects.all()
    serializer_class = UserSerializer
    permission_classes = [permissions.IsAuthenticated]


# ──────────────────────────────────────────────
# Admin ViewSets
# ──────────────────────────────────────────────

class GlobalSettingsSerializer(serializers.ModelSerializer):
    class Meta:
        model = __import__("inventory.models", fromlist=["GlobalSettings"]).GlobalSettings
        fields = "__all__"

class GlobalSettingsViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = __import__("inventory.models", fromlist=["GlobalSettings"]).GlobalSettings.objects.all()
    serializer_class = GlobalSettingsSerializer
    permission_classes = [permissions.IsAuthenticated]

class UserProfileSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source="user.username", read_only=True)
    allowed_overview_ids = serializers.SerializerMethodField()
    allowed_overviews = serializers.SerializerMethodField()

    class Meta:
        model = __import__("inventory.models", fromlist=["UserProfile"]).UserProfile
        fields = ["id", "user", "username", "allowed_overviews", "allowed_overview_ids"]

    def get_allowed_overview_ids(self, obj):
        return list(obj.allowed_overviews.values_list("id", flat=True))

    def get_allowed_overviews(self, obj):
        return list(obj.allowed_overviews.values("id", "name"))

class UserProfileViewSet(viewsets.ModelViewSet):
    queryset = __import__("inventory.models", fromlist=["UserProfile"]).UserProfile.objects.all()
    serializer_class = UserProfileSerializer
    permission_classes = [permissions.IsAuthenticated]

    def perform_update(self, serializer):
        allowed_ids = self.request.data.get("allowed_overview_ids", [])
        profile = serializer.save()
        OverviewModel = __import__("inventory.models", fromlist=["Overview"]).Overview
        profile.allowed_overviews.set(OverviewModel.objects.filter(id__in=allowed_ids))

