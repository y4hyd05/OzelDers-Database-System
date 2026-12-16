"""Egitmen profil sayfasi: bilgiler, dersler, paketler, yorumlar ve rezervasyon kutusu."""
import datetime as dt
from html import escape

import streamlit as st

from common import DAYS_TR, done, effective_now, now_param, tl, when
from db import DbError, query, run
from ui import MODE_TR, go, html, initials, txt, user


def render():
    iid = st.session_state.get("profile_id")
    prof = query("SELECT * FROM dbo.vw_InstructorDirectory WHERE InstructorId = ?", (iid,))
    if prof.empty:
        st.warning("Eğitmen bulunamadı.")
        return
    p = prof.iloc[0]

    if st.button("← Aramaya dön", type="tertiary"):
        go("search")

    left, right = st.columns([1.7, 1], gap="large")
    with left:
        location = " / ".join(x for x in (txt(p.City), txt(p.District)) if x) or "Online"
        with st.container(key="panel_profile_head"):
            html(f"""<div class="od-teacher"><div class="od-avatar lg">{initials(p.InstructorName)}</div>
<div><div class="nm" style="font-size:26px">{escape(p.DisplayName)}</div><div class="hl" style="font-size:15px">{escape(txt(p.Headline))}</div>
<div class="od-meta"><span>📍 {escape(location)}</span><span>{MODE_TR.get(p.LessonMode, '')}</span>
<span>🎓 {p.ExperienceYears or '-'} yıl deneyim</span></div>
<div class="od-pricebar" style="border:none;padding-top:4px"><div class="od-price">{tl(p.HourlyRate, 0)} <small>/ saat</small></div>
<div class="od-rating">★ {p.RatingAvg:.2f} <span>· {p.TotalReviews} yorum</span></div></div></div></div>""")

        t_about, t_subjects, t_packages, t_reviews = st.tabs(["Hakkında", "Dersler & Ücretler", "Paketler", "Yorumlar"])
        with t_about:
            st.write(txt(p.Bio) or "Eğitmen henüz biyografi eklememiş.")
        with t_subjects:
            subjects = query(
                """SELECT s.Title, s.Category, s.Description FROM dbo.InstructorSubjects x
                   JOIN dbo.Subjects s ON s.SubjectId = x.SubjectId WHERE x.InstructorId = ? ORDER BY s.Title""", (iid,))
            for s in subjects.itertuples():
                html(f"""<div style="padding:10px 0;border-bottom:1px solid var(--border)"><b>{escape(s.Title)}</b>
                         <span class="od-chip" style="margin-left:8px">{escape(s.Category)}</span>
                         <div style="color:var(--muted);font-size:13px;margin-top:4px">{escape(txt(s.Description))}</div></div>""")
            st.caption(f"Tüm derslerde saatlik ücret {tl(p.HourlyRate)}. 90 dakikalık slotlarda ücret süreyle orantılıdır.")
        with t_packages:
            packages_tab(iid)
        with t_reviews:
            reviews = query(
                """SELECT StudentName, SubjectTitle, Rating, ReviewComment, StartTime FROM dbo.vw_AppointmentDetails
                   WHERE InstructorId = ? AND Rating IS NOT NULL ORDER BY StartTime DESC""", (iid,))
            if reviews.empty:
                st.info("Henüz yorum yok.")
            for r in reviews.itertuples():
                name = r.StudentName.split()[0] + " " + r.StudentName.split()[-1][0] + "."
                html(f"""<div class="od-quote" style="padding:12px 0;border-bottom:1px solid var(--border)">
                         <div class="od-rating">{'★' * r.Rating}{'☆' * (5 - r.Rating)}</div>
                         <div class="q" style="min-height:0">{escape(txt(r.ReviewComment) or '(Yorum yazılmamış)')}</div>
                         <div class="who">{escape(name)} <span>· {escape(r.SubjectTitle)} · {r.StartTime:%d.%m.%Y}</span></div></div>""")

    with right:
        booking_box(iid, p)


