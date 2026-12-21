# QR-Based Restaurant Food Ordering & Management System — Complete Documentation

## 1. Architecture Overview

- **Solution**: `Bite.sln` (.NET 10)
- **Database**: MySQL 8.0 (`FirstTestDB`, InnoDB, `utf8mb4_0900_ai_ci`, `SslMode=Required`, UTC timestamps, `DECIMAL(12,2)` for money)
- **Data Access**: ADO.NET (`MySqlConnector`) — **strictly stored procedures only**. Zero Entity Framework Core, zero inline SQL.
- **Centralized DB Executor**: `src/Bite.API/Data/SecureDatabaseExecutor.cs` is the **only** class permitted to instantiate `MySqlConnection`, `MySqlCommand`, `MySqlDataReader`, or `MySqlTransaction`.
- **Centralized MVC-to-API Client**: `src/Bite.Web/Services/CommonApiService.cs` is the **only** class calling the Web API (via `IHttpClientFactory`, HMAC-SHA512 request signing, timestamp/nonce replay protection, optional AES-256-GCM payload encryption). Browser JavaScript **never** calls the Web API directly.
- **Offline Frontend**: Bootstrap 5.1.0, jQuery 3.7.1, jQuery Validate, Chart.js 2.9.4, Font Awesome 6.5.2, Plus Jakarta Sans, and custom SVG illustrations are all stored locally under `src/Bite.Web/wwwroot/assets/`. Zero external runtime CDNs.
- **Accessibility & Forms**: WCAG 2.2 AA & GIGW 3.0 compliant Light Mode default, skip-to-content links, semantic landmarks, ARIA labels/live regions, non-color status badges (icon + text), `autocomplete="off"` on all `<input>` elements.
- **No Query Strings**: Every API endpoint uses `POST` with JSON bodies; customer QR entry uses `/m/{token}` route segment; login redirects omit `?ReturnUrl=`.

## 2. Database Setup (`FirstTestDB`)

Run the three scripts in order against your MySQL 8.0+ server:

```powershell
$mysql = "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe"
& $mysql -h localhost -P 3306 -u root -p --ssl-mode=REQUIRED < D:\ClientApplicatrions\database\01_create_database_and_tables.sql
& $mysql -h localhost -P 3306 -u root -p --ssl-mode=REQUIRED < D:\ClientApplicatrions\database\02_stored_procedures.sql
& $mysql -h localhost -P 3306 -u root -p --ssl-mode=REQUIRED < D:\ClientApplicatrions\database\03_seed_data.sql
```

> **Note**: During automated setup on this machine, `mysql.exe` returned `ERROR 1045 (28000): Access denied for user 'root'@'localhost'` for the password supplied in the prompt. Verify your local `MySQL80` root password (or create a dedicated least-privilege DB user) before running the scripts above.

## 3. Configuration & Secrets (No Hardcoded Production Secrets)

Set secrets using `.NET User Secrets` in development or environment variables in production:

### `Bite.API`
```powershell
cd D:\ClientApplicatrions\src\Bite.API
dotnet user-secrets init
dotnet user-secrets set "ConnectionStrings:DefaultConnection" "Server=localhost;Port=3306;Database=FirstTestDB;User ID=root;Password=<YOUR_PASSWORD>;SslMode=Required;"
dotnet user-secrets set "JwtSettings:SigningKey" "<RANDOM_64PLUS_CHAR_SECRET>"
dotnet user-secrets set "EncryptionSettings:PayloadEncryptionKeyBase64" "<BASE64_32_BYTE_KEY>"
dotnet user-secrets set "EncryptionSettings:QrSigningKey" "<RANDOM_32PLUS_CHAR_SECRET>"
dotnet user-secrets set "EncryptionSettings:OtpHashKey" "<RANDOM_32PLUS_CHAR_SECRET>"
dotnet user-secrets set "EncryptionSettings:ServiceHmacKey" "<SHARED_MVC_API_HMAC_SECRET>"
```

### `Bite.Web`
```powershell
cd D:\ClientApplicatrions\src\Bite.Web
dotnet user-secrets init
dotnet user-secrets set "EncryptionSettings:PayloadEncryptionKeyBase64" "<SAME_BASE64_32_BYTE_KEY>"
dotnet user-secrets set "EncryptionSettings:ServiceHmacKey" "<SAME_SHARED_MVC_API_HMAC_SECRET>"
```

*(Note: `appsettings.Development.json` includes clearly labeled `DEV_ONLY_*` keys so local development starts cleanly; never use them in production.)*

## 4. Running Locally

1. Start **Bite.API** (`https://localhost:7101`):
   ```powershell
   dotnet run --project D:\ClientApplicatrions\src\Bite.API\Bite.API.csproj --launch-profile https
   ```
   Swagger UI (Development only): `https://localhost:7101/swagger`
   Health check: `https://localhost:7101/health`

