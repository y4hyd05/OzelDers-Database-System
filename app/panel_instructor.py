"""Egitmen ekrani: takvim (slot acma), dersler, materyal, cuzdan."""
import datetime as dt

import streamlit as st

from common import done, effective_now, nav, now_param, table, tl, when
from db import DbError, query, run
from ui import go, page_head


def render(user_id: int, name: str):
    info = query("SELECT * FROM dbo.vw_InstructorEarnings WHERE InstructorId = ?", (user_id,)).iloc[0]
    page_head("Eğitmen Paneli", name)
    c1, c2, c3, c4 = st.columns(4)
    c1.metric("Cüzdan", tl(info.WalletBalance, 0))
    c2.metric("Havuzda bekleyen", tl(info.PendingInEscrow, 0))
    c3.metric("Puan", f"⭐ {info.RatingAvg:.2f}")
    c4.metric("Tamamlanan ders", int(info.CompletedLessons))

    page = nav(["📚 Derslerim", "🗓️ Takvimim", "🪪 Profilim", "💬 Yorumlar", "🏷️ Branşlarım"], key="menu_instructor")
    if page.endswith("Derslerim"):
        lessons_tab(user_id)
    elif page.endswith("Takvimim"):
        calendar_tab(user_id)
    elif page.endswith("Profilim"):
        profile_tab(user_id)
    elif page.endswith("Yorumlar"):
        reviews_tab(user_id)
    else:
        subjects_tab(user_id)


# ---------------------------------------------------------------- dersler
def lessons_tab(user_id: int):
    now = effective_now()
    df = query("SELECT * FROM dbo.vw_AppointmentDetails WHERE InstructorId = ? ORDER BY StartTime DESC", (user_id,))
    table(df, {"AppointmentId": "#", "StartTime": "Tarih", "StudentName": "Öğrenci", "SubjectTitle": "Ders",
               "Status": "Durum", "PaymentSource": "Ödeme", "GrossAmount": "Brüt", "CommissionAmount": "Komisyon",
               "InstructorNet": "Net", "PaymentStatus": "Ödeme durumu"})
    active = df[df.Status == "Confirmed"]
    if active.empty:
        return

    st.subheader("Ders işlemleri")
    labels = {r.AppointmentId: f"#{r.AppointmentId} · {when(r.StartTime)} · {r.StudentName} · {r.SubjectTitle}"
              for r in active.itertuples()}
    appt_id = st.selectbox("Aktif randevu", list(labels), format_func=labels.get)
    appt = active.set_index("AppointmentId").loc[appt_id]
    params = (int(appt_id), user_id, now_param())

    c1, c2, c3 = st.columns(3)
    with c1:
        st.markdown("**Dersi tamamla**")
        st.caption(f"Net {tl(appt.InstructorNet)} cüzdanına geçer. Ders bitince yapılabilir.")
        if st.button("✅ Tamamlandı", disabled=now < appt.EndTime):
            try:
                run("EXEC dbo.sp_CompleteAppointment ?, ?, ?", params)
                done(f"Ders tamamlandı, {tl(appt.InstructorNet)} cüzdanına aktarıldı.")
            except DbError as e:
                st.error(f"❌ {e}")
    with c2:
        st.markdown("**Devamsızlık bildir**")
        st.caption("Öğrenci gelmediyse ücret iade edilmez, cüzdanına geçer.")
        if st.button("🚫 Öğrenci gelmedi", disabled=now < appt.StartTime):
            try:
                run("EXEC dbo.sp_ReportNoShow ?, ?, ?", params)
                done("Devamsızlık kaydedildi, ücret cüzdanına aktarıldı.")
            except DbError as e:
                st.error(f"❌ {e}")
    with c3:
        st.markdown("**Dersi iptal et**")
        st.caption("Öğrenciye %100 iade yapılır, slot tekrar açılır.")
        if st.button("✖️ İptal et", disabled=now >= appt.StartTime):
            try:
                run("EXEC dbo.sp_CancelAppointment ?, ?, ?", params)
                done("Ders iptal edildi, öğrenciye tam iade yapıldı.")
            except DbError as e:
                st.error(f"❌ {e}")

    with st.form("material", clear_on_submit=True):
        st.markdown("**📎 Materyal / ödev yükle**")
        m1, m2 = st.columns([1, 3])
        kind = m1.selectbox("Tür", ["PDF", "Link", "Odev"])
        title = m2.text_input("Başlık")
        url = st.text_input("Dosya yolu veya link")
        if st.form_submit_button("Yükle"):
            try:
                run("EXEC dbo.sp_AddMaterial ?, ?, ?, ?, ?, ?", (int(appt_id), user_id, kind, title, url, now_param()))
                done("Materyal eklendi.")
            except DbError as e:
                st.error(f"❌ {e}")


