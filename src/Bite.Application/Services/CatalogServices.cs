using System.Data;
using Bite.Application.DTOs;
using Bite.Application.Interfaces;
using Bite.Domain.Enums;
using Bite.Shared.Constants;
using Bite.Shared.Responses;
using Bite.Shared.Utilities;

namespace Bite.Application.Services;

public sealed class FoodCategoryService : IFoodCategoryService
{
    private readonly IDatabaseExecutor _db;

    public FoodCategoryService(IDatabaseExecutor db)
    {
        _db = db;
    }

    public async Task<ApiResponse<List<CategoryDto>>> GetAllAsync(CategoryFilterRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_Category_GetAll",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_IncludeInactive", request.IncludeInactive ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        return ApiResponse<List<CategoryDto>>.Ok(set.Rows.Select(MapCategory).ToList());
    }

    public async Task<ApiResponse<CategoryDto>> GetByIdAsync(CategoryByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_Category_GetById",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_CategoryId", request.CategoryId)
        ], cancellationToken).ConfigureAwait(false);

        var row = set.FirstOrDefault;
        return row is null
            ? ApiResponse<CategoryDto>.Fail("Category not found.", ErrorCodes.NotFound)
            : ApiResponse<CategoryDto>.Ok(MapCategory(row));
    }

    public async Task<ApiResponse<CategoryDto>> CreateAsync(CategorySaveRequestDto request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.CategoryName) || request.CategoryName.Trim().Length > 100)
        {
            return ApiResponse<CategoryDto>.Fail("Category name is required (max 100 characters).", ErrorCodes.ValidationFailed);
        }

        var result = await _db.ExecuteNonQueryAsync("sp_Category_Create",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_CategoryName", request.CategoryName.Trim()),
            DbParam.In("p_Description", string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim()),
            DbParam.In("p_DisplayOrder", request.DisplayOrder),
            DbParam.In("p_IsActive", request.IsActive ? 1 : 0),
            DbParam.Out("p_NewCategoryId", DbType.Int32)
        ], cancellationToken).ConfigureAwait(false);

        var newId = result.GetOutput<int>("p_NewCategoryId");
        var created = await GetByIdAsync(new CategoryByIdRequestDto { RestaurantId = request.RestaurantId, CategoryId = newId }, cancellationToken).ConfigureAwait(false);
        created.Message = "Category created successfully.";
        return created;
    }

    public async Task<ApiResponse<CategoryDto>> UpdateAsync(CategorySaveRequestDto request, CancellationToken cancellationToken = default)
    {
        if (string.IsNullOrWhiteSpace(request.CategoryName) || request.CategoryName.Trim().Length > 100)
        {
            return ApiResponse<CategoryDto>.Fail("Category name is required (max 100 characters).", ErrorCodes.ValidationFailed);
        }

        await _db.ExecuteNonQueryAsync("sp_Category_Update",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_CategoryId", request.CategoryId),
            DbParam.In("p_CategoryName", request.CategoryName.Trim()),
            DbParam.In("p_Description", string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim()),
            DbParam.In("p_DisplayOrder", request.DisplayOrder),
            DbParam.In("p_IsActive", request.IsActive ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        var updated = await GetByIdAsync(new CategoryByIdRequestDto { RestaurantId = request.RestaurantId, CategoryId = request.CategoryId }, cancellationToken).ConfigureAwait(false);
        updated.Message = "Category updated successfully.";
        return updated;
    }

    public async Task<ApiResponse> DeleteAsync(CategoryByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        var result = await _db.ExecuteNonQueryAsync("sp_Category_SoftDelete",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_CategoryId", request.CategoryId),
            DbParam.Out("p_Deleted", DbType.Byte)
        ], cancellationToken).ConfigureAwait(false);

        var deleted = result.GetOutput<byte>("p_Deleted") == 1;
        return deleted
            ? ApiResponse.OkMessage("Category deleted successfully.")
            : ApiResponse.Fail("Cannot delete this category because active food items are still assigned to it. Move or delete those items first.", ErrorCodes.CategoryInUse);
    }

    private static CategoryDto MapCategory(Dictionary<string, object?> r) => new()
    {
        CategoryId = r.GetInt32("CategoryId"),
        RestaurantId = r.GetInt32("RestaurantId"),
        CategoryName = r.GetString("CategoryName"),
        Description = r.GetNullableString("Description"),
        DisplayOrder = r.GetInt32("DisplayOrder"),
        ItemCount = r.GetInt32("ItemCount"),
        IsActive = r.GetBoolean("IsActive"),
        CreatedAt = r.GetDateTime("CreatedAt")
    };
}

public sealed class FoodItemService : IFoodItemService
{
    private readonly IDatabaseExecutor _db;

