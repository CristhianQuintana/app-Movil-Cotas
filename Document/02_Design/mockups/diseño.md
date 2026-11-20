<!DOCTYPE html>

<html class="dark" lang="es"><head>
<meta charset="utf-8"/>
<meta content="width=device-width, initial-scale=1.0" name="viewport"/>
<title>COTAS Play - Inicio</title>
<!-- Fonts -->
<link href="https://fonts.googleapis.com" rel="preconnect"/>
<link crossorigin="" href="https://fonts.gstatic.com" rel="preconnect"/>
<link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;600;700;800&amp;display=swap" rel="stylesheet"/>
<!-- Material Symbols Outlined -->
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&amp;display=swap" rel="stylesheet"/>
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&amp;display=swap" rel="stylesheet"/>
<!-- Tailwind CSS -->
<script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
<script id="tailwind-config">
    tailwind.config = {
      darkMode: "class",
      theme: {
        extend: {
          "colors": {
            "tertiary-container": "#007c98",
            "outline-variant": "#424656",
            "primary-fixed-dim": "#b3c5ff",
            "on-tertiary-container": "#effaff",
            "background": "#0f131d",
            "inverse-surface": "#dfe2f1",
            "error": "#ffb4ab",
            "inverse-primary": "#0054d6",
            "primary-fixed": "#dae1ff",
            "surface-container": "#1c1f2a",
            "on-tertiary-fixed-variant": "#004e60",
            "secondary": "#ffb596",
            "tertiary-fixed-dim": "#4cd6ff",
            "tertiary": "#4cd6ff",
            "surface-variant": "#313540",
            "secondary-fixed": "#ffdbcd",
            "on-secondary-fixed": "#360f00",
            "surface-container-high": "#262a35",
            "on-primary-container": "#f8f7ff",
            "primary-container": "#0066ff",
            "surface-tint": "#b3c5ff",
            "on-secondary-fixed-variant": "#7c2e00",
            "on-error": "#690005",
            "on-primary-fixed-variant": "#003fa4",
            "primary": "#b3c5ff",
            "on-error-container": "#ffdad6",
            "on-secondary-container": "#541d00",
            "on-primary": "#002b75",
            "surface-container-low": "#171b26",
            "on-surface": "#dfe2f1",
            "outline": "#8c90a1",
            "on-tertiary": "#003543",
            "on-primary-fixed": "#001849",
            "surface-container-lowest": "#0a0e18",
            "inverse-on-surface": "#2c303b",
            "secondary-container": "#fe6500",
            "on-surface-variant": "#c2c6d8",
            "surface": "#0f131d",
            "on-tertiary-fixed": "#001f28",
            "surface-container-highest": "#313540",
            "on-background": "#dfe2f1",
            "on-secondary": "#581e00",
            "surface-dim": "#0f131d",
            "error-container": "#93000a",
            "surface-bright": "#353944",
            "secondary-fixed-dim": "#ffb596",
            "tertiary-fixed": "#b7eaff"
          },
          "borderRadius": {
            "DEFAULT": "0.25rem",
            "lg": "0.5rem",
            "xl": "0.75rem",
            "full": "9999px"
          },
          "spacing": {
            "space-lg": "1.5rem",
            "space-md": "1rem",
            "margin": "1rem",
            "gutter": "1rem",
            "space-sm": "0.5rem",
            "space-xl": "2.5rem",
            "space-xs": "0.25rem"
          },
          "fontFamily": {
            "display-hero": ["Plus Jakarta Sans"],
            "headline-lg": ["Plus Jakarta Sans"],
            "label-badge": ["Plus Jakarta Sans"],
            "label-md": ["Plus Jakarta Sans"],
            "body-lg": ["Plus Jakarta Sans"],
            "body-sm": ["Plus Jakarta Sans"],
            "headline-sm": ["Plus Jakarta Sans"],
            "body-md": ["Plus Jakarta Sans"],
            "label-lg": ["Plus Jakarta Sans"],
            "headline-md": ["Plus Jakarta Sans"]
          },
          "fontSize": {
            "display-hero": ["40px", { "lineHeight": "48px", "letterSpacing": "-0.02em", "fontWeight": "800" }],
            "headline-lg": ["28px", { "lineHeight": "36px", "letterSpacing": "-0.015em", "fontWeight": "700" }],
            "label-badge": ["10px", { "lineHeight": "12px", "letterSpacing": "0.06em", "fontWeight": "800" }],
            "label-md": ["12px", { "lineHeight": "16px", "letterSpacing": "0.02em", "fontWeight": "600" }],
            "body-lg": ["16px", { "lineHeight": "24px", "fontWeight": "400" }],
            "body-sm": ["12px", { "lineHeight": "16px", "fontWeight": "400" }],
            "headline-sm": ["18px", { "lineHeight": "24px", "fontWeight": "600" }],
            "body-md": ["14px", { "lineHeight": "20px", "fontWeight": "400" }],
            "label-lg": ["14px", { "lineHeight": "20px", "letterSpacing": "0.01em", "fontWeight": "600" }],
            "headline-md": ["22px", { "lineHeight": "28px", "letterSpacing": "-0.01em", "fontWeight": "700" }]
          }
        }
      }
    }
  </script>
<style>
    .no-scrollbar::-webkit-scrollbar {
      display: none;
    }
    .no-scrollbar {
      -ms-overflow-style: none;
      scrollbar-width: none;
    }
    .live-pulse {
      animation: pulse-glow 2s cubic-bezier(0.4, 0, 0.6, 1) infinite;
    }
    @keyframes pulse-glow {
      0%, 100% { opacity: 1; transform: scale(1); }
      50% { opacity: 0.4; transform: scale(0.9); }
    }
    .hero-glow {
      box-shadow: 0 12px 30px -4px rgba(254, 101, 0, 0.4);
    }
    .card-border-gloss {
      border: 1px solid rgba(255, 255, 255, 0.08);
      background-clip: padding-box;
    }
  </style>
