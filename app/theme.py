"""Iki koyu tema: DUNE (col / baharat) ve DOOMSDAY (yesil enerji / metal).

Filmlerden ESINLENILMIS hayran tasarimidir: resmi logo, afis veya karakter
gorseli kullanilmaz. Tum gorseller burada elle cizilmis SVG'lerdir.
"""
import streamlit as st

THEMES = {
    "dune": {
        "name": "DUNE",
        "brand": "ETT",
        "brand_sub": "Ara · Seç · Öğren",
        "badge": "Alanında uzman {n} eğitmen",
        "title": "Bilginin çölünde <em>rotanı</em> bul",
        "subtitle": "En iyi eğitmenlerden <b>online</b> veya <b>yüz yüze</b> ders al. Ödemen ders bitene kadar güvende bekler.",
        "search_label": "Keşfet",
        "cta_title": "Bilgini paylaş, kervanını büyüt",
        "cta_text": "Eğitmen profilini oluştur, takvimini aç, kazancın her dersten sonra cüzdanına aksın.",
        "gate_desc": "Kum tepeleri, baharat turuncusu ve çöl güneşi. Sıcak, sakin, epik.",
        "palette": ["#E07A2F", "#E8B96A", "#241A10", "#F3E6D0"],
    },
    "doomsday": {
        "name": "DOOMSDAY",
        "brand": "ETT",
        "brand_sub": "Takımını kur",
        "badge": "{n} kahraman eğitmen göreve hazır",
        "title": "Sınav günü yaklaşıyor. <em>Takımını</em> şimdi kur.",
        "subtitle": "En güçlü eğitmenlerden <b>online</b> veya <b>yüz yüze</b> ders al. Ödemen görev tamamlanana kadar kalkanda bekler.",
        "search_label": "Ara",
        "cta_title": "Kahramanlar eğitmenlerle başlar",
        "cta_text": "Eğitmen profilini oluştur, takvimini aç, her tamamlanan görevden sonra kazancın cüzdanına geçsin.",
        "gate_desc": "Yeşil enerji portalı, metal zırh ve kıyamet kırmızısı. Karanlık, sert, sinematik.",
        "palette": ["#2FD07A", "#D9B44A", "#141A24", "#E23B3B"],
    },
}

FONTS = ("@import url('https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800"
         "&family=Cinzel:wght@500;700;800&family=Bebas+Neue&display=swap');")

VARS = {
    "dune": """
        --bg:#1d1510; --bg-grad: radial-gradient(1200px 640px at 50% -10%, #4a2e18 0%, #2a1e15 45%, #1d1510 100%);
        --surface: rgba(52,39,28,.92); --surface2:#3d2e21; --border:#665038;
        --text:#f7ecdc; --muted:#cbb294; --accent:#ec8a3c; --accent2:#efc684; --danger:#d9542c;
        --accent-grad: linear-gradient(135deg,#e8913f 0%,#c95f1f 100%); --on-accent:#1a0f06;
        --accent-soft: rgba(224,122,47,.14); --glow: rgba(224,122,47,.35); --glow-soft: rgba(224,122,47,.15);
        --font-head:'Cinzel', Georgia, serif; --head-spacing:.08em; --head-transform:uppercase;
        --radius:4px; --radius-lg:6px;
    """,
    "doomsday": """
        --bg:#141a23; --bg-grad: radial-gradient(1000px 520px at 50% -8%, #17402b 0%, transparent 62%),
                                radial-gradient(900px 520px at 50% 110%, #3a1a20 0%, transparent 60%), #141a23;
        --surface: rgba(32,41,54,.94); --surface2:#2a3545; --border:#41536d;
        --text:#f0f4f9; --muted:#b0bccc; --accent:#3ddc88; --accent2:#e3c15c; --danger:#e94b4b;
        --accent-grad: linear-gradient(135deg,#36e086 0%,#1a9e57 100%); --on-accent:#03140a;
        --accent-soft: rgba(47,208,122,.12); --glow: rgba(47,208,122,.35); --glow-soft: rgba(47,208,122,.14);
        --font-head:'Bebas Neue', Impact, sans-serif; --head-spacing:.05em; --head-transform:none;
        --radius:10px; --radius-lg:14px;
    """,
}