    public FoodItemService(IDatabaseExecutor db)
    {
        _db = db;
    }

    public async Task<ApiResponse<PagedResult<FoodItemDto>>> GetAllAsync(FoodItemFilterRequestDto request, CancellationToken cancellationToken = default)
    {
        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_FoodItem_GetAll",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_CategoryId", request.CategoryId),
            DbParam.In("p_IncludeInactive", request.IncludeInactive ? 1 : 0),
            DbParam.In("p_SearchTerm", string.IsNullOrWhiteSpace(request.SearchTerm) ? null : request.SearchTerm.Trim()),
            DbParam.In("p_PageNumber", request.PageNumber),
            DbParam.In("p_PageSize", request.PageSize)
        ], cancellationToken).ConfigureAwait(false);

        var total = sets.Count > 0 && sets[0].FirstOrDefault is not null ? sets[0].FirstOrDefault!.GetInt32("TotalCount") : 0;
        var items = sets.Count > 1 ? sets[1].Rows.Select(MapFoodItem).ToList() : [];

        return ApiResponse<PagedResult<FoodItemDto>>.Ok(new PagedResult<FoodItemDto>
        {
            Items = items,
            TotalCount = total,
            PageNumber = request.PageNumber,
            PageSize = request.PageSize
        });
    }

    public async Task<ApiResponse<PublicMenuDto>> GetPublicMenuAsync(PublicMenuRequestDto request, CancellationToken cancellationToken = default)
    {
        var restSet = await _db.ExecuteReaderAsync("sp_Restaurant_GetById", [DbParam.In("p_RestaurantId", request.RestaurantId)], cancellationToken).ConfigureAwait(false);
        if (restSet.FirstOrDefault is null)
        {
            return ApiResponse<PublicMenuDto>.Fail("Restaurant not found.", ErrorCodes.NotFound);
        }

        var sets = await _db.ExecuteMultipleResultSetsAsync("sp_FoodItem_GetPublicMenu",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId)
        ], cancellationToken).ConfigureAwait(false);

        var categories = sets.Count > 0
            ? sets[0].Rows.Select(r => new CategoryDto
            {
                CategoryId = r.GetInt32("CategoryId"),
                RestaurantId = r.GetInt32("RestaurantId"),
                CategoryName = r.GetString("CategoryName"),
                Description = r.GetNullableString("Description"),
                DisplayOrder = r.GetInt32("DisplayOrder"),
                IsActive = true
            }).ToList()
            : [];

        var items = sets.Count > 1
            ? sets[1].Rows.Select(r => new FoodItemDto
            {
                FoodItemId = r.GetInt32("FoodItemId"),
                RestaurantId = r.GetInt32("RestaurantId"),
                CategoryId = r.GetInt32("CategoryId"),
                CategoryName = r.GetString("CategoryName"),
                ItemName = r.GetString("ItemName"),
                Description = r.GetNullableString("Description"),
                Price = r.GetDecimal("Price"),
                FoodType = (FoodType)r.GetByte("FoodType", 1),
                ImagePath = r.GetNullableString("ImagePath"),
                VideoPath = r.GetNullableString("VideoPath"),
                PreparationMinutes = r.GetInt32("PreparationMinutes", 15),
                IsAvailable = r.GetBoolean("IsAvailable"),
                IsFeatured = r.GetBoolean("IsFeatured"),
                SupportsJain = r.GetBoolean("SupportsJain"),
                OptionGroupName = r.GetNullableString("OptionGroupName"),
                CustomOptionsJson = r.GetNullableString("CustomOptionsJson"),
                DisplayOrder = r.GetInt32("DisplayOrder"),
                IsActive = true
            }).ToList()
            : [];

        return ApiResponse<PublicMenuDto>.Ok(new PublicMenuDto
        {
            Restaurant = RestaurantService.MapRestaurant(restSet.FirstOrDefault!),
            Categories = categories,
            Items = items
        });
    }

    public async Task<ApiResponse<FoodItemDto>> GetByIdAsync(FoodItemByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        var set = await _db.ExecuteReaderAsync("sp_FoodItem_GetById",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_FoodItemId", request.FoodItemId)
        ], cancellationToken).ConfigureAwait(false);

        var row = set.FirstOrDefault;
        return row is null
            ? ApiResponse<FoodItemDto>.Fail("Food item not found.", ErrorCodes.NotFound)
            : ApiResponse<FoodItemDto>.Ok(MapFoodItem(row));
    }

    public async Task<ApiResponse<FoodItemDto>> CreateAsync(FoodItemSaveRequestDto request, CancellationToken cancellationToken = default)
    {
        var errors = ValidateItem(request);
        if (errors.Count > 0)
        {
            return ApiResponse<FoodItemDto>.Fail("Please fix the validation errors.", ErrorCodes.ValidationFailed, errors);
        }

        var (cleanGroup, cleanJson, optError) = SanitizeCustomOptions(request.OptionGroupName, request.CustomOptionsJson);
        if (optError is not null)
        {
            return ApiResponse<FoodItemDto>.Fail(optError, ErrorCodes.ValidationFailed);
        }

        var result = await _db.ExecuteNonQueryAsync("sp_FoodItem_Create",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_CategoryId", request.CategoryId),
            DbParam.In("p_ItemName", request.ItemName.Trim()),
            DbParam.In("p_Description", string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim()),
            DbParam.In("p_Price", CurrencyHelper.RoundMoney(request.Price), DbType.Decimal),
            DbParam.In("p_FoodType", (byte)request.FoodType),
            DbParam.In("p_ImagePath", string.IsNullOrWhiteSpace(request.ImagePath) ? "/assets/images/food-main.svg" : request.ImagePath.Trim()),
            DbParam.In("p_VideoPath", string.IsNullOrWhiteSpace(request.VideoPath) ? null : request.VideoPath.Trim()),
            DbParam.In("p_PreparationMinutes", request.PreparationMinutes),
            DbParam.In("p_IsAvailable", request.IsAvailable ? 1 : 0),
            DbParam.In("p_IsFeatured", request.IsFeatured ? 1 : 0),
            DbParam.In("p_SupportsJain", request.SupportsJain ? 1 : 0),
            DbParam.In("p_OptionGroupName", cleanGroup),
            DbParam.In("p_CustomOptionsJson", cleanJson),
            DbParam.In("p_DisplayOrder", request.DisplayOrder),
            DbParam.In("p_IsActive", request.IsActive ? 1 : 0),
            DbParam.Out("p_NewFoodItemId", DbType.Int32)
        ], cancellationToken).ConfigureAwait(false);

        var newId = result.GetOutput<int>("p_NewFoodItemId");
        var created = await GetByIdAsync(new FoodItemByIdRequestDto { RestaurantId = request.RestaurantId, FoodItemId = newId }, cancellationToken).ConfigureAwait(false);
        created.Message = "Food item created successfully.";
        return created;
    }

    public async Task<ApiResponse<FoodItemDto>> UpdateAsync(FoodItemSaveRequestDto request, CancellationToken cancellationToken = default)
    {
        var errors = ValidateItem(request);
        if (errors.Count > 0)
        {
            return ApiResponse<FoodItemDto>.Fail("Please fix the validation errors.", ErrorCodes.ValidationFailed, errors);
        }

        var (cleanGroup, cleanJson, optError) = SanitizeCustomOptions(request.OptionGroupName, request.CustomOptionsJson);
        if (optError is not null)
        {
            return ApiResponse<FoodItemDto>.Fail(optError, ErrorCodes.ValidationFailed);
        }

        await _db.ExecuteNonQueryAsync("sp_FoodItem_Update",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_FoodItemId", request.FoodItemId),
            DbParam.In("p_CategoryId", request.CategoryId),
            DbParam.In("p_ItemName", request.ItemName.Trim()),
            DbParam.In("p_Description", string.IsNullOrWhiteSpace(request.Description) ? null : request.Description.Trim()),
            DbParam.In("p_Price", CurrencyHelper.RoundMoney(request.Price), DbType.Decimal),
            DbParam.In("p_FoodType", (byte)request.FoodType),
            DbParam.In("p_ImagePath", string.IsNullOrWhiteSpace(request.ImagePath) ? null : request.ImagePath.Trim()),
            DbParam.In("p_VideoPath", string.IsNullOrWhiteSpace(request.VideoPath) ? null : request.VideoPath.Trim()),
            DbParam.In("p_PreparationMinutes", request.PreparationMinutes),
            DbParam.In("p_IsAvailable", request.IsAvailable ? 1 : 0),
            DbParam.In("p_IsFeatured", request.IsFeatured ? 1 : 0),
            DbParam.In("p_SupportsJain", request.SupportsJain ? 1 : 0),
            DbParam.In("p_OptionGroupName", cleanGroup),
            DbParam.In("p_CustomOptionsJson", cleanJson),
            DbParam.In("p_DisplayOrder", request.DisplayOrder),
            DbParam.In("p_IsActive", request.IsActive ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        var updated = await GetByIdAsync(new FoodItemByIdRequestDto { RestaurantId = request.RestaurantId, FoodItemId = request.FoodItemId }, cancellationToken).ConfigureAwait(false);
        updated.Message = "Food item updated successfully.";
        return updated;
    }

    public async Task<ApiResponse> SetAvailabilityAsync(FoodItemAvailabilityRequestDto request, CancellationToken cancellationToken = default)
    {
        await _db.ExecuteNonQueryAsync("sp_FoodItem_SetAvailability",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_FoodItemId", request.FoodItemId),
            DbParam.In("p_IsAvailable", request.IsAvailable ? 1 : 0)
        ], cancellationToken).ConfigureAwait(false);

        return ApiResponse.OkMessage(request.IsAvailable ? "Item marked as available." : "Item marked as unavailable.");
    }

    public async Task<ApiResponse> DeleteAsync(FoodItemByIdRequestDto request, CancellationToken cancellationToken = default)
    {
        await _db.ExecuteNonQueryAsync("sp_FoodItem_SoftDelete",
        [
            DbParam.In("p_RestaurantId", request.RestaurantId),
            DbParam.In("p_FoodItemId", request.FoodItemId)
        ], cancellationToken).ConfigureAwait(false);

        return ApiResponse.OkMessage("Food item deleted successfully.");
    }

    private static List<string> ValidateItem(FoodItemSaveRequestDto req)
    {
        var errors = new List<string>();
        if (req.CategoryId <= 0) errors.Add("Please select a valid category.");
        if (string.IsNullOrWhiteSpace(req.ItemName) || req.ItemName.Trim().Length > 150) errors.Add("Item name is required (max 150 characters).");
        if (req.Price <= 0 || req.Price > 1_000_000) errors.Add("Price must be greater than zero.");
        if (req.PreparationMinutes is < 1 or > 240) errors.Add("Preparation time must be between 1 and 240 minutes.");
        return errors;
    }

    private static (string? GroupName, string? Json, string? Error) SanitizeCustomOptions(string? groupName, string? rawJson)
    {
        if (string.IsNullOrWhiteSpace(rawJson))
        {
            return (null, null, null);
        }

        List<FoodItemOptionDto>? parsed;
        try
        {
            parsed = System.Text.Json.JsonSerializer.Deserialize<List<FoodItemOptionDto>>(
                rawJson,
                new System.Text.Json.JsonSerializerOptions { PropertyNameCaseInsensitive = true });
        }
        catch
        {
            return (null, null, "Additional options format is invalid.");
        }

        var cleaned = (parsed ?? [])
            .Where(o => !string.IsNullOrWhiteSpace(o.Label))
            .Take(15)
            .Select(o => new FoodItemOptionDto
            {
                Label = o.Label.Trim().Length > 60 ? o.Label.Trim()[..60] : o.Label.Trim(),
                ExtraPrice = Math.Clamp(CurrencyHelper.RoundMoney(o.ExtraPrice), 0m, 100_000m),
                Description = string.IsNullOrWhiteSpace(o.Description)
                    ? null
                    : (o.Description.Trim().Length > 100 ? o.Description.Trim()[..100] : o.Description.Trim())
            })
            .ToList();

        if (cleaned.Count == 0)
        {
            return (null, null, null);
        }

        var grp = string.IsNullOrWhiteSpace(groupName) ? "Choose Option" : groupName.Trim();
        if (grp.Length > 80) grp = grp[..80];

        var json = System.Text.Json.JsonSerializer.Serialize(
            cleaned,
            new System.Text.Json.JsonSerializerOptions { PropertyNamingPolicy = System.Text.Json.JsonNamingPolicy.CamelCase });

        if (json.Length > 2000)
        {
            return (null, null, "Too many additional option details. Please shorten descriptions.");
        }

        return (grp, json, null);
    }

    private static FoodItemDto MapFoodItem(Dictionary<string, object?> r) => new()
    {
        FoodItemId = r.GetInt32("FoodItemId"),
        RestaurantId = r.GetInt32("RestaurantId"),
        CategoryId = r.GetInt32("CategoryId"),
        CategoryName = r.GetString("CategoryName"),
        ItemName = r.GetString("ItemName"),
        Description = r.GetNullableString("Description"),
        Price = r.GetDecimal("Price"),
        FoodType = (FoodType)r.GetByte("FoodType", 1),
        ImagePath = r.GetNullableString("ImagePath"),
        VideoPath = r.GetNullableString("VideoPath"),
        PreparationMinutes = r.GetInt32("PreparationMinutes", 15),
        IsAvailable = r.GetBoolean("IsAvailable"),
        IsFeatured = r.GetBoolean("IsFeatured"),
        SupportsJain = r.GetBoolean("SupportsJain"),
        OptionGroupName = r.GetNullableString("OptionGroupName"),
        CustomOptionsJson = r.GetNullableString("CustomOptionsJson"),
        DisplayOrder = r.GetInt32("DisplayOrder"),
        IsActive = r.GetBoolean("IsActive")
    };
}