</head>
<body class="bg-background text-on-surface antialiased selection:bg-secondary-container selection:text-white min-h-screen pb-24">
<!-- TopAppBar Fixed / Sticky Header (Executing JSON Specifications) -->
<header class="sticky top-0 z-50 w-full bg-surface/80 dark:bg-surface/80 backdrop-blur-xl shadow-md border-b border-outline-variant/30 dark:border-outline-variant/30">
<div class="flex justify-between items-center w-full px-space-md py-space-sm max-w-7xl mx-auto">
<!-- Brand Logo / Leading -->
<div class="flex items-center gap-space-sm">
<img alt="COTAS Perú S.A.C." class="h-8 md:h-10 w-auto object-contain brightness-110 drop-shadow-sm" src="https://lh3.googleusercontent.com/aida-public/AB6AXuBpaSosLlZP8x8OLDmm8CnLjJ-81xjzLDEY2VnFKbZQNhShC36UMxeglkwk-rbfbjuSiYHj8dxDhfM7ErhyHLB2w2ev-XiT2haqar5pzYsPz78oGFlAW-ijkGTFSymkQDtPpBN-zaR0BFNdKh8vF9pEdnwEGEdpKSg6lTp8z1rRl7ZGSmRq65Akq085C3CBYocCMHGglAE7hXRrSb_anPi_zE2DpwNaMi6jT-5VupduhSZCcOKx0adV-l5wYvXEacdkCAE"/>
</div>
<!-- Action Cluster (Cast, Notifications, Avatar) -->
<div class="flex items-center gap-3">
<!-- Google Cast Icon (JSON Trailing Icon mandate) -->
<button aria-label="Transmitir en TV" class="w-10 h-10 rounded-full flex items-center justify-center text-on-surface-variant hover:text-primary active:scale-95 transition-all bg-surface-container-low/60 card-border-gloss">
<span class="material-symbols-outlined text-xl">cast</span>
</button>
<!-- Notification Bell with Orange Dot -->
<button aria-label="Notificaciones" class="relative w-10 h-10 rounded-full flex items-center justify-center text-on-surface-variant hover:text-primary active:scale-95 transition-all bg-surface-container-low/60 card-border-gloss">
<span class="material-symbols-outlined text-xl">notifications</span>
<span class="absolute top-2.5 right-2.5 w-2 h-2 rounded-full bg-secondary-container ring-2 ring-surface"></span>
</button>
<!-- User Profile Avatar Pill -->
<button class="relative rounded-full ring-2 ring-primary-container/40 p-0.5 active:scale-95 transition-all">
<img class="w-8 h-8 rounded-full object-cover" data-alt="A portrait photograph of a charismatic young Peruvian user with warm rim lighting in a high-tech modern media studio. Deep obsidian background tones with cool neon accents that perfectly align with the sleek dark mode cinema aesthetic of the app interface." src="https://lh3.googleusercontent.com/aida-public/AB6AXuBcpe7psM_pB0TuFiUcShbzUCOqdvB-2Grh8UeWrxGoskl72kLUgPy5xiex7XJ8lrKOlXRWGIbcdGJ2UZKNTiO2zxTDhG925XwAPwCPKIk8qfqtIEtCQI5wDFPUInPA1APQHaV1wwLroby2vyZPXZki3i_XAKoThpVf5IXfRsdcUvFAljtB3qruOf6wqg_GK5-p-qTgtGExKRtxltmCDI9MvzB93f84DUfvd-57o8eeeIge6ADrRejJDQ"/>
</button>
</div>
</div>
</header>
<!-- Horizontal Categories Selector (Pills) -->
<section class="w-full pt-space-sm pb-space-xs sticky top-[57px] z-40 bg-background/90 backdrop-blur-md">
<div class="flex gap-2.5 overflow-x-auto px-space-md no-scrollbar max-w-7xl mx-auto items-center">
<!-- Active Pill -->
<button class="shrink-0 px-4 py-1.5 rounded-full bg-primary-container text-on-primary-container font-label-md text-label-md shadow-md active:scale-95 transition-transform flex items-center gap-1.5">
<span class="material-symbols-outlined text-base">apps</span>
        Todo
      </button>
<!-- Inactive Category Pills -->
<button class="shrink-0 px-4 py-1.5 rounded-full bg-surface-container text-on-surface-variant hover:text-on-surface active:scale-95 transition-transform font-label-md text-label-md card-border-gloss">
        Películas
      </button>
<button class="shrink-0 px-4 py-1.5 rounded-full bg-surface-container text-on-surface-variant hover:text-on-surface active:scale-95 transition-transform font-label-md text-label-md card-border-gloss">
        Series
      </button>
<button class="shrink-0 px-4 py-1.5 rounded-full bg-surface-container text-on-surface-variant hover:text-on-surface active:scale-95 transition-transform font-label-md text-label-md card-border-gloss flex items-center gap-1">
<span class="w-1.5 h-1.5 rounded-full bg-secondary-container"></span>
        Canales en Vivo
      </button>
<button class="shrink-0 px-4 py-1.5 rounded-full bg-surface-container text-on-surface-variant hover:text-on-surface active:scale-95 transition-transform font-label-md text-label-md card-border-gloss">
        Deportes
      </button>
<button class="shrink-0 px-4 py-1.5 rounded-full bg-surface-container text-on-surface-variant hover:text-on-surface active:scale-95 transition-transform font-label-md text-label-md card-border-gloss">
        Infantil
      </button>