def packages_tab(iid: int):
    pk = query("SELECT * FROM dbo.vw_PackageCatalog WHERE InstructorId = ?", (iid,))
    if pk.empty:
        st.info("Bu eğitmenin paketi yok.")
        return
    u = user()
    for row in pk.itertuples():
        c1, c2 = st.columns([3, 1.2], vertical_alignment="center")
        html_txt = (f"<b>{escape(row.Title)}</b><br><span style='color:var(--muted);font-size:13px'>{row.LessonCount} ders · "
                    f"%{row.DiscountRate * 100:.0f} indirim · {row.ValidDays} gün geçerli</span><br>"
                    f"<s style='color:var(--muted)'>{tl(row.ListPrice, 0)}</s> <span class='od-price'>{tl(row.PackagePrice, 0)}</span>")
        with c1:
            html(html_txt)
        if c2.button("Satın al", key=f"buy_{row.PackageTemplateId}", width="stretch"):
            if not u or u["UserRole"] != "Ogrenci":
                st.session_state["return_to"] = ("profile", iid)
                go("login", login_role="Ogrenci")
            try:
                run("EXEC dbo.sp_PurchasePackage @StudentId = ?, @PackageTemplateId = ?, @Now = ?",
                    (u["UserId"], row.PackageTemplateId, now_param()))
                done(f"'{row.Title}' satın alındı. Paket kredini rezervasyonda kullanabilirsin.")
            except DbError as e:
                st.error(f"❌ {e}")


def booking_box(iid: int, p):
    now = effective_now()
    u = user()
    with st.container(key="search_booking"):
        st.markdown("#### 📅 Ders rezervasyonu")
        subjects = query(
            """SELECT s.SubjectId, s.Title FROM dbo.InstructorSubjects x JOIN dbo.Subjects s ON s.SubjectId = x.SubjectId
               WHERE x.InstructorId = ? ORDER BY s.Title""", (iid,))
        names = dict(zip(subjects.SubjectId.astype(int), subjects.Title))
        subject_id = st.selectbox("Ders", list(names), format_func=names.get, key=f"bk_subj_{iid}")

        slots = query(
            """SELECT SlotId, StartTime, DurationMin, Price FROM dbo.vw_OpenSlots
               WHERE InstructorId = ? AND StartTime > ? ORDER BY StartTime""", (iid, now))
        if slots.empty:
            st.warning("Eğitmenin boş saati yok.")
            return
        slots["Day"] = slots.StartTime.dt.date
        days = sorted(slots.Day.unique())[:10]
        day = st.selectbox("Gün", days, format_func=lambda d: f"{d:%d.%m.%Y} {DAYS_TR[d.weekday()]}", key=f"bk_day_{iid}")
        day_slots = slots[slots.Day == day]
        labels = {int(r.SlotId): f"{r.StartTime:%H:%M} · {r.DurationMin} dk" for r in day_slots.itertuples()}
        slot_id = st.radio("Saat", list(labels), format_func=labels.get, horizontal=True, key=f"bk_slot_{iid}_{day}")
        slot = day_slots.set_index("SlotId").loc[slot_id]

        pay = {None: f"💳 Kart ile öde · {tl(slot.Price)}"}
        if u and u["UserRole"] == "Ogrenci":
            pk = query(
                """SELECT sp.StudentPackageId, pt.Title, sp.RemainingLessons FROM dbo.StudentPackages sp
                   JOIN dbo.PackageTemplates pt ON pt.PackageTemplateId = sp.PackageTemplateId
                   WHERE sp.StudentId = ? AND pt.InstructorId = ? AND pt.SubjectId = ?
                     AND sp.RemainingLessons > 0 AND sp.ExpiresAt > ?""", (u["UserId"], iid, subject_id, now))
            for r in pk.itertuples():
                pay[int(r.StudentPackageId)] = f"📦 {r.Title} · kalan {r.RemainingLessons} ders"
        package_id = st.radio("Ödeme", list(pay), format_func=pay.get, key=f"bk_pay_{iid}")
        st.caption("🔒 Ödemen ders tamamlanana kadar platform havuzunda (escrow) güvende bekler.")

        if not u or u["UserRole"] != "Ogrenci":
            st.info("Rezervasyon için öğrenci girişi yapmalısın.")
            if st.button("Öğrenci girişi yap", type="primary", width="stretch"):
                st.session_state["return_to"] = ("profile", iid)
                go("login", login_role="Ogrenci")
            return

        if st.button("Rezervasyonu onayla", type="primary", width="stretch"):
            try:
                r = run(
                    """DECLARE @id INT;
                       EXEC dbo.sp_BookAppointment @StudentId = ?, @SlotId = ?, @SubjectId = ?,
                            @StudentPackageId = ?, @Now = ?, @AppointmentId = @id OUTPUT;
                       SELECT @id AS AppointmentId;""",
                    (u["UserId"], slot_id, subject_id, package_id, now_param()))
                done(f"Randevu #{r['AppointmentId']} oluşturuldu: {when(slot.StartTime)} · {p.DisplayName}. "
                     "Panelinden takip edebilirsin.")
            except DbError as e:
                st.error(f"❌ {e}")
