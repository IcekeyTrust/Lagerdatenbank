# inventory/api_views.py
"""
DRF-API-Views für die inventory_app mobile App.
"""
from rest_framework import viewsets, serializers, permissions, status
from rest_framework.decorators import action
from rest_framework.response import Response
from django.shortcuts import get_object_or_404

from .models import (
    InventoryItem, Category, ApplicationTag, TagType,
    StorageLocation, Overview, BorrowedItem, ItemAttachment,
    ItemComment, GlobalSettings,
)

# ─── Serializer ────────────────────────────────────────────────────

class CategorySerializer(serializers.ModelSerializer):
    class Meta:
        model = Category
        fields = "__all__"


class TagTypeSerializer(serializers.ModelSerializer):
    class Meta:
        model = TagType
        fields = "__all__"


class ApplicationTagSerializer(serializers.ModelSerializer):
    type_name = serializers.CharField(source="type.name", read_only=True)

    class Meta:
        model = ApplicationTag
        fields = "__all__"


class StorageLocationSerializer(serializers.ModelSerializer):
    full_path = serializers.SerializerMethodField()

    class Meta:
        model = StorageLocation
        fields = "__all__"

    def get_full_path(self, obj):
        parts = []
        p = obj
        while p:
            parts.append(p.name)
            p = p.parent
        return " > ".join(reversed(parts))


class OverviewSerializer(serializers.ModelSerializer):
    class Meta:
        model = Overview
        fields = "__all__"


class StorageLocationNestedSerializer(serializers.ModelSerializer):
    children = serializers.SerializerMethodField()

    class Meta:
        model = StorageLocation
        fields = ["id", "name", "parent", "children"]

    def get_children(self, obj):
        qs = StorageLocation.objects.filter(parent=obj).order_by("name")
        return StorageLocationNestedSerializer(qs, many=True).data


class InventoryItemListSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source="category.name", read_only=True, allow_null=True)
    tags = ApplicationTagSerializer(many=True, read_only=True)
    storage_location_name = serializers.CharField(
        source="storage_location.name", read_only=True, allow_null=True
    )
    storage_location_path = serializers.SerializerMethodField()
    overview_name = serializers.CharField(source="overview.name", read_only=True, allow_null=True)
    image_url = serializers.SerializerMethodField()

    class Meta:
        model = InventoryItem
        fields = [
            "id", "name", "description", "quantity", "unit",
            "category", "category_name", "tags", "storage_location",
            "storage_location_name", "storage_location_path",
            "overview", "overview_name", "is_favorite",
            "item_type", "barcode", "barcode_text", "image", "image_url",
            "date_created", "is_active",
        ]

    def get_storage_location_path(self, obj):
        if not obj.storage_location:
            return None
        parts = []
        p = obj.storage_location
        while p:
            parts.append(p.name)
            p = p.parent
        return " > ".join(reversed(parts))

    def get_image_url(self, obj):
        if obj.image and hasattr(obj.image, "url"):
            request = self.context.get("request")
            if request:
                return request.build_absolute_uri(obj.image.url)
            return obj.image.url
        return None


class InventoryItemDetailSerializer(InventoryItemListSerializer):
    comments = serializers.SerializerMethodField()
    borrows = serializers.SerializerMethodField()

    class Meta(InventoryItemListSerializer.Meta):
        fields = InventoryItemListSerializer.Meta.fields + [
            "low_quantity", "location_letter", "location_number",
            "location_shelf", "nfc_token", "nfc_base_choice",
            "order_link", "last_used", "maintenance_date",
            "comments", "borrows",
        ]

    def get_comments(self, obj):
        qs = ItemComment.objects.filter(item=obj).order_by("-created_at")[:20]
        return ItemCommentSerializer(qs, many=True, context=self.context).data

    def get_borrows(self, obj):
        qs = BorrowedItem.objects.filter(item=obj, returned=False)
        return BorrowedItemSerializer(qs, many=True, context=self.context).data


class InventoryItemCreateUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = InventoryItem
        fields = [
            "name", "description", "quantity", "unit",
            "category", "storage_location", "overview",
            "is_favorite", "item_type", "barcode", "barcode_text",
            "nfc_token", "nfc_base_choice",
            "location_letter", "location_number", "location_shelf",
            "order_link", "image", "is_active",
        ]


class BorrowedItemSerializer(serializers.ModelSerializer):
    item_name = serializers.CharField(source="item.name", read_only=True)

    class Meta:
        model = BorrowedItem
        fields = "__all__"
        read_only_fields = ["borrowed_at", "returned_at"]