BASE_CSS = """
html, body, .stApp, .stMarkdown, button, input, textarea { font-family: 'Inter', system-ui, sans-serif; }
.stApp { background: var(--bg-grad); color: var(--text); }
header[data-testid="stHeader"], [data-testid="stSidebar"], [data-testid="stSidebarCollapsedControl"],
#MainMenu, footer, [data-testid="stToolbar"], [data-testid="stDecoration"], [data-testid="stStatusWidget"] { display:none !important; }
.block-container { max-width: 1180px; padding-top: 1rem; padding-bottom: 0; }
h1, h2, h3, h4 { font-family: var(--font-head) !important; letter-spacing: var(--head-spacing); text-transform: var(--head-transform); color: var(--text) !important; }
p, li, label, .stMarkdown { color: var(--text); }
a { color: var(--accent) !important; }
hr { border-color: var(--border) !important; }

/* Butonlar */
.stButton > button, .stFormSubmitButton > button, [data-testid="stPopover"] button {
  border-radius: var(--radius); border: 1px solid var(--border); background: var(--surface2);
  color: var(--text); font-weight: 600; transition: all .15s ease; }
.stButton > button:hover, .stFormSubmitButton > button:hover, [data-testid="stPopover"] button:hover {
  border-color: var(--accent); color: var(--accent); background: var(--accent-soft); }
[data-testid="stBaseButton-primary"], [data-testid="stBaseButton-primaryFormSubmit"] {
  background: var(--accent-grad) !important; color: var(--on-accent) !important; border: none !important;
  box-shadow: 0 0 22px var(--glow); text-transform: uppercase; letter-spacing: .06em; }
[data-testid="stBaseButton-primary"]:hover, [data-testid="stBaseButton-primaryFormSubmit"]:hover { filter: brightness(1.12); }
[data-testid="stBaseButton-primary"] p, [data-testid="stBaseButton-primaryFormSubmit"] p { color: var(--on-accent) !important; font-weight: 700; }
[class*="st-key-nav_"] button, [data-testid="stPopover"] button { white-space: nowrap; padding-left: 10px; padding-right: 10px; }
[class*="st-key-nav_"] button p { font-size: 14px; white-space: nowrap; }
iframe[height="0"] { display:none; }
[data-testid="stHeaderActionElements"], .stMarkdown h1 a, .stMarkdown h2 a, .stMarkdown h3 a { display:none !important; }
[data-testid="stBaseButton-tertiary"] { color: var(--muted) !important; }
[data-testid="stBaseButton-tertiary"]:hover { color: var(--accent) !important; }

/* Form alanlari */
[data-baseweb="select"] > div, [data-baseweb="input"], [data-baseweb="input"] > div, [data-baseweb="textarea"],
[data-baseweb="base-input"], .stNumberInput input, .stDateInput input, .stTimeInput input {
  background: var(--surface2) !important; border-color: var(--border) !important; color: var(--text) !important; }
[data-baseweb="select"] > div:focus-within, [data-baseweb="input"]:focus-within { border-color: var(--accent) !important; }
[data-baseweb="popover"] ul, [data-baseweb="menu"] { background: var(--surface2) !important; }
[data-testid="stForm"] { border: 1px solid var(--border); border-radius: var(--radius-lg); background: var(--surface); }

/* Sekmeler, segment kontrol, radyo, toggle */
.stTabs [data-baseweb="tab-list"] { gap: 4px; border-bottom: 1px solid var(--border); }
.stTabs [data-baseweb="tab"] { color: var(--muted); font-weight: 600; }
.stTabs [aria-selected="true"] { color: var(--accent) !important; }
.stTabs [data-baseweb="tab-highlight"] { background: var(--accent) !important; }
[data-testid="stBaseButton-segmented_controlActive"] { background: var(--accent-soft) !important; color: var(--accent) !important; border-color: var(--accent) !important; }
[data-testid="stBaseButton-segmented_control"] { background: var(--surface2) !important; color: var(--muted) !important; border-color: var(--border) !important; }
[role="radiogroup"] [data-checked="true"] > div:first-child, [data-baseweb="checkbox"] [data-checked="true"] { background: var(--accent) !important; border-color: var(--accent) !important; }
[data-testid="stSlider"] [role="slider"] { background: var(--accent) !important; }

/* Kart / panel kutulari: st.container(key="card_...") */
[class*="st-key-card"], [class*="st-key-panel"] { background: var(--surface); border: 1px solid var(--border);
  border-radius: var(--radius-lg); padding: 18px 18px 14px; transition: border-color .2s, transform .2s, box-shadow .2s; }
[class*="st-key-card"]:hover { border-color: var(--accent); transform: translateY(-3px); box-shadow: 0 14px 36px var(--glow-soft); }
[class*="st-key-search"] { background: var(--surface); border: 1px solid var(--accent); border-radius: var(--radius-lg);
  padding: 20px; box-shadow: 0 0 40px var(--glow-soft); margin-top: -70px; position: relative; z-index: 3; }

[data-testid="stMetric"] { background: var(--surface); border: 1px solid var(--border); border-radius: var(--radius); padding: 12px 16px; }
[data-testid="stMetricValue"] { color: var(--accent2) !important; font-family: var(--font-head); }
[data-testid="stMetricLabel"] p { color: var(--muted) !important; }
[data-testid="stExpander"] details { background: var(--surface); border: 1px solid var(--border) !important; border-radius: var(--radius); }
[data-testid="stExpander"] summary:hover { color: var(--accent); }
[data-testid="stDataFrame"] { border: 1px solid var(--border); border-radius: var(--radius); }
[data-testid="stAlert"] { border-radius: var(--radius); }
[data-testid="stCaptionContainer"] { color: var(--muted) !important; }

/* ---------- Ozel HTML bilesenleri ---------- */
.od-brand { display:flex; align-items:center; gap:12px; }
.od-brand .logo { width:42px; height:42px; border-radius: var(--radius); display:grid; place-items:center;
  background: var(--accent-grad); color: var(--on-accent); font-family: var(--font-head); font-size:22px; font-weight:800; box-shadow: 0 0 18px var(--glow); }
.od-brand .name { font-family: var(--font-head); font-size: 32px; letter-spacing: .22em; font-weight: 800; color: var(--text); line-height:1; }
.od-brand .name b { color: var(--accent); }
.od-brand .sub { font-size: 11px; color: var(--muted); letter-spacing: .18em; text-transform: uppercase; margin-top:4px; }

.od-hero { position:relative; border-radius: var(--radius-lg); overflow:hidden; min-height: 400px; border:1px solid var(--border); margin-top:6px; }
.od-hero svg.art { position:absolute; inset:0; width:100%; height:100%; }
.od-hero .content { position:relative; z-index:2; padding: 56px 48px 100px; max-width: 640px; }
.od-badge { display:inline-flex; align-items:center; gap:8px; padding:6px 14px; border-radius: 999px;
  border:1px solid var(--accent); background: var(--accent-soft); color: var(--accent2); font-size:12px; letter-spacing:.14em; text-transform:uppercase; font-weight:700; }
.od-title { font-family: var(--font-head); font-size: 48px; line-height:1.08; margin: 18px 0 12px; color: var(--text);
  letter-spacing: var(--head-spacing); text-transform: var(--head-transform); text-shadow: 0 2px 24px rgba(0,0,0,.6); }
.od-title em { font-style: normal; color: var(--accent); text-shadow: 0 0 26px var(--glow); }
.od-sub { color: var(--text); opacity:.85; font-size: 17px; line-height:1.55; }
.od-sub b { color: var(--accent2); }

.od-section { margin: 46px 0 14px; }
.od-section .kicker { color: var(--accent); font-size:12px; letter-spacing:.2em; text-transform:uppercase; font-weight:700; }
.od-section h2 { margin: 4px 0 0; font-size: 34px; }
.od-section p { color: var(--muted); margin-top:6px; }

.od-cat { text-align:center; padding: 6px 0 2px; }
.od-cat .icon { font-size: 30px; }
.od-cat .label { font-weight:700; margin-top:6px; color: var(--text); }
.od-cat .count { color: var(--muted); font-size: 12px; }

.od-teacher { display:flex; gap:14px; align-items:flex-start; }
.od-avatar { flex: 0 0 auto; width:58px; height:58px; border-radius: var(--radius-lg); display:grid; place-items:center;
  font-family: var(--font-head); font-size: 22px; font-weight:800; color: var(--on-accent); background: var(--accent-grad); box-shadow: 0 0 16px var(--glow-soft); }
.od-avatar.lg { width:96px; height:96px; font-size: 38px; }
.od-teacher .nm { font-weight:800; font-size:17px; color: var(--text); }
.od-teacher .hl { color: var(--muted); font-size: 13px; margin-top:2px; line-height:1.35; }
.od-meta { display:flex; flex-wrap:wrap; gap:6px 12px; color: var(--muted); font-size: 12.5px; margin-top: 10px; }
.od-chips { display:flex; flex-wrap:wrap; gap:6px; margin-top: 10px; }
.od-chip { font-size: 11.5px; padding: 3px 9px; border-radius: 999px; border:1px solid var(--border); color: var(--accent2); background: var(--surface2); }
.od-chip.mode { color: var(--accent); border-color: var(--accent); background: var(--accent-soft); }
.od-pricebar { display:flex; flex-wrap:wrap; gap:4px 10px; justify-content:space-between; align-items:flex-end; margin-top: 14px; padding-top: 12px; border-top: 1px dashed var(--border); }
.od-price { font-family: var(--font-head); font-size: 24px; color: var(--accent2); letter-spacing:.02em; }
.od-price small { font-family: 'Inter'; font-size: 12px; color: var(--muted); letter-spacing:0; }
.od-rating { color: var(--accent2); font-weight:700; font-size: 14px; }
.od-rating span { color: var(--muted); font-weight:500; }

.od-step .num { font-family: var(--font-head); font-size: 44px; color: var(--accent); line-height:1; text-shadow: 0 0 20px var(--glow); }
.od-step .t { font-weight:800; font-size: 17px; margin: 8px 0 6px; color: var(--text); }
.od-step .d { color: var(--muted); font-size: 14px; line-height: 1.5; }

.od-quote .q { font-size: 15px; line-height:1.55; color: var(--text); min-height: 70px; }
.od-quote .q::before { content: "\\201C"; font-family: var(--font-head); color: var(--accent); font-size: 40px; line-height: 0; vertical-align: -14px; margin-right: 4px; }
.od-quote .who { margin-top: 12px; font-weight:700; color: var(--accent2); font-size: 13px; }
.od-quote .who span { color: var(--muted); font-weight:500; }

.od-stats { display:grid; grid-template-columns: repeat(4,1fr); gap: 14px; margin-top: 30px; }
.od-stat { background: var(--surface); border:1px solid var(--border); border-radius: var(--radius-lg); padding: 18px; text-align:center; }
.od-stat .v { font-family: var(--font-head); font-size: 36px; color: var(--accent); line-height:1; }
.od-stat .l { color: var(--muted); font-size: 12px; letter-spacing:.14em; text-transform: uppercase; margin-top:6px; }

.od-cta { position:relative; overflow:hidden; border-radius: var(--radius-lg); border:1px solid var(--accent);
  padding: 34px 36px; background: linear-gradient(120deg, var(--accent-soft), transparent 70%), var(--surface); margin-top: 10px; }
.od-cta h3 { margin:0 0 8px; font-size: 30px; }
.od-cta p { color: var(--muted); margin:0; }

.od-footer { margin-top: 60px; padding: 34px 6px 26px; border-top: 1px solid var(--border); color: var(--muted); font-size: 13px; }
.od-footer .cols { display:grid; grid-template-columns: 2fr 1fr 1fr 1fr; gap: 24px; }
.od-footer h5 { color: var(--text); font-family: var(--font-head); letter-spacing: var(--head-spacing); margin: 0 0 10px; font-size: 15px; }
.od-footer .legal { margin-top: 26px; font-size: 11.5px; opacity: .8; }

.od-pagehead { padding: 26px 0 8px; }
.od-pagehead .kicker { color: var(--accent); font-size:12px; letter-spacing:.2em; text-transform:uppercase; font-weight:700; }
.od-pagehead h1 { margin: 4px 0 0; font-size: 40px; }
.od-simbadge { display:inline-block; font-size:11px; padding:3px 9px; border-radius:999px; background: var(--danger); color:#fff; font-weight:700; letter-spacing:.06em; }

/* ---------- Duzen / simetri ---------- */
/* Hero: icerik ortada */
.od-hero .content { margin: 0 auto; text-align: center; max-width: 800px; padding: 62px 32px 112px; }
.od-sub { max-width: 620px; margin: 0 auto; }
/* Bolum basliklari ortada */
.od-section, .od-pagehead { text-align: center; }
.od-section p { max-width: 640px; margin-left: auto; margin-right: auto; }
/* Ust menu: tum butonlar sutununu doldurur, ayni yukseklikte */
[class*="st-key-nav_"] button, [data-testid="stPopover"] > div > button, [data-testid="stPopover"] button { width: 100%; min-height: 40px; }
/* Esit kart yukseklikleri */
.od-teacher .nm { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.od-teacher .hl { height: 2.7em; overflow: hidden; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; }
.od-meta { flex-direction: column; gap: 3px; white-space: nowrap; overflow: hidden; height: 40px; }
.od-meta span { overflow: hidden; text-overflow: ellipsis; }
.od-pagehead .od-meta, .od-teacher .od-meta { height: auto; flex-direction: row; flex-wrap: wrap; gap: 6px 12px; }
.od-chips { height: 25px; overflow: hidden; }
.od-compact .od-pricebar { flex-direction: column; align-items: flex-start; }
.od-cat .label { white-space: nowrap; overflow: hidden; text-overflow: ellipsis; font-size: 14px; }
.od-quote .q { height: 4.65em; overflow: hidden; display: -webkit-box; -webkit-line-clamp: 3; -webkit-box-orient: vertical; }
.od-step { text-align: center; }
.od-step .d { min-height: 4.5em; }
.od-cta { text-align: center; padding: 38px 36px 30px; }
.od-cta p { max-width: 620px; margin: 0 auto; }
/* Segment kontrol (kategori secici) ortada */
[data-testid="stButtonGroup"] { justify-content: center; display: flex; }

@keyframes od-spin { to { transform: rotate(360deg); } }
@keyframes od-pulse { 0%,100% { opacity:.55 } 50% { opacity:1 } }
.od-spin { transform-box: fill-box; transform-origin: center; animation: od-spin 60s linear infinite; }
.od-spin.rev { animation-duration: 90s; animation-direction: reverse; }
.od-pulse { animation: od-pulse 4s ease-in-out infinite; }
"""