2. Start **Bite.Web** (IIS Express: `https://localhost:44305`, Kestrel profile: `https://localhost:7201`):
   ```powershell
   dotnet run --project D:\ClientApplicatrions\src\Bite.Web\Bite.Web.csproj --launch-profile https
   ```

## 5. Default Seeded Admin Login

- URL: `https://localhost:44305/Admin/Login`
- Username: `admin` (or email `admin@Bite.local`)
- Password: `Admin@12345!` (stored as `PBKDF2$SHA512$210000$<salt>$<hash>`)
- **Action Required**: Change this password immediately before deploying to production.

## 6. QR Code Generation & Customer Flow

1. Sign into **Admin Portal → Tables & QR Codes**.
2. Click **Add Table** (automatically generates an HMAC-SHA512 signed v1 QR token) or **Regen** on an existing table (immediately revokes the previous version in `TableQrCodes`).
3. Click **Print QR** for a printable standee or **PNG** to download a 640px crisp offline-generated QR image.
4. Scanning opens `https://localhost:44305/m/<signed-token>` → server verifies HMAC-SHA512 signature + DB hash + active table → locks verified `TableId` inside server-side session → redirects to `/Customer/Menu`.
5. Customer adds items → `/Customer/Cart` → `/Customer/Checkout` → **Send OTP** → `/Customer/VerifyOtp` → **Verify & Place Order** (transactional MySQL order creation) → `/Customer/OrderConfirmation/{orderNumber}`.

## 7. OTP / SMS Provider Integration

- **Development**: `SmsSettings:Provider = "Mock"` uses `MockSmsProvider` (gated strictly to `IsDevelopment()`; startup throws in Production if set to `Mock`).
- **Production**: Set `SmsSettings:Provider = "Http"`, `SmsSettings:EndpointUrl`, `SmsSettings:ApiKey`, and `SmsSettings:SenderId`. `ConfigurableHttpSmsProvider` dispatches JSON POST requests with Bearer authentication.

## 8. REST API v1 Endpoints (All POST, Zero Query Strings)

| Group | Endpoint | Auth |
|---|---|---|
| Auth | `POST /api/v1/auth/login` | Anonymous (Rate limited) |
| Auth | `POST /api/v1/auth/refresh` | Anonymous (Rate limited) |
| Auth | `POST /api/v1/auth/logout` | Anonymous |
| Customer | `POST /api/v1/customer/validate-qr` | Service HMAC |
| Customer | `POST /api/v1/customer/menu` | Service HMAC |
| Customer | `POST /api/v1/customer/send-otp` | Service HMAC (Rate limited) |
| Customer | `POST /api/v1/customer/verify-otp` | Service HMAC (Rate limited) |
| Orders | `POST /api/v1/orders/create` | Service HMAC (requires verified OTP) |
| Orders | `POST /api/v1/orders/get-by-number` | Service HMAC |
| Orders | `POST /api/v1/orders/get-by-id` | Admin JWT (HS512) |
| Orders | `POST /api/v1/orders/get-by-status` | Admin JWT (HS512) |
| Orders | `POST /api/v1/orders/update-status` | Admin JWT (HS512) |
| Tables | `POST /api/v1/tables/{get-all\|get-by-id\|create\|update\|set-active\|generate-qr\|order-history}` | Admin JWT (HS512) |
| Categories | `POST /api/v1/food-categories/{get-all\|get-by-id\|create\|update\|delete}` | Admin JWT (HS512) |
| Food Items | `POST /api/v1/food-items/{get-all\|get-by-id\|create\|update\|set-availability\|delete}` | Admin JWT (HS512) |
| Dashboard | `POST /api/v1/dashboard/summary` | Admin JWT (HS512) |
| Reports | `POST /api/v1/reports/{run\|daily\|monthly\|yearly}` | Admin JWT (HS512) |

*(Note: All `/api/*` endpoints also require `X-Service-Timestamp`, `X-Service-Nonce`, and `X-Service-Signature` when `EncryptionSettings:RequireServiceSignature` is `true`.)*

## 9. Deployment Checklist

- Terminate TLS 1.2/1.3 at reverse proxy (IIS/Nginx/Azure App Service) with HTTPS enforced and HSTS enabled.
- Set `ASPNETCORE_ENVIRONMENT=Production`.
- Provide all secrets via environment variables or a secrets manager (Azure Key Vault / AWS Secrets Manager / HashiCorp Vault).
- Set `EncryptionSettings:EnablePayloadEncryption=true` if MVC and API run across separate hosts/networks.
- Run `dotnet publish -c Release` for both `Bite.API` and `Bite.Web`.
- Restrict MySQL account permissions to `EXECUTE` on stored procedures in `FirstTestDB` only (zero DDL/direct table write grants needed by the app).

