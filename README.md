# heart

Thư viện Học liệu 3D (`.glb`, `.gltf`, `.ply`) & Video trực tuyến (LMS) với Three.js và Supabase.

## Thiết lập nhanh

1. Tạo bảng và Storage trên Supabase bằng cách chạy [supabase/setup.sql](./supabase/setup.sql) trong **SQL Editor**.
2. Sao chép `.env.example` thành `.env`, điền `SUPABASE_URL` và `SUPABASE_PUBLISHABLE_KEY`.
3. Chạy `update.bat` (hoặc `node scripts/generate-env.mjs`) để sinh tệp `env-config.js` (không commit lên Git).
4. Chạy máy chủ tĩnh cục bộ:
   ```bash
   python -m http.server 8000
   ```
   Sau đó mở `http://localhost:8000/`.