def hero_art(theme: str, uid: str = "h") -> str:
    """Tema hero gorseli (SVG, elle cizilmis, ortaya gore simetrik).
    uid: ayni sayfada iki SVG varsa id'ler cakismasin diye onek."""
    if theme == "dune":
        return f"""
<svg class="art" viewBox="0 0 1200 420" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="{uid}sky" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#2a170b"/><stop offset=".55" stop-color="#5a2d12"/><stop offset="1" stop-color="#c46a2a"/></linearGradient>
<radialGradient id="{uid}sun" cx=".5" cy=".5" r=".5">
<stop offset="0" stop-color="#ffdca6"/><stop offset=".55" stop-color="#f2a95b"/><stop offset="1" stop-color="#f2a95b" stop-opacity="0"/></radialGradient>
<linearGradient id="{uid}d1" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#c98a4b"/><stop offset="1" stop-color="#6b3f1d"/></linearGradient>
<linearGradient id="{uid}d2" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9c6331"/><stop offset="1" stop-color="#432712"/></linearGradient>
<linearGradient id="{uid}d3" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#5e3819"/><stop offset="1" stop-color="#241509"/></linearGradient>
<radialGradient id="{uid}fade" cx=".5" cy=".42" r=".62"><stop offset="0" stop-color="#1d1510" stop-opacity=".62"/><stop offset="1" stop-color="#1d1510" stop-opacity=".05"/></radialGradient>
</defs>
<rect width="1200" height="420" fill="url(#{uid}sky)"/>
<g fill="#f7ecdc" class="od-pulse"><circle cx="160" cy="60" r="1.2"/><circle cx="1040" cy="60" r="1.2"/><circle cx="330" cy="36" r="1"/><circle cx="870" cy="36" r="1"/><circle cx="480" cy="80" r="1.1"/><circle cx="720" cy="80" r="1.1"/></g>
<circle cx="150" cy="110" r="18" fill="#efdcbc" opacity=".75"/><circle cx="1050" cy="110" r="18" fill="#efdcbc" opacity=".75"/>
<circle cx="600" cy="320" r="250" fill="url(#{uid}sun)" opacity=".55"/>
<circle cx="600" cy="320" r="135" fill="#f8bd6e"/>
<path d="M0 300 C 200 250 400 262 600 292 C 800 262 1000 250 1200 300 L1200 420 L0 420Z" fill="url(#{uid}d1)"/>
<path d="M0 340 C 200 306 400 318 600 344 C 800 318 1000 306 1200 340 L1200 420 L0 420Z" fill="url(#{uid}d2)"/>
<path d="M0 380 C 250 352 450 362 600 378 C 750 362 950 352 1200 380 L1200 420 L0 420Z" fill="url(#{uid}d3)"/>
<rect width="1200" height="420" fill="url(#{uid}fade)"/>
</svg>"""
    return f"""
<svg class="art" viewBox="0 0 1200 420" preserveAspectRatio="xMidYMid slice" xmlns="http://www.w3.org/2000/svg">
<defs>
<pattern id="{uid}hex" width="56" height="48" patternUnits="userSpaceOnUse">
<path d="M14 0 L42 0 L56 24 L42 48 L14 48 L0 24 Z" fill="none" stroke="#2c5a43" stroke-width="1"/></pattern>
<radialGradient id="{uid}core" cx=".5" cy=".5" r=".5">
<stop offset="0" stop-color="#c8ffe0"/><stop offset=".25" stop-color="#3ddc88"/><stop offset=".7" stop-color="#1a7a49" stop-opacity=".5"/><stop offset="1" stop-color="#141a23" stop-opacity="0"/></radialGradient>
<radialGradient id="{uid}red" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#e94b4b" stop-opacity=".4"/><stop offset="1" stop-color="#e94b4b" stop-opacity="0"/></radialGradient>
<radialGradient id="{uid}fade" cx=".5" cy=".45" r=".6"><stop offset="0" stop-color="#141a23" stop-opacity=".72"/><stop offset="1" stop-color="#141a23" stop-opacity=".1"/></radialGradient>
</defs>
<rect width="1200" height="420" fill="#18202b"/>
<rect width="1200" height="420" fill="url(#{uid}hex)" opacity=".8"/>
<circle cx="80" cy="420" r="240" fill="url(#{uid}red)"/><circle cx="1120" cy="420" r="240" fill="url(#{uid}red)"/>
<circle cx="600" cy="210" r="300" fill="url(#{uid}core)" class="od-pulse"/>
<g fill="none" stroke="#3ddc88">
<circle class="od-spin" cx="600" cy="210" r="190" stroke-opacity=".55" stroke-width="2" stroke-dasharray="4 10"/>
<circle class="od-spin rev" cx="600" cy="210" r="235" stroke-opacity=".35" stroke-width="1.5" stroke-dasharray="60 18 8 18"/>
<circle class="od-spin" cx="600" cy="210" r="285" stroke-opacity=".2" stroke-width="1" stroke-dasharray="2 6"/>
</g>
<polyline points="0,60 70,100 50,130 140,170 120,190 190,230" fill="none" stroke="#e94b4b" stroke-width="2" stroke-opacity=".7"/>
<polyline points="1200,60 1130,100 1150,130 1060,170 1080,190 1010,230" fill="none" stroke="#e94b4b" stroke-width="2" stroke-opacity=".7"/>
<g fill="#f0f4f9" class="od-pulse"><circle cx="300" cy="60" r="1.2"/><circle cx="900" cy="60" r="1.2"/><circle cx="240" cy="330" r="1"/><circle cx="960" cy="330" r="1"/></g>
<rect width="1200" height="420" fill="url(#{uid}fade)"/>
</svg>"""