# ---------------------------------------------------------------- takvim
def calendar_tab(user_id: int):
    now = effective_now()
    with st.form("slot", clear_on_submit=False):
        st.markdown("**Yeni müsaitlik slotu aç**")
        c1, c2, c3 = st.columns(3)
        day = c1.date_input("Tarih", (now + dt.timedelta(days=1)).date(), format="DD.MM.YYYY")
        time = c2.time_input("Başlangıç", dt.time(10, 0), step=1800)
        duration = c3.selectbox("Süre (dk)", [60, 90, 120, 30, 150, 180])
        if st.form_submit_button("Slot aç"):
            start = dt.datetime.combine(day, time)
            try:
                run("EXEC dbo.sp_OpenSlot ?, ?, ?, ?", (user_id, start, duration, now_param()))
                done(f"Slot açıldı: {when(start)}")
            except DbError as e:
                st.error(f"❌ {e}")

    slots = query(
        """SELECT sl.SlotId, sl.StartTime, DATEDIFF(MINUTE, sl.StartTime, sl.EndTime) AS DurationMin,
                  CASE WHEN sl.IsBooked = 1 THEN N'Dolu' ELSE N'Boş' END AS State
           FROM dbo.AvailabilitySlots sl
           WHERE sl.InstructorId = ? AND sl.StartTime > ? ORDER BY sl.StartTime""",
        (user_id, now),
    )
    st.markdown(f"**Gelecek slotlar** ({len(slots)} adet, {int((slots.State == 'Dolu').sum())} dolu)")
    table(slots, {"SlotId": "#", "StartTime": "Başlangıç", "DurationMin": "Süre (dk)", "State": "Durum"})


# ---------------------------------------------------------------- yorumlar, branslar
def reviews_tab(user_id: int):
    df = query(
        """SELECT StartTime, StudentName, SubjectTitle, Rating, ReviewComment
           FROM dbo.vw_AppointmentDetails WHERE InstructorId = ? AND Rating IS NOT NULL ORDER BY StartTime DESC""",
        (user_id,),
    )
    table(df, {"StartTime": "Ders tarihi", "StudentName": "Öğrenci", "SubjectTitle": "Ders",
               "Rating": "Puan", "ReviewComment": "Yorum"})


def subjects_tab(user_id: int):
    mine = query(
        """SELECT s.Title, s.Category, dbo.fn_GetCommissionRate(isub.InstructorId, isub.SubjectId) AS Rate
           FROM dbo.InstructorSubjects isub JOIN dbo.Subjects s ON s.SubjectId = isub.SubjectId
           WHERE isub.InstructorId = ?""",
        (user_id,),
    )
    mine["Rate"] = mine["Rate"].map(lambda r: f"%{float(r) * 100:.0f}")
    table(mine, {"Title": "Ders", "Category": "Kategori", "Rate": "Platform komisyonu"})

    others = query(
        """SELECT SubjectId, Title FROM dbo.Subjects
           WHERE SubjectId NOT IN (SELECT SubjectId FROM dbo.InstructorSubjects WHERE InstructorId = ?)""",
        (user_id,),
    )
    if not others.empty:
        names = dict(zip(others.SubjectId, others.Title))
        c1, c2 = st.columns([3, 1])
        subject_id = c1.selectbox("Yeni branş ekle", list(names), format_func=names.get)
        if c2.button("Ekle"):
            try:
                run("EXEC dbo.sp_AddInstructorSubject ?, ?", (user_id, subject_id))
                done(f"'{names[subject_id]}' branşlarına eklendi.")
            except DbError as e:
                st.error(f"❌ {e}")


# ---------------------------------------------------------------- profil
def profile_tab(user_id: int):
    p = query("SELECT * FROM dbo.Instructors WHERE InstructorId = ?", (user_id,)).iloc[0]
    modes = ["Ikisi", "Online", "YuzYuze"]
    with st.form("profile"):
        headline = st.text_input("Profil başlığı", p.Headline or "")
        c1, c2, c3 = st.columns(3)
        city = c1.text_input("Şehir", p.City or "")
        district = c2.text_input("İlçe", p.District or "")
        mode = c3.selectbox("Ders şekli", modes, index=modes.index(p.LessonMode),
                            format_func={"Ikisi": "Online + Yüz yüze", "Online": "Sadece online", "YuzYuze": "Sadece yüz yüze"}.get)
        r1, r2 = st.columns(2)
        rate = r1.number_input("Saatlik ücret (TL)", min_value=100.0, max_value=10000.0, value=float(p.HourlyRate), step=50.0)
        years = r2.number_input("Deneyim (yıl)", min_value=0, max_value=60, value=int(p.ExperienceYears or 0))
        bio = st.text_area("Hakkında", p.Bio or "", height=140)
        st.caption("Ücret değişikliği sadece yeni rezervasyonları etkiler; mevcut ödemeler değişmez.")
        if st.form_submit_button("Kaydet", type="primary"):
            try:
                run("EXEC dbo.sp_UpdateInstructorProfile ?, ?, ?, ?, ?, ?, ?, ?",
                    (user_id, headline or None, bio or None, city or None, district or None, mode, years, rate))
                done("Profilin güncellendi.")
            except DbError as e:
                st.error(f"❌ {e}")
    if st.button("👁️ Profilimi sitede gör"):
        go("profile", profile_id=user_id)
