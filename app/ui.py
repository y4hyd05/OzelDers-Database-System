"""Sayfa iskeleti: yonlendirme, ust menu, alt bilgi ve tekrar eden HTML parcalari."""
import datetime as dt
from html import escape

import streamlit as st

from common import tl
from theme import THEMES

MODE_TR = {"Online": "💻 Online", "YuzYuze": "🏠 Yüz yüze", "Ikisi": "💻 Online · 🏠 Yüz yüze"}
ROLE_TR = {"Ogrenci": "Öğrenci", "Egitmen": "Eğitmen", "Admin": "Admin"}
CATEGORY_ICON = {"Matematik": "➗", "Fen Bilimleri": "⚗️", "Yazılım": "💻", "Yabancı Dil": "🌍",
                 "Müzik": "🎸", "Eğitim Koçluğu": "🧭"}


def txt(value) -> str:
    """NULL (None / NaN) degerleri bos metne cevirir."""
    if value is None or (isinstance(value, float) and value != value):
        return ""
    return str(value)


def html(markup: str):
    """HTML parcasini cizer. Satirlar birlestirilir: Markdown, girintili satirlari
    kod blogu sanmasin diye."""
    st.markdown(" ".join(line.strip() for line in markup.splitlines()), unsafe_allow_html=True)


def go(page: str, **state):
    """Sayfa degistir (ornegin go('profile', profile_id=3))."""
    st.session_state["page"] = page
    st.session_state.update(state)
    st.rerun()


def user():
    return st.session_state.get("user")


def theme_text(key: str, **kw) -> str:
    return THEMES[st.session_state["theme"]][key].format(**kw)


def initials(name: str) -> str:
    parts = name.split()
    return (parts[0][0] + (parts[-1][0] if len(parts) > 1 else "")).upper()


# ------------------------------------------------------------------ ust menu
def navbar():
    t = THEMES[st.session_state["theme"]]
    u = user()
    cols = st.columns([3, 1.2, 1.2, 0.62, 0.62, 1.2, 1.2], vertical_alignment="center")
    with cols[0]:
        html(f"""<div class="od-brand"><div class="logo">{'◆' if st.session_state['theme'] == 'dune' else '⬢'}</div>
                 <div><div class="name">E<b>T</b>T</div><div class="sub">{t['name']} · {t['brand_sub']}</div></div></div>""")
    if cols[1].button("Ana Sayfa", key="nav_home"):
        go("home")
    if cols[2].button("Eğitmen Bul", key="nav_search"):
        go("search")
    with cols[3]:
        demo_clock()
    if cols[4].button("🎨", key="nav_theme", help="Tema değiştir"):
        st.session_state["theme"] = None
        st.rerun()
    if u:
        if cols[5].button(f"👤 {u['FirstName']}", key="nav_panel", help=f"{ROLE_TR[u['UserRole']]} paneli"):
            go("panel")
        if cols[6].button("Çıkış", key="nav_logout"):
            for k in ("user", "return_to"):
                st.session_state.pop(k, None)
            go("home")
    else:
        if cols[5].button("Giriş Yap", key="nav_login"):
            go("login")
        if cols[6].button("Üye Ol", key="nav_register", type="primary"):
            go("register")


def demo_clock():
    """Demo saati: zamana bagli kurallari (iptal kademeleri, ders tamamlama)
    sunumda beklemeden gostermek icin sistemin 'simdiki zamanini' degistirir."""
    active = st.session_state.get("sim_now") is not None
    with st.popover("⏱" + (" ●" if active else ""), help="Demo saati: zamanı simüle et"):
        on = st.toggle("Zamanı simüle et", value=active, key="sim_on")
        if on:
            base = st.session_state.get("sim_now") or dt.datetime.now().replace(minute=0, second=0, microsecond=0)
            day = st.date_input("Tarih", base.date(), format="DD.MM.YYYY", key="sim_day")
            time = st.time_input("Saat", base.time(), step=900, key="sim_time")
            st.session_state["sim_now"] = dt.datetime.combine(day, time)
            st.caption(f"Tüm işlemler **{st.session_state['sim_now']:%d.%m.%Y %H:%M}** anında yapılmış sayılır.")
        else:
            st.session_state["sim_now"] = None
            st.caption("Gerçek saat kullanılıyor.")


# ------------------------------------------------------------------ parcalar
def section(kicker: str, title: str, text: str = ""):
    html(f"""<div class="od-section"><div class="kicker">{kicker}</div><h2>{title}</h2>
             {f'<p>{text}</p>' if text else ''}</div>""")


def page_head(kicker: str, title: str):
    html(f"""<div class="od-pagehead"><div class="kicker">{kicker}</div><h1>{title}</h1></div>""")


def teacher_card(row, key: str, compact: bool = False):
    """Egitmen karti + 'Profili Gor' butonu. row: vw_InstructorDirectory satiri."""
    location = " / ".join(x for x in (txt(row.City), txt(row.District)) if x) or "Online"
    subjects = "".join(f'<span class="od-chip">{escape(s.strip())}</span>' for s in txt(row.Subjects).split(",")[:4] if s)
    rating = (f'★ {row.RatingAvg:.1f} <span>· {row.TotalReviews} yorum</span>' if row.TotalReviews
              else '<span>Henüz yorum yok</span>')
    with st.container(key=f"card_{key}"):
        html(f"""<div class="{'od-compact' if compact else ''}">
<div class="od-teacher"><div class="od-avatar">{initials(row.InstructorName)}</div>
<div><div class="nm">{escape(row.DisplayName)}</div><div class="hl">{escape(txt(row.Headline))}</div></div></div>
<div class="od-meta"><span>📍 {escape(location)}</span>{'' if compact else f'<span>{MODE_TR.get(row.LessonMode, "")}</span>'}</div>
{'' if compact else f'<div class="od-chips">{subjects}</div>'}
<div class="od-pricebar"><div class="od-price">{tl(row.HourlyRate, 0)} <small>/ saat</small></div>
<div class="od-rating">{rating}</div></div></div>""")
        if st.button("Profili Gör →", key=f"btn_{key}", width="stretch"):
            go("profile", profile_id=int(row.InstructorId))


def footer():
    html(f"""
<div class="od-footer"><div class="cols">
<div><div class="od-brand"><div class="logo">{'◆' if st.session_state['theme'] == 'dune' else '⬢'}</div>
<div><div class="name">E<b>T</b>T</div><div class="sub">Özel Ders Rezervasyon Sistemi</div></div></div>
<p style="margin-top:12px">Öğrenciyle eğitmeni buluşturan, ödemeyi ders bitene kadar güvende tutan özel ders platformu.</p></div>
<div><h5>Öğrenciler</h5>Eğitmen bul<br>Ders paketleri<br>İptal &amp; iade</div>
<div><h5>Eğitmenler</h5>Eğitmen ol<br>Takvim yönetimi<br>Cüzdan</div>
<div><h5>Proje</h5>Veritabanı Yönetim Sistemleri<br>SQL Server · T-SQL<br>Python · Streamlit</div>
</div>
<div class="legal">Bu tema, sinema filmlerinden esinlenmiş bir hayran tasarımıdır; filmlere ait resmi logo, afiş veya
görsel kullanılmamıştır. Tüm eğitmen ve öğrenci kayıtları örnek veridir.</div></div>""")