</div>
</section>
<!-- Main Content Canvas -->
<main class="w-full max-w-7xl mx-auto space-y-space-xl pt-space-xs">
<!-- Hero Banner Cinematográfico Inmersivo -->
<section class="relative px-space-md">
<div class="relative w-full rounded-2xl overflow-hidden card-border-gloss min-h-[480px] md:min-h-[540px] flex flex-col justify-end p-5 md:p-8 bg-surface-container-lowest">
<!-- Hero Background Poster Image -->
<div class="absolute inset-0 z-0">
<img class="w-full h-full object-cover object-center filter brightness-90" data-alt="A dramatic cinematic wide promotional poster of an Andean mystery thriller named Andes Misterio. Snow-capped shadowy Peruvian peaks tower under a brooding star-filled midnight indigo sky with warm embers of golden fire flying in the wind. A mysterious silhouetted explorer stands before ancient stone monoliths illuminated by cool teal moonlight and warm energetic orange flares." src="https://lh3.googleusercontent.com/aida-public/AB6AXuCPkgO1kkpfQQIkqKbIGhlFzwS0N8Xc4__JplRD4J8A92JvVoveYNMBrWwKcb-uq6kiX8CBS1ud2mOsnKo8JH6dvHqSc7jQPDj_BzVuLgoda6py_TySer9ZkEXCXlukT7TgJzjAJv9oKwe9FWtQVuKwXnq-35C1HsrvtuOb515oaCjE7G5FugHrB4VWh3DTHN0CeMzBwrEbS1EZM-kykh8O9E381T-smP3jm3plvQzhazcaqBasRwOKOA"/>
<!-- Multi-tier Gradients for Legibility & Cinema Glow -->
<div class="absolute inset-0 bg-gradient-to-t from-background via-background/60 to-transparent"></div>
<div class="absolute inset-0 bg-gradient-to-r from-background/90 via-transparent to-transparent"></div>
</div>
<!-- Hero Content Metadata & Badges -->
<div class="relative z-10 max-w-xl space-y-3">
<div class="flex flex-wrap items-center gap-2">
<!-- TOP 10 PERÚ Badge -->
<div class="flex items-center gap-1.5 px-2.5 py-1 rounded-md bg-secondary-container text-white font-label-badge text-label-badge tracking-wider shadow-lg">
<span class="material-symbols-outlined text-xs leading-none" data-weight="fill" style="font-variation-settings: 'FILL' 1;">local_fire_department</span>
<span>TOP 10 PERÚ</span>
</div>
<!-- Format Badge Frosted Micro-Pill -->
<span class="px-2 py-0.5 rounded bg-surface-container-highest/80 backdrop-blur-md text-tertiary-fixed font-label-badge text-label-badge border border-tertiary/30">
              4K HDR
            </span>
<!-- Content Rating Match -->
<span class="px-2 py-0.5 rounded bg-emerald-950/70 border border-emerald-500/30 text-emerald-400 font-label-badge text-label-badge">
              98% COINCIDENCIA
            </span>
</div>
<!-- Title -->
<h1 class="font-display-hero text-[32px] md:text-display-hero leading-tight text-on-surface drop-shadow-md">
            Andes Misterio
          </h1>
<!-- Tags Metadata -->
<p class="font-body-md text-body-md text-on-surface-variant flex items-center gap-2">
<span>Acción</span>
<span class="inline-block w-1 h-1 rounded-full bg-outline"></span>
<span>Suspense</span>
<span class="inline-block w-1 h-1 rounded-full bg-outline"></span>
<span>2h 15m</span>
<span class="inline-block w-1 h-1 rounded-full bg-outline"></span>
<span class="px-1.5 py-0.2 rounded bg-surface-variant text-[11px] font-bold text-outline">16+</span>
</p>
<!-- Synopsis teaser -->
<p class="font-body-sm text-body-sm text-on-surface-variant/90 line-clamp-2 md:line-clamp-3">
            En lo profundo de la cordillera peruana, una expedición descubre una señal electromagnética milenaria que despierta secretos olvidados en el valle sagrado.
          </p>
<!-- Interactive CTAs -->
<div class="flex items-center gap-3 pt-2">
<!-- Primary Action Play CTA -->
<button class="flex items-center justify-center gap-2 px-6 py-3 rounded-full bg-gradient-to-r from-secondary-container to-secondary-container text-white font-label-lg text-label-lg font-bold hero-glow active:scale-95 hover:brightness-110 transition-all">
<span class="material-symbols-outlined text-2xl leading-none" data-weight="fill" style="font-variation-settings: 'FILL' 1;">play_arrow</span>
<span>Reproducir</span>
</button>
<!-- Secondary Action Mi Lista -->
<button class="flex items-center justify-center gap-2 px-5 py-3 rounded-full bg-surface-container-high/80 hover:bg-surface-container-highest backdrop-blur-md text-on-surface font-label-lg text-label-lg card-border-gloss active:scale-95 transition-all">
<span class="material-symbols-outlined text-xl">add</span>
<span>Mi Lista</span>
</button>
<!-- Info Circular Button -->
<button aria-label="Más información" class="w-11 h-11 rounded-full flex items-center justify-center bg-surface-container-high/80 hover:bg-surface-container-highest backdrop-blur-md text-on-surface card-border-gloss active:scale-95 transition-all">
<span class="material-symbols-outlined text-xl">info</span>
</button>
</div>
</div>
</div>
</section>
<!-- Continuar Viendo (Horizontal 16:9 Carousel with Progress Bar) -->
<section class="space-y-space-sm">
<div class="px-space-md flex items-center justify-between">
<h2 class="font-headline-sm text-headline-sm text-on-surface flex items-center gap-2">
<span>Continuar Viendo</span>
<span class="text-xs font-normal text-outline">para Carlos</span>
</h2>
<a class="font-label-md text-label-md text-primary hover:underline flex items-center gap-0.5" href="#">
          Ver todo <span class="material-symbols-outlined text-sm">chevron_right</span>
