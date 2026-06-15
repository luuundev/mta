# 🎮 VanCanhCity MTA Roleplay Server - Roadmap Cập Nhật

## 📋 Mục lục
1. [Tổng Quan Server](#tổng-quan-server)
2. [Kiến Trúc Hệ Thống](#kiến-trúc-hệ-thống)
3. [Các Module Core](#các-module-core)
4. [Triển Khai Hiện Tại](#triển-khai-hiện-tại)
5. [Vấn Đề & Rủi Ro](#vấn-đề--rủi-ro)
6. [Roadmap Ưu Tiên](#roadmap-ưu-tiên)
7. [Next Steps](#next-steps)
8. [Setup Ngắn](#setup-ngắn)

---

## 🎯 Tổng Quan Server

**Tên Server:** VanCanhCity Roleplay  
**Loại:** Multi Theft Auto (MTA) Roleplay Server  
**Ngôn ngữ:** Vietnamese  
**Tag chính:** roleplay, rp, vietnam, vancanh

### Mục tiêu dự án
- Xây dựng server RP có hệ thống đăng nhập và nhân vật.  
- Hỗ trợ chat RP và tương tác roleplay.  
- Quản lý phương tiện, inventory và shop cơ bản.  
- Làm nền tảng để mở rộng kinh tế, job và nhà cửa.

---

## 🏗️ Kiến Trúc Hệ Thống

### Thư mục chính
```
mods/deathmatch/
├── mtaserver.conf
├── acl.xml
├── banlist.xml
├── settings.xml
├── local.conf
├── editor.conf
├── server-id.keys
├── databases/
│   ├── global/
│   └── system/
├── logs/
├── resource-cache/
└── resources/
    ├── [core]/
    │   ├── account/
    │   ├── character/
    │   ├── chat/
    │   ├── help_system/
    │   ├── hud_system/
    │   ├── inventory/
    │   ├── login_ui/
    │   ├── mysql/
    │   ├── vehicle/
    │   └── vehicle_system/
    ├── [gameplay]/
    ├── [gamemodes]/
    ├── [managers]/
    ├── [admin]/
    ├── [web]/
    └── [editor]/
```

---

## 💾 Các Module Core

| Module | Chức năng | Trạng thái |
|--------|-----------|------------|
| `mysql/` | Kết nối MySQL và export connection | Hoạt động |
| `login_ui/` | Đăng ký/đăng nhập username/password | Hoạt động, nhưng password lưu thô |
| `character/` | Tạo/load character, spawn, save vị trí/cash | Hoạt động |
| `account/` | Quản lý trạng thái player join | Cơ bản |
| `chat/` | Local chat, `/me`, `/do`, admin `/gotopos` | Hoạt động |
| `vehicle/` | Spawn + điều khiển xe, lock/unlock, engine, hood, trunk, lights, persistence | Hoạt động |
| `inventory/` | Inventory player (DX UI), 30 slots, sử dụng vật phẩm | Hoạt động (Client), MySQL |
| `inventory/shopSystem/` | Shop, mua bán, refill, shop logs, webhook | Có, nhưng phụ thuộc `exports.money` |
| `help_system/` | Bảng F1, quản lý keybind (M, K, G, L, Shift+,/.) | Hoạt động |
| `hud_system/` | HUD CEF (Browser), đồng bộ stats, tiền, xe | Hoạt động |
| `vcc_loadscreen/` | Màn hình chờ (Browser) với thanh tiến trình | Hoạt động |

---

## 🧩 Triển Khai Hiện Tại

### 🔌 Database
- MySQL chính kết nối qua `mods/deathmatch/resources/[core]/mysql/connection.lua` với:
  - Host: `127.0.0.1`
  - DB: `mta_rp`
  - User: `root`
  - Port: `3306`
- `mysql` export `getConnection()` cho `login_ui`, `character`, `vehicle`.
- Hệ thống đã được chuẩn hóa sử dụng bảng `accounts` và `characters`. Các bảng `my_` dư thừa đã bị loại bỏ.

### 🛡️ Auth & Character
- `login_ui/server.lua` xử lý event `registerAccount` và `loginAccount`.
- `accounts` table có `username`, `password`; mật khẩu hiện tại được lưu thô.
- Sau login, `login_ui` gọi `exports.character:loadPlayerCharacter(source, account.id, username)`.
- `character/server.lua` tạo bảng `characters` nếu chưa tồn tại.
- Với account mới, character được tạo tự động và spawn ở vị trí mặc định.
- Với account cũ, character load từ DB và spawn với `pos_x`, `pos_y`, `pos_z`, `rot`, `skin`, `interior`, `dimension`, `cash`.
- `saveCharacter` chạy khi player quit và khi resource stop.

### 💬 Chat RP
- `chat/server.lua` giới hạn chat thường trong 20 mét.
- Lệnh RP `/me` và `/do` hoạt động theo khoảng cách.
- `gotopos` hiện không kiểm tra quyền admin.

### 🚗 Vehicle
- `vehicle/server.lua` load xe từ MySQL `vehicles` khi resource start.
- Hỗ trợ lệnh `/createvehicle`, `/lock`, `/unlock`, `/engine`, `/seatbelt`, `/hood`, `/trunk`, `/lights`.
- Xe lưu vị trí + rotation khi resource stop.
- Logic vehicle dùng element data `veh:id`, `veh:owner`, `veh:locked`, `fuel`.

### 🎒 Inventory và Shop
- Inventory player + alternate inventory + house storage dùng SQLite.
- `inventory_s.lua` load dữ liệu inventory từ bảng `inventory` và `altInventory`.
- House storage load từ bảng `houseStorage` và tạo marker + colshape.
- `shop_s.lua` sync `predefinedShops` với SQLite `shops`.
- Khi mua hàng, shop dùng `exports.money:getMoney`, `exports.money:takeMoney`, `exports.money:giveMoney`.
- Shop logs lưu trong `shop_logs` và gửi webhook Discord.
- Shop owner có `shoplogs`, `/shopmanage`, refill item; admin có `/shoprefill`, `/shopsetowner`, `/shopid`.

---

## ⚠️ Vấn Đề & Rủi Ro

- `login_ui` lưu password thô, rất cần hash + salt.
- `account/` chỉ xử lý trạng thái hiển thị khi join, không phải auth.
- `chat` `gotopos` chưa kiểm tra ACL, gây rủi ro admin command.
- `shopSystem` phụ thuộc `exports.money`, nhưng repo chưa có module `money` rõ ràng.
- `inventory` lưu dữ liệu local và save trước resource stop; cần kiểm tra disconnect đột ngột.
- `vehicle` chưa có validation owner/chế độ an toàn cho một vài hành động.
- Cần đánh giá `hud_system` và `help_system` để xác định khả năng mở rộng.
- DB schema chưa chuẩn hóa giữa `accounts`, `characters`, `vehicles`, `inventory`, `shops`.

---

## 🚀 Roadmap Ưu Tiên

1. **Bảo mật auth**
   - Hash password với salt.
   - Sửa query login để so sánh hash thay vì password thô.
   - Chuẩn hóa schema `accounts` và `characters`.

2. **Chuẩn hóa dữ liệu**
   - Thiết kế bảng MySQL cho `accounts`, `characters`, `vehicles`.
   - Xem xét chuyển inventory/shops từ SQLite sang MySQL nếu cần đồng bộ.
   - Thêm file migration/seed SQL.

3. **Điều chỉnh kinh tế**
   - Bổ sung/kiểm tra module `money` trước khi dùng shop.
   - Đồng bộ tiền mặt giữa `character.cash` và hệ thống `money`.
   - Đảm bảo shop payout cho owner hoạt động chính xác.

4. **Cứng hóa quyền admin**
   - Tạo helper `isAdmin(player)`.
   - Bảo vệ lệnh `gotopos`, `shoprefill`, `shopsetowner`, refill shop, các command nhạy cảm.
   - Áp dụng chuẩn ACL chung.

5. **Ổn định inventory / storage**
   - Cải thiện save khi disconnect đột ngột.
   - Khóa truy cập alternate inventory đúng cách.
   - Xác thực giới hạn trọng lượng/slot.

6. **Hoàn thiện UI & UX**
   - Audit `hud_system` và `help_system`.
   - Đồng bộ event client/server.
   - Cân nhắc dashboard admin quản lý server.

7. **Mở rộng gameplay core**
   - Thêm job/bank/economy thực.
   - Thêm housing/property và ownership.
   - Mở rộng vehicle management với refuel, park, bảo trì.

---

## 📌 Next Steps Cụ Thể

- [ ] Hash password và sửa `login_ui/server.lua`.
- [ ] Tách rõ `account` vs `login_ui` vs `character`.
- [ ] Kiểm tra/triển khai resource `money`.
- [ ] Thêm ACL check cho lệnh nhạy cảm.
- [ ] Chuẩn hóa schema MySQL và tạo file SQL khởi tạo.
- [ ] Kiểm tra logic save của `inventory` khi disconnect.
- [ ] Đánh giá `hud_system` và `help_system`.
- [ ] Ghi lại dependency `money` và các resource cần thiết vào README.

---

## ⚙️ Setup Ngắn

1. Copy repo vào thư mục MTA Server.
2. Khởi động `mods/deathmatch/resources/[core]/mysql` trước.
3. Kiểm tra `mods/deathmatch/resources/[core]/mysql/connection.lua`.
4. Start server và mở `mods/deathmatch/resources/[core]/login_ui` để đăng ký/đăng nhập.
5. Nếu lỗi MySQL, kiểm tra service MySQL đang chạy và config `connection.lua`.

---

## 📝 Ghi chú

- Roadmap này dựa trên code trực tiếp trong `mods/deathmatch/resources/[core]`.
- Cần bổ sung resource `money` và đánh giá lại các exports ngoài core.
