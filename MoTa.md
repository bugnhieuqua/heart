**Tóm tắt:** Đã nắm đúng luồng **Thư viện thẻ (show nhẹ) → Bấm mở toàn màn hình (3D sao vũ trụ / Video) → Thoát ra chọn mục khác**. Hệ thống hoàn chỉnh bên dưới gồm script cấu hình **Supabase (Storage + PostgreSQL + Auth)** và file `index.html` chuẩn **SEO LMS**, hỗ trợ `.glb`, `.gltf`, `.ply`, và Video.

---

**Luồng vận hành đã chuẩn hóa**

* **Trang chủ (Gallery):** Hiển thị lưới thẻ tối giản chữ (ảnh preview nhẹ, tên ngắn, nhãn định dạng, thẻ chuyên đề), có lọc theo **3D / Video**, **Chuyên đề** và tìm kiếm nhanh.
* **Mở 3D:** Bấm thẻ → mở không gian toàn màn hình có bầu trời sao 3D xoay theo camera, tự căn giữa `.glb`/`.gltf`/`.ply` (hỗ trợ cả lưới Mesh lẫn đám mây điểm Point Cloud), bấm **Quay lại** hoặc `ESC` để thoát và tự giải phóng GPU.
* **Mở Video:** Bấm thẻ → mở trình phát khung kính tối nổi bật, hỗ trợ lặp và toàn màn hình, bấm **Quay lại** hoặc `ESC` để dừng và về thư viện.
* **Quản trị viên (Admin):** Đăng nhập góc trên phải để đăng tải file (tự động chụp ảnh thumbnail cho Video hoặc chọn ảnh bìa riêng) và xóa học liệu. Sinh viên chỉ thấy chế độ xem.

---

**Bước 1: Tạo bảng & kho lưu trữ trên Supabase**

Mở **SQL Editor** trong dự án Supabase, dán và chạy toàn bộ đoạn SQL sau một lần duy nhất:

```sql
-- 1. Tạo bảng lưu danh sách học liệu
create table if not exists public.lms_assets (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text default 'Chung',
  type text not null check (type in ('3d', 'video')),
  format text not null,
  file_url text not null,
  file_path text not null,
  thumb_url text,
  thumb_path text,
  file_size bigint default 0,
  created_at timestamptz default now()
);

-- 2. Bật bảo mật RLS: Ai cũng xem được, chỉ Admin đăng nhập mới được thêm/xóa
alter table public.lms_assets enable row level security;

create policy "Public read assets"
  on public.lms_assets for select
  using (true);

create policy "Admin insert assets"
  on public.lms_assets for insert
  to authenticated
  with check (true);

create policy "Admin delete assets"
  on public.lms_assets for delete
  to authenticated
  using (true);

-- 3. Tạo Storage Bucket công khai tên 'lms-assets'
insert into storage.buckets (id, name, public)
values ('lms-assets', 'lms-assets', true)
on conflict (id) do nothing;

create policy "Public read storage"
  on storage.objects for select
  using (bucket_id = 'lms-assets');

create policy "Admin upload storage"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'lms-assets');

create policy "Admin delete storage"
  on storage.objects for delete
  to authenticated
  using (bucket_id = 'lms-assets');
```

---

**Bước 2: Mã nguồn `index.html` hoàn chỉnh**

Thay 2 dòng `SUPABASE_URL` và `SUPABASE_ANON_KEY` ở đầu phần `<script type="module">` bằng khóa từ mục **Project Settings → API** của Supabase.