</a>
</div>
<div class="flex gap-4 overflow-x-auto px-space-md no-scrollbar">
<!-- Continue Card 1 -->
<div class="shrink-0 w-64 md:w-72 group cursor-pointer">
<div class="relative aspect-video rounded-xl overflow-hidden card-border-gloss bg-surface-container">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="A cinematic widescreen 16:9 still frame showing an intense dramatic sequence with a police detective examining glowing clues at night in Lima under rain-slicked city streets, neon reflections casting electric blue and bright orange highlights." src="https://lh3.googleusercontent.com/aida-public/AB6AXuDHqlo39i4KZedILe0v_ByWOZ-0sKUyfWAio9FbWlFSyOgpeu5bs2Ko5B4tkFGkPTQuFCiGCYXJolN98XKind60iWsCejAoKajyixjvS2hkyqLQmdBQOnGFPrf12sPzBDYSvzam3gCvn-rXyXxEQ6C_8RNlrL7kevLUa1n-4KvxOlBMD4zgfE8zlRljHdpMd2MfrB8kWLJ9cJFh5IwmtYQ4voUwN3zr1r-QXHJXMvn6d80SsCV-IZiNnQ"/>
<!-- Quick Play Glass Disc Button Overlay -->
<div class="absolute inset-0 bg-background/30 backdrop-blur-[1px] flex items-center justify-center opacity-85 group-hover:opacity-100 transition-opacity">
<div class="w-10 h-10 rounded-full bg-surface-container-lowest/70 backdrop-blur-md border border-white/20 flex items-center justify-center text-white shadow-lg group-hover:scale-110 transition-transform">
<span class="material-symbols-outlined text-2xl" data-weight="fill" style="font-variation-settings: 'FILL' 1;">play_arrow</span>
</div>
</div>
<!-- Integrated Progress Bar Track -->
<div class="absolute bottom-0 inset-x-0 h-1 bg-surface-variant">
<div class="h-full bg-secondary-container" style="width: 65%;"></div>
</div>
</div>
<div class="mt-2 flex justify-between items-start">
<div>
<p class="font-label-lg text-label-lg text-on-surface truncate">El Último Bastión</p>
<p class="font-body-sm text-body-sm text-outline">T1:E6 • Quedan 18 min</p>
</div>
<button class="text-outline hover:text-on-surface p-1">
<span class="material-symbols-outlined text-base">more_vert</span>
</button>
</div>
</div>
<!-- Continue Card 2 -->
<div class="shrink-0 w-64 md:w-72 group cursor-pointer">
<div class="relative aspect-video rounded-xl overflow-hidden card-border-gloss bg-surface-container">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="A dynamic 16:9 sports frame of a major soccer tournament clash at night in Peru, crisp stadium floodlights, vibrant green grass pitch, players in high-speed motion celebrating a goal with stadium crowds roaring in the darkened stands." src="https://lh3.googleusercontent.com/aida-public/AB6AXuA-_5tYHajBrbt21ggj4fBKgU8HqSwB-X_NXr-TiKKaKzSZM3iabVYvj2EgBDqodybhlW8p_AgoQ-D8w0YOrNS0gQ6AhbxuNOFeM4J6OM82NDTb9xdaEkKrf7_NRfJigeRRQbiLXcUBqm3Y4cek_ioxcX-GbDlD4pXIUyv-5AJz5sil6AB5FKZNVp-42AdhulIhD8t6Q_nJA-A51nQM0ORChyUIkK64dJzWaQotMavKDAzH8XRWeO86cg"/>
<div class="absolute inset-0 bg-background/30 backdrop-blur-[1px] flex items-center justify-center opacity-85 group-hover:opacity-100 transition-opacity">
<div class="w-10 h-10 rounded-full bg-surface-container-lowest/70 backdrop-blur-md border border-white/20 flex items-center justify-center text-white shadow-lg group-hover:scale-110 transition-transform">
<span class="material-symbols-outlined text-2xl" data-weight="fill" style="font-variation-settings: 'FILL' 1;">play_arrow</span>
</div>
</div>
<div class="absolute bottom-0 inset-x-0 h-1 bg-surface-variant">
<div class="h-full bg-secondary-container" style="width: 42%;"></div>
</div>
</div>
<div class="mt-2 flex justify-between items-start">
<div>
<p class="font-label-lg text-label-lg text-on-surface truncate">Liga 1 Te Apuesto - Resumen</p>
<p class="font-body-sm text-body-sm text-outline">Fecha 14 • Quedan 32 min</p>
</div>
<button class="text-outline hover:text-on-surface p-1">
<span class="material-symbols-outlined text-base">more_vert</span>
</button>
</div>
</div>
<!-- Continue Card 3 -->
<div class="shrink-0 w-64 md:w-72 group cursor-pointer">
<div class="relative aspect-video rounded-xl overflow-hidden card-border-gloss bg-surface-container">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="An expansive high-definition documentary landscape showing the Amazon rainforest canopy at sunrise, golden rays cutting through ethereal mist with vibrant wildlife silhouettes in deep emerald and warm dawn hues." src="https://lh3.googleusercontent.com/aida-public/AB6AXuBpU3sDT6Kkq7AWEpTisxBf9bfldMSKDaFAiqVAoScSsrd158KzQF7JZDwoMMx-Jv9X3g0hBOTOrhCil1st95LZf9LStQwtFd71sndJZTbqU4yjmTFo8-EJS3nh2hWf_9Pjuj90y1jJscI928F9C0oDK4zAuN8Aw4p69OAUlOxRg0fRKUohnyRAb0pH2b7hqZ2wTqxTaBoiWClecPWNc__aI7JsGp2HWxu-iXRMo2U3b9ZWP9bTRI4tGQ"/>
<div class="absolute inset-0 bg-background/30 backdrop-blur-[1px] flex items-center justify-center opacity-85 group-hover:opacity-100 transition-opacity">
<div class="w-10 h-10 rounded-full bg-surface-container-lowest/70 backdrop-blur-md border border-white/20 flex items-center justify-center text-white shadow-lg group-hover:scale-110 transition-transform">
<span class="material-symbols-outlined text-2xl" data-weight="fill" style="font-variation-settings: 'FILL' 1;">play_arrow</span>
</div>
</div>
<div class="absolute bottom-0 inset-x-0 h-1 bg-surface-variant">
<div class="h-full bg-secondary-container" style="width: 88%;"></div>
</div>
</div>
<div class="mt-2 flex justify-between items-start">
<div>
<p class="font-label-lg text-label-lg text-on-surface truncate">Planeta Salvaje: Amazonía</p>
<p class="font-body-sm text-body-sm text-outline">Ep. 3 • Quedan 7 min</p>
</div>
<button class="text-outline hover:text-on-surface p-1">
<span class="material-symbols-outlined text-base">more_vert</span>
</button>
</div>
</div>
</div>
</section>
<!-- Canales en Vivo Destacados (Live EPG Grid Cards with Pulse Badge) -->
<section class="space-y-space-sm">
<div class="px-space-md flex items-center justify-between">
<div class="flex items-center gap-2">
<h2 class="font-headline-sm text-headline-sm text-on-surface">Canales en Vivo Destacados</h2>
<span class="flex h-2 w-2 relative">
<span class="animate-ping absolute inline-flex h-full w-full rounded-full bg-secondary-container opacity-75"></span>
<span class="relative inline-flex rounded-full h-2 w-2 bg-secondary-container"></span>
</span>
</div>
<a class="font-label-md text-label-md text-primary hover:underline flex items-center gap-0.5" href="#">
          Guía EPG <span class="material-symbols-outlined text-sm">tv_guide</span>