class ItemAttachmentSerializer(serializers.ModelSerializer):
    class Meta:
        model = ItemAttachment
        fields = "__all__"


class ItemCommentSerializer(serializers.ModelSerializer):
    author_name = serializers.CharField(source="author.username", read_only=True)

    class Meta:
        model = ItemComment
        fields = "__all__"
        read_only_fields = ["author", "created_at", "updated_at"]


class GlobalSettingsSerializer(serializers.ModelSerializer):
    class Meta:
        model = GlobalSettings
        fields = "__all__"


# ─── ViewSets ──────────────────────────────────────────────────────

class InventoryItemViewSet(viewsets.ModelViewSet):
    queryset = InventoryItem.objects.select_related(
        "category", "storage_location", "overview"
    ).prefetch_related("tags")

    def get_serializer_class(self):
        if self.action in ("create", "partial_update", "update"):
            return InventoryItemCreateUpdateSerializer
        if self.action == "list":
            return InventoryItemListSerializer
        return InventoryItemDetailSerializer

    def get_queryset(self):
        qs = super().get_queryset()
        # Filter
        category = self.request.query_params.get("category")
        if category:
            qs = qs.filter(category_id=category)
        tag = self.request.query_params.get("tag")
        if tag:
            qs = qs.filter(tags__id=tag)
        overview = self.request.query_params.get("overview")
        if overview:
            qs = qs.filter(overview_id=overview)
        search = self.request.query_params.get("search", "").strip()
        if search:
            from django.db.models import Q
            qs = qs.filter(
                Q(name__icontains=search) |
                Q(description__icontains=search) |
                Q(barcode__icontains=search) |
                Q(barcode_text__icontains=search)
            )
        return qs.order_by("name")

    @action(detail=True, methods=["post"])
    def adjust_quantity(self, request, pk=None):
        item = self.get_object()
        delta = request.data.get("delta", 1)
        try:
            delta = int(delta)
        except (ValueError, TypeError):
            return Response({"error": "delta muss eine Zahl sein"}, status=400)
        item.quantity = max(0, (item.quantity or 0) + delta)
        item.save(update_fields=["quantity"])
        return Response({"id": item.id, "quantity": item.quantity})

    @action(detail=True, methods=["post"])
    def favorite(self, request, pk=None):
        item = self.get_object()
        item.is_favorite = not item.is_favorite
        item.save(update_fields=["is_favorite"])
        return Response({"id": item.id, "is_favorite": item.is_favorite})

    @action(detail=True, methods=["post"])
    def borrow(self, request, pk=None):
        item = self.get_object()
        borrower = request.data.get("borrower", "")
        note = request.data.get("note", "")
        b = BorrowedItem.objects.create(
            item=item,
            borrower=borrower or "Unbekannt",
            comment=note,
        )
        serializer = BorrowedItemSerializer(b, context={"request": request})
        return Response(serializer.data, status=201)


class BorrowedItemViewSet(viewsets.ModelViewSet):
    queryset = BorrowedItem.objects.select_related("item").order_by("-borrowed_at")
    serializer_class = BorrowedItemSerializer

    @action(detail=True, methods=["post"])
    def return_item(self, request, pk=None):
        borrow = self.get_object()
        borrow.returned = True
        borrow.returned_at = now()
        borrow.save(update_fields=["returned", "returned_at"])
        return Response({"id": borrow.id, "returned": True})


class CategoryViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Category.objects.all().order_by("name")
    serializer_class = CategorySerializer


class ApplicationTagViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = ApplicationTag.objects.select_related("type").all().order_by("name")
    serializer_class = ApplicationTagSerializer


class TagTypeViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = TagType.objects.all().order_by("name")
    serializer_class = TagTypeSerializer


class StorageLocationViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = StorageLocation.objects.all().order_by("name")
    serializer_class = StorageLocationSerializer


class OverviewViewSet(viewsets.ReadOnlyModelViewSet):
    queryset = Overview.objects.all().order_by("order", "name")
    serializer_class = OverviewSerializer


class ItemAttachmentViewSet(viewsets.ModelViewSet):
    queryset = ItemAttachment.objects.all().order_by("-uploaded_at")
    serializer_class = ItemAttachmentSerializer

    def perform_create(self, serializer):
        serializer.save()


class ItemCommentViewSet(viewsets.ModelViewSet):
    queryset = ItemComment.objects.select_related("author").all().order_by("-created_at")
    serializer_class = ItemCommentSerializer

    def perform_create(self, serializer):
        serializer.save(author=self.request.user)
