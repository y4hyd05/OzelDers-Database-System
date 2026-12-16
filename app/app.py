"""Ozel Ders Rezervasyon Sistemi - Streamlit arayuzu.

Calistirma:  streamlit run app/app.py

Akis: Tema secimi (DUNE / DOOMSDAY) -> site (ana sayfa, arama, profil)
      -> giris (ogrenci / egitmen / admin) -> rol paneli.
"""
import streamlit as st

import panel_admin
import panel_instructor
import panel_student
import site_auth
import site_home
import site_profile
import site_search
import theme
from db import DbError
from ui import footer, html, navbar, user

st.set_page_config(page_title="ETT · Özel Ders Rezervasyon Sistemi", page_icon="🎓", layout="wide",
                   initial_sidebar_state="collapsed")

st.session_state.setdefault("theme", None)
st.session_state.setdefault("page", "home")


def theme_gate():
    """Giris ekrani: kullanici hangi arayuzu kullanacagini secer."""
    st.markdown(f"<style>{theme.FONTS} :root, .stApp {{ {theme.VARS['doomsday']} }} {theme.BASE_CSS} {theme.GATE_CSS}</style>",
                unsafe_allow_html=True)
    theme.set_turkish()
    html("""<div class="gate-title">E T T</div>
            <div class="gate-sub">Rezervasyon sistemine hangi evrenden girmek istersin?</div>""")
    cols = st.columns(2, gap="large")
    for col, key, name_cls in ((cols[0], "dune", "nm-dune"), (cols[1], "doomsday", "nm-doom")):
        t = theme.THEMES[key]
        dots = "".join(f'<span style="background:{c}"></span>' for c in t["palette"])
        with col:
            html(f"""<div class="gate-card">{theme.hero_art(key, uid='g' + key)}
                     <div class="inner"><div class="{name_cls}">{t['name']}</div><div class="ds">{t['gate_desc']}</div>
                     <div class="gate-dots">{dots}</div></div></div>""")
            if st.button(f"{t['name']} arayüzüyle gir →", key=f"gate_{key}", type="primary", width="stretch"):
                st.session_state["theme"] = key
                st.rerun()
    html("""<div class="gate-note">Her iki arayüz de koyu moddadır ve aynı veritabanını kullanır.
            Temayı sonradan üst menüdeki 🎨 butonuyla değiştirebilirsin.</div>""")


def main():
    if not st.session_state["theme"]:
        theme_gate()
        return

    theme.apply(st.session_state["theme"])
    navbar()
    if "flash" in st.session_state:
        st.success(st.session_state.pop("flash"))

    page = st.session_state["page"]
    u = user()
    if page == "panel" and not u:
        page = "login"

    if page == "home":
        site_home.render()
    elif page == "search":
        site_search.render()
    elif page == "profile":
        site_profile.render()
    elif page == "login":
        site_auth.render_login()
    elif page == "register":
        site_auth.render_register()
    elif page == "panel":
        {"Ogrenci": panel_student, "Egitmen": panel_instructor, "Admin": panel_admin}[u["UserRole"]].render(
            u["UserId"], u["FullName"])
    footer()


try:
    main()
except DbError as e:
    st.error(f"Veritabanına bağlanılamadı: {e}")