</a>
</div>
<div class="flex gap-4 overflow-x-auto px-space-md no-scrollbar">
<!-- Live Card 1: América TV -->
<div class="shrink-0 w-60 rounded-xl p-3 bg-surface-container-low hover:bg-surface-container card-border-gloss transition-all cursor-pointer group">
<div class="flex items-center justify-between mb-2.5">
<div class="flex items-center gap-2">
<div class="w-8 h-8 rounded-lg bg-surface-container-highest flex items-center justify-center font-extrabold text-sm text-primary tracking-tighter border border-outline-variant/30">
                A4
              </div>
<div>
<p class="font-label-lg text-label-lg text-on-surface leading-tight">América TV</p>
<p class="text-[10px] text-outline">Canal 104 HD</p>
</div>
</div>
<!-- Live Badge -->
<div class="flex items-center gap-1 px-2 py-0.5 rounded-full bg-secondary-container/90 text-white font-label-badge text-label-badge">
<span class="w-1.5 h-1.5 rounded-full bg-white live-pulse"></span>
              EN VIVO
            </div>
</div>
<div class="relative aspect-video rounded-lg overflow-hidden mb-2 bg-surface-container-lowest">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform" data-alt="A television broadcast live studio in Lima with news anchors in smart attire presenting from a high-tech modern newsroom desk backed by massive digital video walls displaying metropolitan night telemetry in rich deep blue tones." src="https://lh3.googleusercontent.com/aida-public/AB6AXuAfmEl7tD8qA4BHpUwki-FfqhtypPWd5TeX55lhdb5B1ZfVgAjX1ZV4M73uS8MS-eZO6aPDZ6zxut5avHnXuW7tzdE_0zTH5Q6cqDJcF0eK11rJ3vX6dZrX_QpdR4Cr5Uu23W34OHm7dNXxnGhqbhUr5uAnhG3274Fv-uuzzqxMLeLOgf9H9NdqqyBaVyE-mKUiNbs1isvrOBhAVUzWwWaQWDRxzUYnvchIMbqELXg1FdGO5JVamDCKMg"/>
<div class="absolute inset-0 bg-gradient-to-t from-background/80 via-transparent to-transparent"></div>
<span class="absolute bottom-1.5 left-2 font-label-badge text-[11px] text-white">América Noticias: Edición Noche</span>
</div>
<!-- Progress Bar & EPG Time -->
<div class="space-y-1">
<div class="h-1 bg-surface-variant rounded-full overflow-hidden">
<div class="h-full bg-primary-container" style="width: 55%;"></div>
</div>
<div class="flex justify-between text-[11px] text-outline">
<span>20:00 - 21:30</span>
<span class="text-tertiary">Ahora</span>
</div>
</div>
</div>
<!-- Live Card 2: Latina Televisión -->
<div class="shrink-0 w-60 rounded-xl p-3 bg-surface-container-low hover:bg-surface-container card-border-gloss transition-all cursor-pointer group">
<div class="flex items-center justify-between mb-2.5">
<div class="flex items-center gap-2">
<div class="w-8 h-8 rounded-lg bg-surface-container-highest flex items-center justify-center font-extrabold text-sm text-secondary tracking-tighter border border-outline-variant/30">
                L2
              </div>
<div>
<p class="font-label-lg text-label-lg text-on-surface leading-tight">Latina</p>
<p class="text-[10px] text-outline">Canal 102 HD</p>
</div>
</div>
<div class="flex items-center gap-1 px-2 py-0.5 rounded-full bg-secondary-container/90 text-white font-label-badge text-label-badge">
<span class="w-1.5 h-1.5 rounded-full bg-white live-pulse"></span>
              EN VIVO
            </div>
</div>
<div class="relative aspect-video rounded-lg overflow-hidden mb-2 bg-surface-container-lowest">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform" data-alt="A bright entertainment television culinary studio set with energetic celebrity judges tasting gourmet Peruvian dishes surrounded by vibrant warm studio spotlights and studio audiences in the background." src="https://lh3.googleusercontent.com/aida-public/AB6AXuAh7rRIL4V1IG1RlFQV3ziFKWxPDdgTdxL8JPa_SIj6Yi6sF_CDQ3y4WO9QxS-rzv1udgrcv4mgXMhq6OliPqRfL_2OYYbBHklfELw_C-Q1COSV9Ddwj73IDVMV52U_-Q8kfic_DhAM20ATptNBU5nkD6EgK4Fh8zRHI1hsBIwo7Jr7N3QW9o8Okqxq7VzIDDhrGkccHl2IUab6rgucS1ToipZCLFNSFTtRN_tIjooXkrAnVsnp3EO8Ng"/>
<div class="absolute inset-0 bg-gradient-to-t from-background/80 via-transparent to-transparent"></div>
<span class="absolute bottom-1.5 left-2 font-label-badge text-[11px] text-white">El Gran Chef Famosos</span>
</div>
<div class="space-y-1">
<div class="h-1 bg-surface-variant rounded-full overflow-hidden">
<div class="h-full bg-primary-container" style="width: 80%;"></div>
</div>
<div class="flex justify-between text-[11px] text-outline">
<span>20:30 - 22:00</span>
<span class="text-tertiary">Ahora</span>
</div>
</div>
</div>
<!-- Live Card 3: ESPN Premium -->
<div class="shrink-0 w-60 rounded-xl p-3 bg-surface-container-low hover:bg-surface-container card-border-gloss transition-all cursor-pointer group">
<div class="flex items-center justify-between mb-2.5">
<div class="flex items-center gap-2">
<div class="w-8 h-8 rounded-lg bg-red-950/60 flex items-center justify-center font-black text-xs text-red-500 tracking-tight border border-red-500/20">
                ESPN
              </div>
<div>
<p class="font-label-lg text-label-lg text-on-surface leading-tight">ESPN Premium</p>
<p class="text-[10px] text-outline">Canal 501 HD</p>
</div>
</div>
<div class="flex items-center gap-1 px-2 py-0.5 rounded-full bg-secondary-container/90 text-white font-label-badge text-label-badge">
<span class="w-1.5 h-1.5 rounded-full bg-white live-pulse"></span>
              EN VIVO
            </div>