def apply(theme: str):
    """Secili temanin CSS degiskenlerini ve ortak stilleri sayfaya ekler."""
    st.markdown(f"<style>{FONTS} :root, .stApp {{ {VARS[theme]} }} {BASE_CSS}</style>", unsafe_allow_html=True)
    set_turkish()


def set_turkish():
    """Sayfanin dilini 'tr' yapar. CSS text-transform: uppercase dile gore calisir;
    'en' iken 'Bilgi' -> 'BILGI' olur, 'tr' iken dogru sekilde 'BİLGİ' olur."""
    import streamlit.components.v1 as components
    components.html("<script>window.parent.document.documentElement.setAttribute('lang','tr');</script>", height=0)


GATE_CSS = """
.stApp { background: radial-gradient(900px 500px at 20% 0%, #4a2a14 0%, transparent 60%),
                     radial-gradient(900px 500px at 85% 100%, #17402b 0%, transparent 60%), #17181d; }
.gate-title { text-align:center; font-family:'Bebas Neue', Impact, sans-serif; font-size: 58px; letter-spacing:.08em; color:#eee; margin: 30px 0 0; }
.gate-sub { text-align:center; color:#9aa0aa; margin-bottom: 26px; }
.gate-card { position:relative; height: 300px; border-radius: 14px; overflow:hidden; border:1px solid #333; }
.gate-card svg.art { position:absolute; inset:0; width:100%; height:100%; }
.gate-card .inner { position:absolute; left:0; right:0; bottom:0; padding: 22px 24px; background: linear-gradient(0deg, rgba(0,0,0,.85), transparent); }
.gate-card .nm-dune { font-family:'Cinzel', serif; font-size: 40px; letter-spacing:.3em; color:#f3e6d0; }
.gate-card .nm-doom { font-family:'Bebas Neue', Impact, sans-serif; font-size: 50px; letter-spacing:.12em; color:#e7edf5; }
.gate-card .ds { color:#c9c9c9; font-size: 14px; margin-top: 4px; }
.gate-dots { display:flex; gap:8px; margin-top: 10px; }
.gate-dots span { width:18px; height:18px; border-radius: 50%; border:1px solid rgba(255,255,255,.25); }
.gate-note { text-align:center; color:#6c7380; font-size: 12px; margin-top: 30px; }
.st-key-gate_dune button { background: linear-gradient(135deg,#e8913f,#c95f1f) !important; box-shadow: 0 0 22px rgba(224,122,47,.4) !important; }
.st-key-gate_dune button p { color:#1a0f06 !important; }
.gate-card:hover { border-color:#777; }
"""
