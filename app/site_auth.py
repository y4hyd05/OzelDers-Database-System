"""Giris (ogrenci / egitmen / admin) ve uye ol ekranlari.
Sifre kontrolu veritabaninda yapilir: sp_Login, salt + SHA2-256."""
import streamlit as st

from db import DbError, query, run
from ui import go, page_head

LOGIN_TABS = [("Ogrenci", "🎓 Üye (Öğrenci) Girişi"), ("Egitmen", "👩‍🏫 Eğitmen Girişi"), ("Admin", "🛡️ Admin Girişi")]
DEMO = {
    "Ogrenci": ["ali.demir@ozelders.test", "ayse.celik@ozelders.test", "burak.sahin@ozelders.test"],
    "Egitmen": ["elif.yilmaz@ozelders.test", "mert.kaya@ozelders.test", "can.ozturk@ozelders.test"],
    "Admin": ["admin@ozelders.test"],
}


def finish_login(user: dict):
    st.session_state["user"] = user
    target = st.session_state.pop("return_to", None)
    if target and user["UserRole"] == "Ogrenci":
        go(target[0], profile_id=target[1])
    go("panel")


def render_login():
    _, mid, _ = st.columns([1, 1.6, 1])
    with mid:
        page_head("Hoş geldin", "Giriş Yap")
        preferred = st.session_state.pop("login_role", None)
        order = sorted(LOGIN_TABS, key=lambda t: t[0] != preferred) if preferred else LOGIN_TABS
        tabs = st.tabs([label for _, label in order])
        for tab, (role, label) in zip(tabs, order):
            with tab, st.form(f"login_{role}"):
                email = st.text_input("E-posta", key=f"em_{role}", placeholder="ornek@ozelders.test")
                password = st.text_input("Şifre", type="password", key=f"pw_{role}")
                if st.form_submit_button("Giriş Yap", type="primary", width="stretch"):
                    try:
                        user = run("EXEC dbo.sp_Login @Email = ?, @Password = ?, @UserRole = ?", (email.strip(), password, role))
                        finish_login(user)
                    except DbError as e:
                        st.error(f"❌ {e}")
        c1, c2 = st.columns(2, vertical_alignment="center")
        c1.caption("Hesabın yok mu?")
        if c2.button("Üye Ol →", width="stretch"):
            go("register")
        with st.expander("🔑 Demo hesapları (sunum için)"):
            st.markdown("Tüm demo hesaplarının şifresi: `Demo1234!`")
            for role, label in LOGIN_TABS:
                st.markdown(f"**{label.split(' ', 1)[1]}:** " + ", ".join(f"`{e}`" for e in DEMO[role]))


def render_register():
    _, mid, _ = st.columns([1, 2.2, 1])
    with mid:
        page_head("Aramıza katıl", "Üye Ol")
        preferred = st.session_state.pop("register_role", None)
        roles = ["Ogrenci", "Egitmen"]
        role = st.segmented_control("Hesap türü", roles, default=preferred or "Ogrenci", key="reg_role",
                                    format_func={"Ogrenci": "🎓 Öğrenci", "Egitmen": "👩‍🏫 Eğitmen"}.get) or "Ogrenci"
        subjects = query("SELECT SubjectId, Title FROM dbo.Subjects ORDER BY Title")
        subject_names = dict(zip(subjects.SubjectId.astype(int), subjects.Title))

        with st.form("register"):
            c1, c2 = st.columns(2)
            first = c1.text_input("Ad")
            last = c2.text_input("Soyad")
            email = c1.text_input("E-posta")
            phone = c2.text_input("Telefon")
            pw1 = c1.text_input("Şifre", type="password", help="En az 6 karakter")
            pw2 = c2.text_input("Şifre (tekrar)", type="password")
            extra = {}
            if role == "Egitmen":
                st.markdown("##### Eğitmen profili")
                extra["Headline"] = st.text_input("Profil başlığı", placeholder="Ör. 10 Yıllık Deneyimli Kimya Öğretmeni")
                e1, e2, e3 = st.columns(3)
                extra["City"] = e1.text_input("Şehir")
                extra["District"] = e2.text_input("İlçe")
                extra["LessonMode"] = e3.selectbox("Ders şekli", ["Ikisi", "Online", "YuzYuze"],
                                                   format_func={"Ikisi": "Online + Yüz yüze", "Online": "Sadece online",
                                                                "YuzYuze": "Sadece yüz yüze"}.get)
                r1, r2 = st.columns(2)
                extra["HourlyRate"] = r1.number_input("Saatlik ücret (TL)", min_value=100, max_value=10000, value=600, step=50)
                extra["ExperienceYears"] = r2.number_input("Deneyim (yıl)", min_value=0, max_value=60, value=1)
                extra["Bio"] = st.text_area("Hakkında")
                chosen = st.multiselect("Verdiğin dersler", list(subject_names), format_func=subject_names.get)
            if st.form_submit_button("Hesap oluştur", type="primary", width="stretch"):
                if pw1 != pw2:
                    st.error("❌ Şifreler eşleşmiyor.")
                    return
                try:
                    new = run(
                        """DECLARE @id INT;
                           EXEC dbo.sp_RegisterUser @FirstName = ?, @LastName = ?, @Email = ?, @Phone = ?, @UserRole = ?,
                                @Password = ?, @HourlyRate = ?, @Bio = ?, @Headline = ?, @City = ?, @District = ?,
                                @LessonMode = ?, @ExperienceYears = ?, @UserId = @id OUTPUT;
                           SELECT @id AS UserId;""",
                        (first.strip(), last.strip(), email.strip(), phone or None, role, pw1,
                         extra.get("HourlyRate"), extra.get("Bio") or None, extra.get("Headline") or None,
                         extra.get("City") or None, extra.get("District") or None, extra.get("LessonMode", "Ikisi"),
                         extra.get("ExperienceYears")))
                    if role == "Egitmen":
                        for sid in chosen:
                            run("EXEC dbo.sp_AddInstructorSubject ?, ?", (new["UserId"], sid))
                    user = run("EXEC dbo.sp_Login @Email = ?, @Password = ?, @UserRole = ?", (email.strip(), pw1, role))
                    st.session_state["flash"] = "Hesabın oluşturuldu, hoş geldin!"
                    finish_login(user)
                except DbError as e:
                    st.error(f"❌ {e}")
        if st.button("Zaten üye misin? Giriş yap", type="tertiary"):
            go("login")