</div>
<div class="relative aspect-video rounded-lg overflow-hidden mb-2 bg-surface-container-lowest">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform" data-alt="A televised live international football championship broadcast during prime time, with vivid stadium lighting illuminating a high stakes penalty kick sequence on an immaculate dark green pitch." src="https://lh3.googleusercontent.com/aida-public/AB6AXuDmQx4QP5QjTZ9_QJ_TSBePp82cc7SsaFdxw_nmy0vTzg8__GcsZJdbGAtCAG9KnVHcpYsg7UyiQOLeAWdjIy10A1EbQ3XaJn4cbT-j9kYcLz5CrLYzuS3lZ9wRQmS0ixnlw8PSZO-iHgTSFRhLp5oV0QdndDDKmJVOKpWS4g1NomDEaJmcP5whS0RL-8Mtkj4y-Au7StYBa2QoaViCiP_vzkdZunF_CF4mDFD9KyvMtK--yKfTGBfYwA"/>
<div class="absolute inset-0 bg-gradient-to-t from-background/80 via-transparent to-transparent"></div>
<span class="absolute bottom-1.5 left-2 font-label-badge text-[11px] text-white">Copa Libertadores: Octavos</span>
</div>
<div class="space-y-1">
<div class="h-1 bg-surface-variant rounded-full overflow-hidden">
<div class="h-full bg-primary-container" style="width: 35%;"></div>
</div>
<div class="flex justify-between text-[11px] text-outline">
<span>21:00 - 23:00</span>
<span class="text-tertiary">Ahora</span>
</div>
</div>
</div>
<!-- Live Card 4: Discovery Channel -->
<div class="shrink-0 w-60 rounded-xl p-3 bg-surface-container-low hover:bg-surface-container card-border-gloss transition-all cursor-pointer group">
<div class="flex items-center justify-between mb-2.5">
<div class="flex items-center gap-2">
<div class="w-8 h-8 rounded-lg bg-cyan-950/60 flex items-center justify-center font-bold text-xs text-tertiary-fixed border border-tertiary/20">
                DSC
              </div>
<div>
<p class="font-label-lg text-label-lg text-on-surface leading-tight">Discovery</p>
<p class="text-[10px] text-outline">Canal 210 HD</p>
</div>
</div>
<div class="flex items-center gap-1 px-2 py-0.5 rounded-full bg-secondary-container/90 text-white font-label-badge text-label-badge">
<span class="w-1.5 h-1.5 rounded-full bg-white live-pulse"></span>
              EN VIVO
            </div>
</div>
<div class="relative aspect-video rounded-lg overflow-hidden mb-2 bg-surface-container-lowest">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform" data-alt="A stunning underwater documentary broadcast frame capturing glowing bioluminescent sea creatures moving gracefully in deep midnight abyss waters with sharp clarity and deep marine colors." src="https://lh3.googleusercontent.com/aida-public/AB6AXuD3MRWHTzWm-YiUXghDKkywP7WHLtexgcxzuqqEoVKw_hp2aVifgSzPIhewWdmVhXmURmtGxZcDnlexvN_wNi7IUiYPtFp4KGxA80dFMJBQsMAajl-lPiz4UN_aeie74idt_9Cr1ZSm02SwPYoqaeE76kg31DoZnjXYySKK5ok3KhSx-Ov8ZqHVW9e0lGiEGIPy86grBzdOWM7nzA2a0L4PG4RxSVxI7mUqn0A6IQbuVSk0Z3ELEcRbmA"/>
<div class="absolute inset-0 bg-gradient-to-t from-background/80 via-transparent to-transparent"></div>
<span class="absolute bottom-1.5 left-2 font-label-badge text-[11px] text-white">Criaturas de las Profundidades</span>
</div>
<div class="space-y-1">
<div class="h-1 bg-surface-variant rounded-full overflow-hidden">
<div class="h-full bg-primary-container" style="width: 70%;"></div>
</div>
<div class="flex justify-between text-[11px] text-outline">
<span>20:15 - 21:45</span>
<span class="text-tertiary">Ahora</span>
</div>
</div>
</div>
</div>
</section>
<!-- Películas Más Vistas (Vertical 2:3 Posters with Glowing Numeric Ranking) -->
<section class="space-y-space-sm pb-6">
<div class="px-space-md flex items-center justify-between">
<h2 class="font-headline-sm text-headline-sm text-on-surface flex items-center gap-2">
<span>Películas Más Vistas</span>
<span class="text-xs font-bold px-2 py-0.5 rounded bg-primary-container/20 text-primary border border-primary-container/30">TOP COTAS</span>
</h2>
<a class="font-label-md text-label-md text-primary hover:underline flex items-center gap-0.5" href="#">
          Ver ranking completo <span class="material-symbols-outlined text-sm">chevron_right</span>
</a>
</div>
<div class="flex gap-4 overflow-x-auto px-space-md no-scrollbar">
<!-- Movie 1 (Rank 1) -->
<div class="shrink-0 w-36 md:w-44 group cursor-pointer">
<div class="relative aspect-[2/3] rounded-xl overflow-hidden card-border-gloss bg-surface-container shadow-lg">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="A captivating 2:3 vertical film movie poster of a dark action thriller film set in an ancient Peruvian coastal citadel at twilight, featuring an athletic female archaeologist holding a glowing artifact amidst stormy indigo clouds and cinematic lens flares." src="https://lh3.googleusercontent.com/aida-public/AB6AXuB_CBgW26S9wv9UPn1eIr9ta9UcXai18prITqzIlDWCsNb_6wogWvSbLWZJgxE_rHeK55k_r7JaZ7UxtldCLJKNRHPvzm-LOC5l3gJ8uSZ9qQjEk5lXvtHE7qkb_ZT05vEn52fne8b8_ZvFllXJ9f94lvx4Gm7MPTdvEIeQwD4fWYsgXNpoi8XAC-is24OvmD928rikoo8X_8Yr03PVsnnN9zaM8S11w5Kw65UBwxbUfLj4sAlkMFJfew"/>
<!-- Top Badges -->
<div class="absolute top-2 left-2 flex flex-col gap-1">
<span class="px-1.5 py-0.5 rounded bg-surface-container-lowest/80 backdrop-blur-md text-[9px] font-black text-secondary-container border border-secondary-container/40">
                NUEVO
              </span>
<span class="px-1.5 py-0.5 rounded bg-surface-container-lowest/80 backdrop-blur-md text-[9px] font-bold text-white border border-white/20">
                4K HDR
              </span>
