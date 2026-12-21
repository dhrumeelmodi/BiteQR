# Bite — QR-Based Restaurant Ordering & Management System

Built with **.NET 10**, **ASP.NET Core MVC**, **ASP.NET Core Web API**, **ADO.NET (`MySqlConnector`)**, and **MySQL 8.0** (`FirstTestDB`).

---

## First-Time Setup (Office System / New PC)

1. **Clone the repository**
   ```powershell
   git clone <YOUR_GIT_REPO_URL>
   cd BiteQR
   ```

2. **Deploy the latest database in 1 command**
   ```powershell
   powershell -ExecutionPolicy Bypass -File "database\run_all_scripts.ps1"
   ```
   *(Or open `database/00_latest_full_db.sql` in **MySQL Workbench** and click **Execute** ⚡.)*

3. **Create local `appsettings.json` files** *(real secrets are excluded from Git for safety)*
   - Copy `src/Bite.API/appsettings.example.json` → `src/Bite.API/appsettings.json`
   - Copy `src/Bite.Web/appsettings.example.json` → `src/Bite.Web/appsettings.json`
   - Fill in your local MySQL password and matching `PayloadEncryptionKeyBase64` / `ServiceHmacKey`.

4. **Trust local HTTPS dev certificate (once per machine)**
   ```powershell
   dotnet dev-certs https --trust
   ```

5. **Open & Run**
   - Open **`Bite.sln`** in Visual Studio (start both `Bite.API` and `Bite.Web`).
   - Default SuperAdmin login: **`superadmin`** / **`Admin@123`**

---

## Syncing Database Changes (Office ↔ Laptop)

### After making DB changes on either PC:
```powershell
powershell -ExecutionPolicy Bypass -File "database\export_db.ps1"
git add .
git commit -m "Describe your change"
git push
```

### On the other PC:
```powershell
git pull
powershell -ExecutionPolicy Bypass -File "database\run_all_scripts.ps1"
```

*(Or just open `database/00_latest_full_db.sql` in MySQL Workbench and press Execute ⚡.)*

---

## Mobile Wi-Fi Testing (Same Network)
1. Run both projects using the **`https`** launch profile (not `IIS Express`).
2. Update `ApplicationSettings__PublicBaseUrl` in `src/Bite.Web/Properties/launchSettings.json` to your machine's Wi-Fi IP (`ipconfig`).
3. Allow TCP ports `7201,5201` in Windows Firewall on your Private network.
4. Open `https://<YOUR_WIFI_IP>:7201` on Mobile Chrome.