```html
<!DOCTYPE html>
<html lang="vi">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Thư Viện Học Liệu 3D & Video | LMS</title>
  <meta name="description" content="Cổng học liệu trực quan 3D (GLB, GLTF, PLY) và Video bài giảng tương tác trực tiếp trên trình duyệt cho sinh viên.">
  <meta name="robots" content="index, follow">
  <meta property="og:title" content="Thư Viện Học Liệu 3D & Video | LMS">
  <meta property="og:description" content="Khám phá mô hình 3D tương tác và video học tập trực tuyến.">
  <meta property="og:type" content="website">

  <!-- Structured Data chuẩn SEO LMS -->
  <script type="application/ld+json">
  {
    "@context": "https://schema.org",
    "@type": "DataCatalog",
    "name": "Thư Viện Học Liệu 3D & Video LMS",
    "description": "Kho học liệu mô hình 3D tương tác và video giảng dạy trực tuyến.",
    "learningResourceType": ["3D Model", "Video"]
  }
  </script>

  <script src="https://cdn.tailwindcss.com"></script>

  <style>
    * { box-sizing: border-box; }
    html, body {
      margin: 0;
      padding: 0;
      min-height: 100%;
      background: #05070e;
      color: #f1f5f9;
      font-family: Inter, system-ui, -apple-system, sans-serif;
    }

    /* Nền chấm sao tĩnh nhẹ cho trang chủ Gallery */
    .cosmic-bg {
      background-color: #05070e;
      background-image:
        radial-gradient(circle at 18% 12%, rgba(56, 189, 248, 0.11), transparent 36%),
        radial-gradient(circle at 82% 18%, rgba(99, 102, 241, 0.10), transparent 38%),
        radial-gradient(rgba(255, 255, 255, 0.16) 1px, transparent 1px);
      background-size: 100% 100%, 100% 100%, 42px 42px;
    }

    .glass {
      background: rgba(11, 16, 30, 0.78);
      backdrop-filter: blur(14px);
      -webkit-backdrop-filter: blur(14px);
      border: 1px solid rgba(148, 163, 184, 0.16);
    }

    .asset-card {
      background: rgba(13, 19, 34, 0.75);
      border: 1px solid rgba(148, 163, 184, 0.14);
      transition: transform 0.22s ease, border-color 0.22s ease, box-shadow 0.22s ease;
    }
    .asset-card:hover {
      transform: translateY(-4px);
      border-color: rgba(56, 189, 248, 0.45);
      box-shadow: 0 14px 36px -12px rgba(56, 189, 248, 0.22);
    }

    .ctrl-btn { transition: all 0.16s ease; }
    .ctrl-btn.active {
      background: rgba(56, 189, 248, 0.22);
      border-color: rgba(56, 189, 248, 0.55);
      color: #7dd3fc;
    }

    input[type="range"] { accent-color: #38bdf8; cursor: pointer; }
    canvas { display: block; }
  </style>

  <script type="importmap">
  {
    "imports": {
      "three": "https://cdn.jsdelivr.net/npm/three@0.170.0/build/three.module.js",
      "three/addons/": "https://cdn.jsdelivr.net/npm/three@0.170.0/examples/jsm/"
    }
  }
  </script>
</head>

<body class="cosmic-bg antialiased">

  <!-- HEADER LMS -->
  <header class="sticky top-0 z-30 glass border-x-0 border-t-0">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 h-16 flex items-center justify-between gap-3">
      <div class="flex items-center gap-2.5 min-w-0">
        <div class="w-8 h-8 rounded-lg bg-sky-500/20 border border-sky-400/40 flex items-center justify-center text-sky-300 font-bold text-sm shrink-0">
          3D
        </div>
        <h1 class="text-sm sm:text-base font-semibold tracking-tight text-slate-100 truncate">
          Học Liệu 3D & Video
        </h1>
      </div>

      <!-- Tìm kiếm -->
      <div class="flex-1 max-w-xs hidden md:block">
        <input id="searchInput" type="search" placeholder="Tìm học liệu..."
          class="w-full px-3.5 py-1.5 rounded-xl bg-slate-900/70 border border-slate-700/60 text-xs text-slate-100 placeholder-slate-500 focus:outline-none focus:border-sky-400/60">
      </div>

      <!-- Khu vực Admin -->
      <div class="flex items-center gap-2 shrink-0">
        <button id="openUploadBtn" class="hidden px-3.5 py-2 rounded-xl bg-sky-500 hover:bg-sky-400 text-slate-950 font-semibold text-xs transition cursor-pointer">
          + Tải lên
        </button>
        <button id="adminAuthBtn" class="px-3 py-2 rounded-xl border border-slate-700/70 bg-slate-900/60 hover:bg-slate-800 text-slate-300 text-xs font-medium transition cursor-pointer">
          Quản trị
        </button>
      </div>
    </div>
  </header>

  <!-- CẢNH BÁO CHƯA CẤU HÌNH SUPABASE -->
  <div id="configBanner" class="hidden max-w-7xl mx-auto px-4 sm:px-6 pt-4">
    <div class="p-3.5 rounded-xl bg-amber-500/10 border border-amber-400/35 text-amber-200 text-xs flex items-center justify-between gap-3">
      <span>Chưa điền <strong>SUPABASE_URL</strong> và <strong>SUPABASE_ANON_KEY</strong> trong file <code>index.html</code>.</span>
    </div>
  </div>

  <!-- MAIN GALLERY -->
  <main class="max-w-7xl mx-auto px-4 sm:px-6 py-6 space-y-6">

    <!-- Thanh lọc tối giản -->
    <nav aria-label="Bộ lọc học liệu" class="flex flex-wrap items-center justify-between gap-3">
      <div class="flex items-center gap-1.5">
        <button data-type="all" class="type-pill px-3.5 py-1.5 rounded-xl text-xs font-medium bg-sky-500/20 text-sky-300 border border-sky-400/45 transition cursor-pointer">
          Tất cả
        </button>
        <button data-type="3d" class="type-pill px-3.5 py-1.5 rounded-xl text-xs font-medium text-slate-400 border border-slate-800 hover:text-slate-200 transition cursor-pointer">
          Mô hình 3D
        </button>
        <button data-type="video" class="type-pill px-3.5 py-1.5 rounded-xl text-xs font-medium text-slate-400 border border-slate-800 hover:text-slate-200 transition cursor-pointer">
          Video
        </button>
      </div>

      <!-- Lọc theo chuyên đề -->
      <div id="categoryBar" class="flex items-center gap-1.5 overflow-x-auto max-w-full pb-1"></div>
    </nav>

    <!-- Tìm kiếm mobile -->
    <div class="md:hidden">
      <input id="searchInputMobile" type="search" placeholder="Tìm học liệu..."
        class="w-full px-3.5 py-2 rounded-xl bg-slate-900/70 border border-slate-700/60 text-xs text-slate-100 placeholder-slate-500 focus:outline-none focus:border-sky-400/60">
    </div>

    <!-- Lưới thẻ học liệu -->
    <section id="galleryGrid" aria-label="Danh sách học liệu"
      class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-5">
    </section>

    <!-- Trạng thái tải / Trống -->
    <div id="galleryState" class="hidden py-20 text-center text-sm text-slate-400"></div>
  </main>

  <!-- ================================================= -->
  <!-- MODAL XEM 3D TOÀN MÀN HÌNH (VŨ TRỤ SAO THREE.JS)  -->
  <!-- ================================================= -->
  <div id="viewer3DModal" class="hidden fixed inset-0 z-50 bg-[#04060c]">
    <div id="threeContainer" class="absolute inset-0"></div>

    <!-- Thanh trên -->
    <div class="fixed top-4 left-4 right-4 z-20 flex items-center justify-between gap-3 pointer-events-none">
      <div class="flex items-center gap-2.5 pointer-events-auto max-w-[75vw]">
        <button id="close3DBtn" class="glass hover:bg-slate-800 px-3.5 py-2 rounded-xl text-xs font-medium text-slate-100 flex items-center gap-1.5 cursor-pointer">
          <span>← Quay lại</span>
        </button>
        <div class="glass px-3.5 py-2 rounded-xl flex items-center gap-2 min-w-0">
          <span id="viewer3DTitle" class="text-xs sm:text-sm font-medium text-slate-100 truncate"></span>
          <span id="viewer3DFormat" class="text-[10px] font-semibold uppercase px-1.5 py-0.5 rounded bg-sky-500/20 text-sky-300 shrink-0"></span>
        </div>
      </div>
    </div>

    <!-- Tiến trình tải 3D -->
    <div id="loader3DStatus" class="hidden fixed top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2 z-20 glass px-6 py-4 rounded-2xl text-xs text-slate-200 text-center">
      Đang nạp mô hình 3D...
    </div>

    <!-- Thanh điều khiển 3D phía dưới -->
    <div class="fixed bottom-5 left-1/2 -translate-x-1/2 z-20 glass px-3 py-2 rounded-2xl flex items-center gap-1.5 sm:gap-2 max-w-[95vw] overflow-x-auto shadow-2xl">
      <button id="rotateBtn" class="ctrl-btn shrink-0 px-3 py-2 rounded-xl border border-slate-700/70 bg-slate-900/50 hover:bg-slate-800 text-xs font-medium cursor-pointer">
        ⟳ Xoay
      </button>
      <button id="resetBtn" class="ctrl-btn shrink-0 px-3 py-2 rounded-xl border border-slate-700/70 bg-slate-900/50 hover:bg-slate-800 text-xs font-medium cursor-pointer">
        ↺ Đặt lại
      </button>
      <button id="wireframeBtn" class="ctrl-btn shrink-0 px-3 py-2 rounded-xl border border-slate-700/70 bg-slate-900/50 hover:bg-slate-800 text-xs font-medium cursor-pointer">
        ◇ Khung dây
      </button>
      <button id="plyModeBtn" class="hidden ctrl-btn shrink-0 px-3 py-2 rounded-xl border border-slate-700/70 bg-slate-900/50 hover:bg-slate-800 text-xs font-medium cursor-pointer">
        ❖ Điểm / Lưới
      </button>
      <button id="starsBtn" class="ctrl-btn active shrink-0 px-3 py-2 rounded-xl border border-slate-700/70 bg-slate-900/50 hover:bg-slate-800 text-xs font-medium cursor-pointer">
        ✦ Sao
      </button>

      <div class="h-5 w-px bg-slate-700/70 mx-0.5 shrink-0"></div>

      <div class="flex items-center gap-2 px-1 shrink-0" title="Độ sáng">
        <span class="text-xs text-slate-400">☀</span>
        <input id="exposureSlider" type="range" min="0.4" max="2.4" step="0.05" value="1.2" class="w-20 sm:w-24 h-1.5">
      </div>

      <button id="full3DBtn" class="ctrl-btn shrink-0 px-3 py-2 rounded-xl border border-slate-700/70 bg-slate-900/50 hover:bg-slate-800 text-xs font-medium cursor-pointer" title="Toàn màn hình">
        ⛶
      </button>
    </div>
  </div>

  <!-- ================================================= -->
  <!-- MODAL XEM VIDEO TOÀN MÀN HÌNH                     -->
  <!-- ================================================= -->
  <div id="videoModal" class="hidden fixed inset-0 z-50 bg-slate-950/90 backdrop-blur-md flex flex-col items-center justify-center p-4 sm:p-8">
    <div class="w-full max-w-5xl space-y-3">
      <div class="flex items-center justify-between gap-3">
        <button id="closeVideoBtn" class="glass hover:bg-slate-800 px-3.5 py-2 rounded-xl text-xs font-medium text-slate-100 cursor-pointer">
          ← Quay lại
        </button>
        <div id="videoModalTitle" class="text-xs sm:text-sm font-medium text-slate-200 truncate flex-1 text-center px-2"></div>
        <button id="loopVideoBtn" class="ctrl-btn glass px-3 py-2 rounded-xl text-xs font-medium text-slate-200 cursor-pointer">
          ⟳ Lặp
        </button>
      </div>

      <div class="glass p-2 rounded-2xl shadow-2xl">
        <video id="videoPlayer" controls playsinline class="w-full max-h-[78vh] rounded-xl bg-black outline-none"></video>
      </div>
    </div>
  </div>

  <!-- ================================================= -->
  <!-- MODAL ĐĂNG NHẬP ADMIN                             -->
  <!-- ================================================= -->
  <div id="loginModal" class="hidden fixed inset-0 z-50 bg-slate-950/80 backdrop-blur-sm flex items-center justify-center p-4">
    <form id="loginForm" class="glass w-full max-w-sm rounded-2xl p-6 space-y-4 shadow-2xl">
      <div class="flex items-center justify-between">
        <h2 class="text-sm font-semibold text-slate-100">Đăng nhập Quản trị</h2>
        <button type="button" id="closeLoginBtn" class="text-slate-400 hover:text-white text-sm cursor-pointer">✕</button>
      </div>
      <div class="space-y-2.5">
        <input id="loginEmail" type="email" required placeholder="Email quản trị"
          class="w-full px-3.5 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700/70 text-xs text-slate-100 focus:outline-none focus:border-sky-400">
        <input id="loginPassword" type="password" required placeholder="Mật khẩu"
          class="w-full px-3.5 py-2.5 rounded-xl bg-slate-900/80 border border-slate-700/70 text-xs text-slate-100 focus:outline-none focus:border-sky-400">
      </div>
      <div id="loginError" class="hidden text-xs text-rose-400"></div>
      <button type="submit" class="w-full py-2.5 rounded-xl bg-sky-500 hover:bg-sky-400 text-slate-950 font-semibold text-xs transition cursor-pointer">
        Đăng nhập
      </button>
    </form>
  </div>

  <!-- ================================================= -->
  <!-- MODAL UPLOAD HỌC LIỆU (CHỈ ADMIN)                 -->
  <!-- ================================================= -->
  <div id="uploadModal" class="hidden fixed inset-0 z-50 bg-slate-950/80 backdrop-blur-sm flex items-center justify-center p-4">
    <form id="uploadForm" class="glass w-full max-w-md rounded-2xl p-6 space-y-4 shadow-2xl">
      <div class="flex items-center justify-between">
        <h2 class="text-sm font-semibold text-slate-100">Đăng tải học liệu mới</h2>
        <button type="button" id="closeUploadBtn" class="text-slate-400 hover:text-white text-sm cursor-pointer">✕</button>
      </div>

      <div class="space-y-3">
        <div>
          <label class="block text-[11px] text-slate-400 mb-1">Tệp 3D (.glb, .gltf, .ply) hoặc Video (.mp4, .webm, .mov)</label>
          <input id="assetFileInput" type="file" required accept=".glb,.gltf,.ply,.mp4,.webm,.mov"
            class="w-full text-xs text-slate-300 file:mr-3 file:py-2 file:px-3 file:rounded-lg file:border-0 file:bg-sky-500/20 file:text-sky-300 hover:file:bg-sky-500/30 cursor-pointer">
        </div>

        <div>
          <label class="block text-[11px] text-slate-400 mb-1">Tên hiển thị</label>
          <input id="assetTitleInput" type="text" required placeholder="VD: Trái tim giải phẫu 3D"
            class="w-full px-3.5 py-2 rounded-xl bg-slate-900/80 border border-slate-700/70 text-xs text-slate-100 focus:outline-none focus:border-sky-400">
        </div>

        <div>
          <label class="block text-[11px] text-slate-400 mb-1">Chuyên đề / Môn học</label>
          <input id="assetCategoryInput" type="text" list="categorySuggestions" placeholder="VD: Giải phẫu, Cơ khí..."
            class="w-full px-3.5 py-2 rounded-xl bg-slate-900/80 border border-slate-700/70 text-xs text-slate-100 focus:outline-none focus:border-sky-400">
          <datalist id="categorySuggestions"></datalist>
        </div>

        <div>
          <label class="block text-[11px] text-slate-400 mb-1">Ảnh bìa preview (tùy chọn — Video tự chụp khung hình)</label>
          <input id="assetThumbInput" type="file" accept="image/png,image/jpeg,image/webp"
            class="w-full text-xs text-slate-300 file:mr-3 file:py-1.5 file:px-3 file:rounded-lg file:border-0 file:bg-slate-800 file:text-slate-300 hover:file:bg-slate-700 cursor-pointer">
        </div>
      </div>

      <div id="uploadStatus" class="hidden text-xs text-sky-300"></div>

      <button id="submitUploadBtn" type="submit" class="w-full py-2.5 rounded-xl bg-sky-500 hover:bg-sky-400 text-slate-950 font-semibold text-xs transition cursor-pointer">
        Tải lên hệ thống
      </button>
    </form>
  </div>

  <script type="module">
    import { createClient } from 'https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2/+esm';
    import * as THREE from 'three';
    import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
    import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
    import { PLYLoader } from 'three/addons/loaders/PLYLoader.js';

    // =====================================================
    // 1. CẤU HÌNH SUPABASE (THAY THÔNG TIN DỰ ÁN CỦA BẠN)
    // =====================================================
    const SUPABASE_URL = 'YOUR_SUPABASE_URL';
    const SUPABASE_ANON_KEY = 'YOUR_SUPABASE_ANON_KEY';
    const BUCKET = 'lms-assets';

    const isConfigured = SUPABASE_URL.startsWith('http') && SUPABASE_ANON_KEY !== 'YOUR_SUPABASE_ANON_KEY';
    const supabase = isConfigured ? createClient(SUPABASE_URL, SUPABASE_ANON_KEY) : null;

    if (!isConfigured) {
      document.getElementById('configBanner').classList.remove('hidden');
    }

    // =====================================================
    // 2. TRẠNG THÁI ỨNG DỤNG & GALLERY
    // =====================================================
    let allAssets = [];
    let currentUser = null;
    let filterType = 'all';
    let filterCategory = 'all';
    let searchQuery = '';

    const galleryGrid = document.getElementById('galleryGrid');
    const galleryState = document.getElementById('galleryState');
    const categoryBar = document.getElementById('categoryBar');
    const categorySuggestions = document.getElementById('categorySuggestions');
    const openUploadBtn = document.getElementById('openUploadBtn');
    const adminAuthBtn = document.getElementById('adminAuthBtn');

    const esc = (str) => String(str || '').replace(/[&<>"']/g, (m) => ({
      '&': '&', '<': '<', '>': '>', '"': '"', "'": '''
    }[m]));

    const sanitizeName = (name) => name
      .normalize('NFD').replace(/[\u0300-\u036f]/g, '')
      .replace(/[^a-zA-Z0-9._-]/g, '_');

    async function checkAuth() {
      if (!supabase) return;
      const { data: { session } } = await supabase.auth.getSession();
      setAuthUI(session?.user || null);
      supabase.auth.onAuthStateChange((_event, sess) => {
        setAuthUI(sess?.user || null);
        renderGallery();
      });
    }

    function setAuthUI(user) {
      currentUser = user;
      if (user) {
        openUploadBtn.classList.remove('hidden');
        adminAuthBtn.textContent = 'Đăng xuất';
      } else {
        openUploadBtn.classList.add('hidden');
        adminAuthBtn.textContent = 'Quản trị';
      }
    }

    async function fetchAssets() {
      if (!supabase) {
        galleryState.textContent = 'Sẵn sàng hiển thị sau khi kết nối Supabase.';
        galleryState.classList.remove('hidden');
        return;
      }

      galleryState.textContent = 'Đang tải danh sách học liệu...';
      galleryState.classList.remove('hidden');
      galleryGrid.innerHTML = '';

      const { data, error } = await supabase
        .from('lms_assets')
        .select('*')
        .order('created_at', { ascending: false });

      if (error) {
        galleryState.textContent = 'Lỗi tải dữ liệu: ' + error.message;
        return;
      }

      allAssets = data || [];
      renderCategories();
      renderGallery();
    }

    function renderCategories() {
      const cats = [...new Set(allAssets.map((a) => a.category || 'Chung'))];
      categorySuggestions.innerHTML = cats.map((c) => `<option value="${esc(c)}">`).join('');

      if (cats.length <= 1) {
        categoryBar.innerHTML = '';
        return;
      }

      const pills = ['all', ...cats];
      categoryBar.innerHTML = pills.map((c) => {
        const active = filterCategory === c;
        return `<button data-cat="${esc(c)}" class="cat-pill shrink-0 px-3 py-1 rounded-lg text-[11px] font-medium border transition cursor-pointer ${
          active
            ? 'bg-indigo-500/20 text-indigo-300 border-indigo-400/50'
            : 'text-slate-400 border-slate-800 hover:text-slate-200'
        }">${c === 'all' ? 'Mọi chuyên đề' : esc(c)}</button>`;
      }).join('');

      categoryBar.querySelectorAll('.cat-pill').forEach((btn) => {
        btn.addEventListener('click', () => {
          filterCategory = btn.dataset.cat;
          renderCategories();
          renderGallery();
        });
      });
    }

    function renderGallery() {
      const q = searchQuery.trim().toLowerCase();
      const filtered = allAssets.filter((item) => {
        if (filterType !== 'all' && item.type !== filterType) return false;
        if (filterCategory !== 'all' && (item.category || 'Chung') !== filterCategory) return false;
        if (q && !item.title.toLowerCase().includes(q) && !(item.category || '').toLowerCase().includes(q)) return false;
        return true;
      });

      galleryGrid.innerHTML = '';

      if (filtered.length === 0) {
        galleryState.textContent = 'Chưa có học liệu phù hợp.';
        galleryState.classList.remove('hidden');
        return;
      }

      galleryState.classList.add('hidden');

      filtered.forEach((item) => {
        const card = document.createElement('article');
        card.className = 'asset-card rounded-2xl overflow-hidden cursor-pointer flex flex-col group relative';

        const previewHtml = item.thumb_url
          ? `<img src="${esc(item.thumb_url)}" alt="${esc(item.title)}" loading="lazy" class="w-full h-full object-cover group-hover:scale-105 transition duration-300">`
          : `<div class="w-full h-full flex items-center justify-center bg-gradient-to-br from-slate-900 via-[#0c1428] to-slate-950">
               <div class="w-14 h-14 rounded-2xl border border-sky-400/30 bg-sky-500/10 flex items-center justify-center text-sky-300 text-2xl group-hover:scale-110 transition">
                 ${item.type === '3d' ? '◈' : '▶'}
               </div>
             </div>`;

        card.innerHTML = `
          <div class="relative aspect-[16/10] bg-slate-950 overflow-hidden">
            ${previewHtml}
            <div class="absolute inset-0 bg-slate-950/0 group-hover:bg-slate-950/35 transition flex items-center justify-center">
              <span class="opacity-0 group-hover:opacity-100 transition px-3.5 py-1.5 rounded-full glass text-xs font-medium text-sky-200">
                ${item.type === '3d' ? 'Mở mô hình 3D' : 'Phát Video'}
              </span>
            </div>
            <span class="absolute top-2.5 left-2.5 px-2 py-0.5 rounded-md glass text-[10px] font-semibold uppercase tracking-wider ${
              item.type === '3d' ? 'text-sky-300' : 'text-indigo-300'
            }">${esc(item.format)}</span>
          </div>
          <div class="p-3.5 flex items-center justify-between gap-2">
            <h2 class="text-xs sm:text-sm font-medium text-slate-100 truncate">${esc(item.title)}</h2>
            <span class="text-[10px] px-2 py-0.5 rounded-md bg-slate-800/90 text-slate-400 shrink-0">${esc(item.category || 'Chung')}</span>
          </div>
        `;

        if (currentUser) {
          const delBtn = document.createElement('button');
          delBtn.className = 'absolute top-2.5 right-2.5 z-10 w-7 h-7 rounded-lg bg-slate-950/80 hover:bg-rose-600 text-slate-300 hover:text-white text-xs flex items-center justify-center border border-slate-700/60 transition cursor-pointer';
          delBtn.title = 'Xóa học liệu';
          delBtn.textContent = '✕';
          delBtn.addEventListener('click', (e) => {
            e.stopPropagation();
            deleteAsset(item);
          });
          card.appendChild(delBtn);
        }

        card.addEventListener('click', () => {
          if (item.type === '3d') open3DViewer(item);
          else openVideoViewer(item);
        });

        galleryGrid.appendChild(card);
      });
    }

    // =====================================================
    // 3. TRÌNH XEM 3D VŨ TRỤ SAO (GLB / GLTF / PLY)
    // =====================================================
    const viewer3DModal = document.getElementById('viewer3DModal');
    const threeContainer = document.getElementById('threeContainer');
    const viewer3DTitle = document.getElementById('viewer3DTitle');
    const viewer3DFormat = document.getElementById('viewer3DFormat');
    const loader3DStatus = document.getElementById('loader3DStatus');
    const rotateBtn = document.getElementById('rotateBtn');
    const wireframeBtn = document.getElementById('wireframeBtn');
    const plyModeBtn = document.getElementById('plyModeBtn');
    const starsBtn = document.getElementById('starsBtn');
    const exposureSlider = document.getElementById('exposureSlider');

    let scene, camera, renderer, controls, starsGroup;
    let currentObject = null;
    let currentPlyGeometry = null;
    let plyRenderAsPoints = false;
    let mixer = null;
    let rafId = null;
    let isWireframe = false;
    let originalCamPos = new THREE.Vector3(0, 1.2, 6);
    let originalTarget = new THREE.Vector3(0, 0, 0);

    const gltfLoader = new GLTFLoader();
    const plyLoader = new PLYLoader();
    const clock = new THREE.Clock();

    function initThreeEngine() {
      if (renderer) return;

      scene = new THREE.Scene();
      scene.background = new THREE.Color(0x04060c);

      camera = new THREE.PerspectiveCamera(42, window.innerWidth / window.innerHeight, 0.01, 500);
      renderer = new THREE.WebGLRenderer({ antialias: true, powerPreference: 'high-performance' });
      renderer.setSize(window.innerWidth, window.innerHeight);
      renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
      renderer.outputColorSpace = THREE.SRGBColorSpace;
      renderer.toneMapping = THREE.ACESFilmicToneMapping;
      renderer.toneMappingExposure = 1.2;
      threeContainer.appendChild(renderer.domElement);

      // Hệ đèn PBR chuẩn nền tối
      scene.add(new THREE.HemisphereLight(0xe2e8f0, 0x1e293b, 1.15));
      scene.add(new THREE.AmbientLight(0xffffff, 0.85));

      const keyLight = new THREE.DirectionalLight(0xffffff, 2.5);
      keyLight.position.set(5, 7, 6);
      scene.add(keyLight);

      const fillLight = new THREE.DirectionalLight(0xdbeafe, 1.4);
      fillLight.position.set(-6, 2, 4);
      scene.add(fillLight);

      const rimLight = new THREE.DirectionalLight(0x93c5fd, 1.9);
      rimLight.position.set(0, 4, -6);
      scene.add(rimLight);

      controls = new OrbitControls(camera, renderer.domElement);
      controls.enableDamping = true;
      controls.dampingFactor = 0.06;
      controls.minDistance = 0.35;
      controls.maxDistance = 24;
      controls.autoRotateSpeed = 1.4;

      // Bầu trời sao 3D đa tầng (xoay đồng bộ theo camera, chừa vùng rỗng trung tâm)
      starsGroup = new THREE.Group();
      scene.add(starsGroup);

      const starTex = (() => {
        const c = document.createElement('canvas');
        c.width = 64; c.height = 64;
        const ctx = c.getContext('2d');
        const g = ctx.createRadialGradient(32, 32, 0, 32, 32, 32);
        g.addColorStop(0, 'rgba(255,255,255,1)');
        g.addColorStop(0.24, 'rgba(215,238,255,0.85)');
        g.addColorStop(0.58, 'rgba(120,175,255,0.18)');
        g.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = g;
        ctx.fillRect(0, 0, 64, 64);
        return new THREE.CanvasTexture(c);
      })();

      const makeLayer = (count, minR, maxR, size, opacity) => {
        const pos = new Float32Array(count * 3);
        const col = new Float32Array(count * 3);
        const palette = [
          new THREE.Color('#ffffff'),
          new THREE.Color('#dbeafe'),
          new THREE.Color('#bae6fd'),
          new THREE.Color('#fef3c7'),
          new THREE.Color('#c7d2fe')
        ];
        for (let i = 0; i < count; i++) {
          const theta = 2 * Math.PI * Math.random();
          const phi = Math.acos(2 * Math.random() - 1);
          const r = minR + Math.cbrt(Math.random()) * (maxR - minR);
          pos[i * 3]     = r * Math.sin(phi) * Math.cos(theta);
          pos[i * 3 + 1] = r * Math.sin(phi) * Math.sin(theta);
          pos[i * 3 + 2] = r * Math.cos(phi);
          const c = palette[Math.floor(Math.random() * palette.length)];
          col[i * 3] = c.r; col[i * 3 + 1] = c.g; col[i * 3 + 2] = c.b;
        }
        const geo = new THREE.BufferGeometry();
        geo.setAttribute('position', new THREE.BufferAttribute(pos, 3));
        geo.setAttribute('color', new THREE.BufferAttribute(col, 3));
        return new THREE.Points(geo, new THREE.PointsMaterial({
          size, map: starTex, vertexColors: true, transparent: true,
          opacity, depthWrite: false, blending: THREE.AdditiveBlending, sizeAttenuation: true
        }));
      };

      starsGroup.add(makeLayer(2600, 22, 110, 0.38, 0.85));
      starsGroup.add(makeLayer(900, 11, 55, 0.55, 0.95));
      starsGroup.add(makeLayer(220, 7.5, 22, 0.32, 0.75));

      window.addEventListener('resize', () => {
        if (!renderer || viewer3DModal.classList.contains('hidden')) return;
        camera.aspect = window.innerWidth / window.innerHeight;
        camera.updateProjectionMatrix();
        renderer.setSize(window.innerWidth, window.innerHeight);
      });
    }

    function disposeCurrent3D(keepPlyGeo = false) {
      if (mixer) {
        mixer.stopAllAction();
        mixer = null;
      }
      if (currentObject) {
        scene.remove(currentObject);
        currentObject.traverse((child) => {
          if (child.isMesh || child.isPoints) {
            if (!keepPlyGeo && child.geometry) child.geometry.dispose();
            const mats = Array.isArray(child.material) ? child.material : [child.material];
            mats.forEach((m) => {
              if (!m) return;
              ['map', 'normalMap', 'roughnessMap', 'metalnessMap', 'emissiveMap', 'aoMap'].forEach((k) => {
                if (m[k]) m[k].dispose();
              });
              m.dispose();
            });
          }
        });
        currentObject = null;
      }
      if (!keepPlyGeo && currentPlyGeometry) {
        currentPlyGeometry.dispose();
        currentPlyGeometry = null;
      }
    }

    function fitAndCenterObject(obj) {
      const box = new THREE.Box3().setFromObject(obj);
      const center = box.getCenter(new THREE.Vector3());
      const size = box.getSize(new THREE.Vector3());
      const maxDim = Math.max(size.x, size.y, size.z) || 1;

      obj.position.sub(center);
      const scale = 3.2 / maxDim;
      obj.scale.setScalar(scale);

      const scaledSize = maxDim * scale;
      const dist = scaledSize / (2 * Math.tan(THREE.MathUtils.degToRad(camera.fov / 2)));
      camera.position.set(0, scaledSize * 0.22, dist * 1.65);
      controls.target.set(0, 0, 0);
      controls.update();

      originalCamPos = camera.position.clone();
      originalTarget = controls.target.clone();
    }

    function buildPlyObject(geometry, asPoints) {
      disposeCurrent3D(true);
      const hasColor = Boolean(geometry.attributes.color);
      let obj;

      if (asPoints) {
        const mat = new THREE.PointsMaterial({
          size: 0.028,
          vertexColors: hasColor,
          color: hasColor ? 0xffffff : 0x7dd3fc,
          sizeAttenuation: true
        });
        obj = new THREE.Points(geometry, mat);
      } else {
        if (!geometry.attributes.normal) geometry.computeVertexNormals();
        const mat = new THREE.MeshStandardMaterial({
          color: hasColor ? 0xffffff : 0xdbeafe,
          vertexColors: hasColor,
          roughness: 0.48,
          metalness: 0.1,
          side: THREE.DoubleSide,
          wireframe: isWireframe
        });
        obj = new THREE.Mesh(geometry, mat);
      }

      const wrapper = new THREE.Group();
      wrapper.add(obj);
      scene.add(wrapper);
      currentObject = wrapper;
      fitAndCenterObject(wrapper);
    }

    function applyWireframe(enabled) {
      if (!currentObject) return;
      currentObject.traverse((child) => {
        if (child.isMesh && child.material) {
          const mats = Array.isArray(child.material) ? child.material : [child.material];
          mats.forEach((m) => { m.wireframe = enabled; });
        }
      });
    }

    function animate3D() {
      rafId = requestAnimationFrame(animate3D);
      const delta = clock.getDelta();
      if (mixer) mixer.update(delta);
      if (starsGroup && starsGroup.visible) {
        starsGroup.rotation.y += 0.0002;
        starsGroup.rotation.x += 0.00005;
      }
      controls.update();
      renderer.render(scene, camera);
    }

    function open3DViewer(item) {
      initThreeEngine();
      disposeCurrent3D(false);

      isWireframe = false;
      wireframeBtn.classList.remove('active');
      controls.autoRotate = false;
      rotateBtn.classList.remove('active');
      rotateBtn.textContent = '⟳ Xoay';

      viewer3DTitle.textContent = item.title;
      viewer3DFormat.textContent = item.format;
      plyModeBtn.classList.toggle('hidden', item.format.toLowerCase() !== 'ply');

      viewer3DModal.classList.remove('hidden');
      document.body.style.overflow = 'hidden';

      camera.aspect = window.innerWidth / window.innerHeight;
      camera.updateProjectionMatrix();
      renderer.setSize(window.innerWidth, window.innerHeight);

      loader3DStatus.textContent = 'Đang nạp mô hình 3D...';
      loader3DStatus.classList.remove('hidden');

      if (!rafId) animate3D();

      const onProgress = (xhr) => {
        if (xhr.total > 0) {
          loader3DStatus.textContent = `Đang nạp mô hình... ${Math.round((xhr.loaded / xhr.total) * 100)}%`;
        }
      };

      const onError = (err) => {
        console.error(err);
        loader3DStatus.textContent = 'Không thể tải tệp mô hình 3D này.';
      };

      if (item.format.toLowerCase() === 'ply') {
        plyLoader.load(item.file_url, (geo) => {
          currentPlyGeometry = geo;
          plyRenderAsPoints = geo.index === null;
          plyModeBtn.classList.toggle('active', plyRenderAsPoints);
          buildPlyObject(geo, plyRenderAsPoints);
          loader3DStatus.classList.add('hidden');
        }, onProgress, onError);
      } else {
        gltfLoader.load(item.file_url, (gltf) => {
          currentObject = gltf.scene;
          scene.add(currentObject);
          fitAndCenterObject(currentObject);
          if (gltf.animations?.length) {
            mixer = new THREE.AnimationMixer(currentObject);
            gltf.animations.forEach((clip) => mixer.clipAction(clip).play());
          }
          loader3DStatus.classList.add('hidden');
        }, onProgress, onError);
      }
    }

    function close3DViewer() {
      if (rafId) {
        cancelAnimationFrame(rafId);
        rafId = null;
      }
      if (document.fullscreenElement) document.exitFullscreen().catch(() => {});
      disposeCurrent3D(false);
      viewer3DModal.classList.add('hidden');
      document.body.style.overflow = '';
    }

    // =====================================================
    // 4. TRÌNH PHÁT VIDEO MODAL
    // =====================================================
    const videoModal = document.getElementById('videoModal');
    const videoPlayer = document.getElementById('videoPlayer');
    const videoModalTitle = document.getElementById('videoModalTitle');
    const loopVideoBtn = document.getElementById('loopVideoBtn');

    function openVideoViewer(item) {
      videoModalTitle.textContent = item.title;
      videoPlayer.src = item.file_url;
      videoPlayer.loop = false;
      loopVideoBtn.classList.remove('active');
      videoModal.classList.remove('hidden');
      document.body.style.overflow = 'hidden';
      videoPlayer.play().catch(() => {});
    }

    function closeVideoViewer() {
      videoPlayer.pause();
      videoPlayer.removeAttribute('src');
      videoPlayer.load();
      videoModal.classList.add('hidden');
      document.body.style.overflow = '';
    }

    // =====================================================
    // 5. ADMIN: ĐĂNG NHẬP, UPLOAD (TỰ CHỤP THUMB VIDEO), XÓA
    // =====================================================
    const loginModal = document.getElementById('loginModal');
    const loginForm = document.getElementById('loginForm');
    const loginError = document.getElementById('loginError');

    const uploadModal = document.getElementById('uploadModal');
    const uploadForm = document.getElementById('uploadForm');
    const assetFileInput = document.getElementById('assetFileInput');
    const assetTitleInput = document.getElementById('assetTitleInput');
    const assetCategoryInput = document.getElementById('assetCategoryInput');
    const assetThumbInput = document.getElementById('assetThumbInput');
    const uploadStatus = document.getElementById('uploadStatus');
    const submitUploadBtn = document.getElementById('submitUploadBtn');

    function captureVideoThumbnail(file) {
      return new Promise((resolve) => {
        const v = document.createElement('video');
        const url = URL.createObjectURL(file);
        v.muted = true;
        v.playsInline = true;
        v.preload = 'metadata';
        v.src = url;

        const cleanup = () => URL.revokeObjectURL(url);
        v.onloadeddata = () => {
          v.currentTime = Math.min(1, (v.duration || 1) * 0.15);
        };
        v.onseeked = () => {
          const c = document.createElement('canvas');
          c.width = 640;
          c.height = Math.round((v.videoHeight / (v.videoWidth || 1)) * 640) || 360;
          c.getContext('2d').drawImage(v, 0, 0, c.width, c.height);
          c.toBlob((blob) => { cleanup(); resolve(blob); }, 'image/jpeg', 0.78);
        };
        v.onerror = () => { cleanup(); resolve(null); };
      });
    }

    assetFileInput.addEventListener('change', (e) => {
      const f = e.target.files?.[0];
      if (f && !assetTitleInput.value.trim()) {
        assetTitleInput.value = f.name.replace(/\.[^/.]+$/, '');
      }
    });

    uploadForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      if (!supabase || !currentUser) return;

      const file = assetFileInput.files?.[0];
      if (!file) return;

      const ext = file.name.split('.').pop().toLowerCase();
      const is3D = ['glb', 'gltf', 'ply'].includes(ext);
      const isVideo = ['mp4', 'webm', 'mov'].includes(ext);
      if (!is3D && !isVideo) {
        uploadStatus.textContent = 'Định dạng không được hỗ trợ.';
        uploadStatus.classList.remove('hidden');
        return;
      }

      submitUploadBtn.disabled = true;
      uploadStatus.textContent = 'Đang tải tệp lên máy chủ...';
      uploadStatus.classList.remove('hidden');

      try {
        const stamp = Date.now();
        const folder = is3D ? '3d' : 'video';
        const filePath = `${folder}/${stamp}_${sanitizeName(file.name)}`;

        const { error: upErr } = await supabase.storage.from(BUCKET).upload(filePath, file);
        if (upErr) throw upErr;

        const { data: { publicUrl: fileUrl } } = supabase.storage.from(BUCKET).getPublicUrl(filePath);

        // Xử lý ảnh bìa (từ người dùng hoặc tự chụp khung hình video)
        let thumbBlob = assetThumbInput.files?.[0] || null;
        if (!thumbBlob && isVideo) {
          uploadStatus.textContent = 'Đang tạo ảnh preview...';
          thumbBlob = await captureVideoThumbnail(file);
        }

        let thumbUrl = null;
        let thumbPath = null;
        if (thumbBlob) {
          thumbPath = `thumbs/${stamp}_thumb.jpg`;
          const { error: thErr } = await supabase.storage.from(BUCKET).upload(thumbPath, thumbBlob, {
            contentType: thumbBlob.type || 'image/jpeg'
          });
          if (!thErr) {
            thumbUrl = supabase.storage.from(BUCKET).getPublicUrl(thumbPath).data.publicUrl;
          }
        }

        uploadStatus.textContent = 'Đang lưu thông tin học liệu...';
        const { error: dbErr } = await supabase.from('lms_assets').insert({
          title: assetTitleInput.value.trim(),
          category: assetCategoryInput.value.trim() || 'Chung',
          type: is3D ? '3d' : 'video',
          format: ext,
          file_url: fileUrl,
          file_path: filePath,
          thumb_url: thumbUrl,
          thumb_path: thumbPath,
          file_size: file.size
        });
        if (dbErr) throw dbErr;

        uploadForm.reset();
        uploadStatus.classList.add('hidden');
        uploadModal.classList.add('hidden');
        await fetchAssets();
      } catch (err) {
        uploadStatus.textContent = 'Lỗi tải lên: ' + (err.message || err);
      } finally {
        submitUploadBtn.disabled = false;
      }
    });

    async function deleteAsset(item) {
      if (!confirm(`Xóa học liệu "${item.title}"?`)) return;
      const paths = [item.file_path, item.thumb_path].filter(Boolean);
      if (paths.length) await supabase.storage.from(BUCKET).remove(paths);
      await supabase.from('lms_assets').delete().eq('id', item.id);
      await fetchAssets();
    }

    // =====================================================
    // 6. SỰ KIỆN GIAO DIỆN
    // =====================================================
    document.querySelectorAll('.type-pill').forEach((btn) => {
      btn.addEventListener('click', () => {
        filterType = btn.dataset.type;
        document.querySelectorAll('.type-pill').forEach((b) => {
          const active = b.dataset.type === filterType;
          b.className = `type-pill px-3.5 py-1.5 rounded-xl text-xs font-medium border transition cursor-pointer ${
            active
              ? 'bg-sky-500/20 text-sky-300 border-sky-400/45'
              : 'text-slate-400 border-slate-800 hover:text-slate-200'
          }`;
        });
        renderGallery();
      });
    });

    const handleSearch = (e) => {
      searchQuery = e.target.value;
      renderGallery();
    };
    document.getElementById('searchInput').addEventListener('input', handleSearch);
    document.getElementById('searchInputMobile').addEventListener('input', handleSearch);

    adminAuthBtn.addEventListener('click', async () => {
      if (!supabase) return alert('Vui lòng cấu hình SUPABASE_URL và SUPABASE_ANON_KEY trước.');
      if (currentUser) {
        await supabase.auth.signOut();
      } else {
        loginError.classList.add('hidden');
        loginModal.classList.remove('hidden');
      }
    });

    document.getElementById('closeLoginBtn').addEventListener('click', () => loginModal.classList.add('hidden'));
    loginForm.addEventListener('submit', async (e) => {
      e.preventDefault();
      loginError.classList.add('hidden');
      const { error } = await supabase.auth.signInWithPassword({
        email: document.getElementById('loginEmail').value.trim(),
        password: document.getElementById('loginPassword').value
      });
      if (error) {
        loginError.textContent = 'Sai email hoặc mật khẩu.';
        loginError.classList.remove('hidden');
        return;
      }
      loginForm.reset();
      loginModal.classList.add('hidden');
    });

    openUploadBtn.addEventListener('click', () => {
      uploadStatus.classList.add('hidden');
      uploadModal.classList.remove('hidden');
    });
    document.getElementById('closeUploadBtn').addEventListener('click', () => uploadModal.classList.add('hidden'));

    // Điều khiển Modal 3D & Video
    document.getElementById('close3DBtn').addEventListener('click', close3DViewer);
    document.getElementById('closeVideoBtn').addEventListener('click', closeVideoViewer);

    rotateBtn.addEventListener('click', () => {
      controls.autoRotate = !controls.autoRotate;
      rotateBtn.classList.toggle('active', controls.autoRotate);
      rotateBtn.textContent = controls.autoRotate ? '⏸ Dừng' : '⟳ Xoay';
    });

    document.getElementById('resetBtn').addEventListener('click', () => {
      camera.position.copy(originalCamPos);
      controls.target.copy(originalTarget);
      controls.update();
    });

    wireframeBtn.addEventListener('click', () => {
      isWireframe = !isWireframe;
      wireframeBtn.classList.toggle('active', isWireframe);
      applyWireframe(isWireframe);
    });

    plyModeBtn.addEventListener('click', () => {
      if (!currentPlyGeometry) return;
      plyRenderAsPoints = !plyRenderAsPoints;
      plyModeBtn.classList.toggle('active', plyRenderAsPoints);
      buildPlyObject(currentPlyGeometry, plyRenderAsPoints);
    });

    starsBtn.addEventListener('click', () => {
      if (!starsGroup) return;
      starsGroup.visible = !starsGroup.visible;
      starsBtn.classList.toggle('active', starsGroup.visible);
    });

    exposureSlider.addEventListener('input', (e) => {
      if (renderer) renderer.toneMappingExposure = parseFloat(e.target.value);
    });

    document.getElementById('full3DBtn').addEventListener('click', () => {
      if (!document.fullscreenElement) viewer3DModal.requestFullscreen().catch(() => {});
      else document.exitFullscreen().catch(() => {});
    });

    loopVideoBtn.addEventListener('click', () => {
      videoPlayer.loop = !videoPlayer.loop;
      loopVideoBtn.classList.toggle('active', videoPlayer.loop);
    });

    window.addEventListener('keydown', (e) => {
      if (e.key !== 'Escape') return;
      if (!viewer3DModal.classList.contains('hidden')) close3DViewer();
      if (!videoModal.classList.contains('hidden')) closeVideoViewer();
      if (!uploadModal.classList.contains('hidden')) uploadModal.classList.add('hidden');
      if (!loginModal.classList.contains('hidden')) loginModal.classList.add('hidden');
    });

    // Khởi chạy
    checkAuth().then(fetchAssets);
  </script>
</body>
</html>
```

---

**Bước 3: Kích hoạt vận hành**

1. **Tạo tài khoản Admin:** Trong Supabase, vào **Authentication → Users → Add user** để tạo email/mật khẩu đăng nhập quản trị cho bạn (nên tắt *Allow new users to sign up* để tránh người lạ tự đăng ký).
2. **Kiểm tra giới hạn file:** Trong **Storage → Settings**, chỉnh **Global file size limit** lên mức phù hợp với dung lượng video/model `.ply` của bạn (mặc định gói Free tối đa 50MB/tệp).