</div>
<!-- Big Glowing Rank Number (1) -->
<div class="absolute -bottom-2 -left-1 font-display-hero text-6xl font-black text-transparent bg-clip-text bg-gradient-to-tr from-white via-primary to-primary-container drop-shadow-[0_4px_12px_rgba(0,102,255,0.8)] select-none">
              1
            </div>
<div class="absolute inset-x-0 bottom-0 h-16 bg-gradient-to-t from-background via-background/40 to-transparent"></div>
</div>
<div class="mt-2 pl-2">
<p class="font-label-lg text-label-lg text-on-surface truncate">El Secreto de Chan Chan</p>
<p class="font-body-sm text-body-sm text-outline">Aventura • 2024</p>
</div>
</div>
<!-- Movie 2 (Rank 2) -->
<div class="shrink-0 w-36 md:w-44 group cursor-pointer">
<div class="relative aspect-[2/3] rounded-xl overflow-hidden card-border-gloss bg-surface-container shadow-lg">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="A stylized vertical 2:3 cinematic poster for a cyber sci-fi thriller set in a futuristic Lima metropolis at midnight, glowing holographic billboards reflecting on wet asphalt with flying drone silhouettes." src="https://lh3.googleusercontent.com/aida-public/AB6AXuDFomnDDo6opW3bK6OEjQDAfU0UcMnwLe-xgrINhJ6VF7bbxs-NmiG7Tcp7n-Rg_AfUk9-OcDk6hH4fwK42OlGuCp-ofcN3BxgV8FHw1mumIHlWWu-6H_RLkQPQXd3llX4E9vZ35krgTkUHHKSLj9EFswGZJjze8XDhetKnHDyHwfylkShOd3ZSzSxrZTlEWO59HWXAxSytE0m9e2KMrg5xE4J9NPR1LNjwldbFQNMKTKusux2V0CaTVg"/>
<div class="absolute top-2 left-2 flex flex-col gap-1">
<span class="px-1.5 py-0.5 rounded bg-surface-container-lowest/80 backdrop-blur-md text-[9px] font-bold text-tertiary-fixed border border-tertiary-fixed/30">
                HD
              </span>
</div>
<div class="absolute -bottom-2 -left-1 font-display-hero text-6xl font-black text-transparent bg-clip-text bg-gradient-to-tr from-white via-primary to-primary-container drop-shadow-[0_4px_12px_rgba(0,102,255,0.8)] select-none">
              2
            </div>
<div class="absolute inset-x-0 bottom-0 h-16 bg-gradient-to-t from-background via-background/40 to-transparent"></div>
</div>
<div class="mt-2 pl-2">
<p class="font-label-lg text-label-lg text-on-surface truncate">CyberLima 2088</p>
<p class="font-body-sm text-body-sm text-outline">Ciencia Ficción • 1h 50m</p>
</div>
</div>
<!-- Movie 3 (Rank 3) -->
<div class="shrink-0 w-36 md:w-44 group cursor-pointer">
<div class="relative aspect-[2/3] rounded-xl overflow-hidden card-border-gloss bg-surface-container shadow-lg">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="A gritty vertical movie poster featuring a fast-paced urban heist film with armored muscle cars speeding through foggy coastal cliffs near the Pacific Ocean, moody cinematic lighting and warm brake light streaks." src="https://lh3.googleusercontent.com/aida-public/AB6AXuBV5uxhcoxQEpUTyb3Skrsf7zxMlh7gOJhcTwwtvMYPxrxY9QNBbi33q1Dt_06RSHgkAG2QniQj7bAtdRcIllHOYo7N6x_K_Oz5APsNMwPw1j7Ur_1lz-hW7nuYqKSAjPyNDu-_JI5WDOwL0LzU0B3FoaFoSiDJTnxrnaQBIoZtLHJdGZZBT7GyLUTNQge1B5ApjZkKIyb8E4b32imlM3nMciTtm5QiPh8UDNWBtQ2mGUvol5bmPbQWpA"/>
<div class="absolute top-2 left-2 flex flex-col gap-1">
<span class="px-1.5 py-0.5 rounded bg-surface-container-lowest/80 backdrop-blur-md text-[9px] font-bold text-white border border-white/20">
                HD
              </span>
</div>
<div class="absolute -bottom-2 -left-1 font-display-hero text-6xl font-black text-transparent bg-clip-text bg-gradient-to-tr from-white via-primary to-primary-container drop-shadow-[0_4px_12px_rgba(0,102,255,0.8)] select-none">
              3
            </div>
<div class="absolute inset-x-0 bottom-0 h-16 bg-gradient-to-t from-background via-background/40 to-transparent"></div>
</div>
<div class="mt-2 pl-2">
<p class="font-label-lg text-label-lg text-on-surface truncate">Escape de la Costa Verde</p>
<p class="font-body-sm text-body-sm text-outline">Crimen • Suspenso</p>
</div>
</div>
<!-- Movie 4 (Rank 4) -->
<div class="shrink-0 w-36 md:w-44 group cursor-pointer">
<div class="relative aspect-[2/3] rounded-xl overflow-hidden card-border-gloss bg-surface-container shadow-lg">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="A warm heartfelt family animation film poster depicting magical Andean mythical creatures guiding two cheerful Peruvian children through floating rainbow clouds over picturesque terraced mountains." src="https://lh3.googleusercontent.com/aida-public/AB6AXuCU1pDLmE0x9EJsFCkWK6leTg09oBei4UwWl2VXaDjEPqRZwfRvERLwUZ_KHEF1pMaEPkgmuYYtprZwzR8PvsmP5d64EaJOYOjYE2xQY4vA1ckqSVf6hfugf27WJAQ5p8l-kmVJMXh3Pwds39fhK4qBSBSLGyVzz7SWPcmoXFnxK372QQMLpEMdLjmR-EV6p9YDpjZobV63qV8RRZBtVD16iPhosj0U_WfrC08dxaW6oFXprAws1DcArw"/>
<div class="absolute top-2 left-2 flex flex-col gap-1">
<span class="px-1.5 py-0.5 rounded bg-surface-container-lowest/80 backdrop-blur-md text-[9px] font-black text-secondary-container border border-secondary-container/40">
                NUEVO
              </span>
</div>
<div class="absolute -bottom-2 -left-1 font-display-hero text-6xl font-black text-transparent bg-clip-text bg-gradient-to-tr from-white via-primary to-primary-container drop-shadow-[0_4px_12px_rgba(0,102,255,0.8)] select-none">
              4
            </div>
<div class="absolute inset-x-0 bottom-0 h-16 bg-gradient-to-t from-background via-background/40 to-transparent"></div>
</div>
<div class="mt-2 pl-2">
<p class="font-label-lg text-label-lg text-on-surface truncate">El Cóndor de Oro</p>
<p class="font-body-sm text-body-sm text-outline">Animación • Familiar</p>
</div>
</div>
<!-- Movie 5 (Rank 5) -->
<div class="shrink-0 w-36 md:w-44 group cursor-pointer">
<div class="relative aspect-[2/3] rounded-xl overflow-hidden card-border-gloss bg-surface-container shadow-lg">
<img class="w-full h-full object-cover group-hover:scale-105 transition-transform duration-300" data-alt="A chilling psychological horror poster of a solitary historic colonial mansion in Arequipa shrouded in midnight mist with an eerie warm candle glow shining from a second floor attic window." src="https://lh3.googleusercontent.com/aida-public/AB6AXuDwcJCm-CsykAXHeuTRwq_cr1_G9hoe7wDF1j5dkBKyK6QEFuH3eR7GjugWTtOvie8jUumP7VjttAirSTYdFoBWQ-XMpi9GkKxgoYqYPfCKxZPHDS3j_F3LQqpPpqw_kqDUZ5wxZ22yxz78rn-_M0xQAYYtM7D_QzdVOWZBSxuu5BLWn3QuP8GjSjP4ka5HFaQmNePQf1aQor8pdn7IhUw1BKkewOlt__sQsQTpToBnfd_VW5HGz10aDw"/>
<div class="absolute -bottom-2 -left-1 font-display-hero text-6xl font-black text-transparent bg-clip-text bg-gradient-to-tr from-white via-primary to-primary-container drop-shadow-[0_4px_12px_rgba(0,102,255,0.8)] select-none">
              5
            </div>
<div class="absolute inset-x-0 bottom-0 h-16 bg-gradient-to-t from-background via-background/40 to-transparent"></div>
</div>
<div class="mt-2 pl-2">
<p class="font-label-lg text-label-lg text-on-surface truncate">La Casona de Sillar</p>
<p class="font-body-sm text-body-sm text-outline">Terror • 1h 42m</p>
</div>
</div>
</div>
</section>
</main>
<!-- Mobile Bottom Navigation Bar (Executing JSON Specifications Verbatim) -->
<!-- style_bg_color: bg-surface-container-lowest/85 dark:bg-surface-container-lowest/85 backdrop-blur-2xl -->
<!-- style_shell_layout: fixed bottom-0 left-0 w-full z-50 flex justify-around items-center px-space-sm pt-space-xs pb-space-sm border-t border-outline-variant/20 -->
<nav class="fixed bottom-0 left-0 w-full z-50 flex justify-around items-center px-space-sm pt-space-xs pb-space-sm bg-surface-container-lowest/85 dark:bg-surface-container-lowest/85 backdrop-blur-2xl shadow-xl border-t border-outline-variant/20">
<!-- Item 1: Inicio (Active State Intent Lock - JSON Exact Match) -->
<!-- style_active_navigation: flex flex-col items-center justify-center text-secondary-container dark:text-secondary-container gap-0.5 py-1 transition-colors -->
<a aria-label="Inicio" class="flex flex-col items-center justify-center text-secondary-container dark:text-secondary-container gap-0.5 py-1 transition-colors active:scale-90 transition-transform duration-150 ease-out group" href="#">
<div class="relative">
<span class="material-symbols-outlined text-2xl" data-weight="fill" style="font-variation-settings: 'FILL' 1;">home</span>
<!-- Ambient glow dot beneath active tab -->
<span class="absolute -bottom-1 left-1/2 -translate-x-1/2 w-1.5 h-1.5 rounded-full bg-secondary-container shadow-[0_0_8px_#fe6500]"></span>
</div>
<span class="font-label-badge text-label-badge font-bold">Inicio</span>
</a>
<!-- Item 2: En Vivo (Inactive State) -->
<!-- style_inactive_navigation: flex flex-col items-center justify-center text-outline dark:text-outline hover:text-on-surface-variant dark:hover:text-on-surface-variant gap-0.5 py-1 transition-colors -->
<a aria-label="En Vivo" class="flex flex-col items-center justify-center text-outline dark:text-outline hover:text-on-surface-variant dark:hover:text-on-surface-variant hover:text-primary dark:hover:text-primary gap-0.5 py-1 transition-colors active:scale-90 transition-transform duration-150 ease-out" href="#">
<span class="material-symbols-outlined text-2xl">sensors</span>
<span class="font-label-badge text-label-badge font-bold">En Vivo</span>
</a>
<!-- Item 3: Explorar (Inactive State) -->
<a aria-label="Explorar" class="flex flex-col items-center justify-center text-outline dark:text-outline hover:text-on-surface-variant dark:hover:text-on-surface-variant hover:text-primary dark:hover:text-primary gap-0.5 py-1 transition-colors active:scale-90 transition-transform duration-150 ease-out" href="#">
<span class="material-symbols-outlined text-2xl">search</span>
<span class="font-label-badge text-label-badge font-bold">Explorar</span>
</a>
<!-- Item 4: Descargas (Inactive State) -->
<a aria-label="Descargas" class="flex flex-col items-center justify-center text-outline dark:text-outline hover:text-on-surface-variant dark:hover:text-on-surface-variant hover:text-primary dark:hover:text-primary gap-0.5 py-1 transition-colors active:scale-90 transition-transform duration-150 ease-out" href="#">
<span class="material-symbols-outlined text-2xl">download_for_offline</span>
<span class="font-label-badge text-label-badge font-bold">Descargas</span>
</a>
<!-- Item 5: Mi Cuenta (Inactive State) -->
<a aria-label="Mi Cuenta" class="flex flex-col items-center justify-center text-outline dark:text-outline hover:text-on-surface-variant dark:hover:text-on-surface-variant hover:text-primary dark:hover:text-primary gap-0.5 py-1 transition-colors active:scale-90 transition-transform duration-150 ease-out" href="#">
<span class="material-symbols-outlined text-2xl">person</span>
<span class="font-label-badge text-label-badge font-bold">Mi Cuenta</span>
</a>
</nav>
</body></html>