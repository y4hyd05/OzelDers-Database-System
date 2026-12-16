"""Ogrenci paneli: randevularim (iptal, yorum, materyal, sikayet) ve paketlerim."""
import streamlit as st

from common import done, effective_now, nav, now_param, table, tl, when, STATUS_TR
from db import DbError, query, run, scalar
from ui import go, page_head


def render(user_id: int, name: str):
    page_head("Öğrenci Paneli", f"Merhaba {name.split()[0]}")
    page = nav(["🗂️ Randevularım", "📦 Paketlerim"], key="menu_student")
    if page.endswith("Randevularım"):
        my_appointments_tab(user_id)
    else:
        packages_tab(user_id)
    st.divider()
    if st.button("🔍 Yeni ders bul", type="primary"):
        go("search")


# ---------------------------------------------------------------- paketler
def packages_tab(user_id: int):
    st.subheader("Paketlerim")
    mine = query(
        """SELECT pt.Title, u.FirstName + N' ' + u.LastName AS InstructorName,
                  sp.RemainingLessons, sp.TotalLessons, sp.PricePaid, sp.UnitPrice, sp.ExpiresAt
           FROM dbo.StudentPackages sp
           JOIN dbo.PackageTemplates pt ON pt.PackageTemplateId = sp.PackageTemplateId
           JOIN dbo.Users u ON u.UserId = pt.InstructorId
           WHERE sp.StudentId = ? ORDER BY sp.PurchasedAt DESC""",
        (user_id,),
    )
    table(mine, {"Title": "Paket", "InstructorName": "Eğitmen", "RemainingLessons": "Kalan ders",
                 "TotalLessons": "Toplam", "PricePaid": "Ödenen", "UnitPrice": "Ders başı", "ExpiresAt": "Son kullanma"})

    st.subheader("Satıştaki paketler")
    catalog = query("SELECT * FROM dbo.vw_PackageCatalog ORDER BY SubjectTitle")
    for p in catalog.itertuples():
        with st.container(border=True):
            c1, c2, c3 = st.columns([3, 2, 1])
            c1.markdown(f"**{p.Title}**  \n{p.InstructorName} · {p.SubjectTitle}")
            c1.caption(f"{p.LessonCount} ders · {p.ValidDays} gün geçerli · %{p.DiscountRate * 100:.0f} indirim")
            c2.markdown(f"~~{tl(p.ListPrice)}~~  \n### {tl(p.PackagePrice)}")
            if c3.button("Satın al", key=f"buy_{p.PackageTemplateId}"):
                try:
                    run("EXEC dbo.sp_PurchasePackage @StudentId = ?, @PackageTemplateId = ?, @Now = ?",
                        (user_id, p.PackageTemplateId, now_param()))
                    done(f"'{p.Title}' satın alındı.")
                except DbError as e:
                    st.error(f"❌ {e}")


# ---------------------------------------------------------------- randevularim
def my_appointments_tab(user_id: int):
    now = effective_now()
    df = query("SELECT * FROM dbo.vw_AppointmentDetails WHERE StudentId = ? ORDER BY StartTime DESC", (user_id,))
    table(df, {"AppointmentId": "#", "StartTime": "Tarih", "InstructorName": "Eğitmen", "SubjectTitle": "Ders",
               "Status": "Durum", "PaymentSource": "Ödeme", "GrossAmount": "Tutar", "RefundAmount": "İade",
               "PaymentStatus": "Ödeme durumu", "Rating": "Puanım"})
    if df.empty:
        return

    labels = {r.AppointmentId: f"#{r.AppointmentId} · {when(r.StartTime)} · {r.InstructorName} · {STATUS_TR[r.Status]}"
              for r in df.itertuples()}
    appt_id = st.selectbox("İşlem yapılacak randevu", list(labels), format_func=labels.get)
    appt = df.set_index("AppointmentId").loc[appt_id]

    col1, col2 = st.columns(2)

    # --- Iptal (iade on izlemesiyle)
    with col1:
        if appt.Status == "Confirmed" and appt.StartTime > now:
            rate = scalar("SELECT dbo.fn_StudentRefundRate(?, ?)", (appt.StartTime, now))
            hours = (appt.StartTime - now).total_seconds() / 3600
            st.markdown(f"**İptal et** · derse {hours:.1f} saat var")
            st.write(f"İade oranı: **%{rate * 100:.0f}** → {tl(appt.GrossAmount * rate)}")
            if appt.PaymentSource == "Paket":
                st.caption("Tam iadede ders hakkı pakete geri yüklenir; kısmi iadede hak kullanılmış sayılır.")
            if st.button("İptal et", type="primary"):
                try:
                    r = run("EXEC dbo.sp_CancelAppointment @AppointmentId = ?, @UserId = ?, @Now = ?",
                            (int(appt_id), user_id, now_param()))
                    extra = " Ders hakkı geri yüklendi." if r["CreditRestored"] else ""
                    done(f"Randevu iptal edildi. İade: {tl(r['RefundAmount'])} (%{r['RefundRate'] * 100:.0f}).{extra}")
                except DbError as e:
                    st.error(f"❌ {e}")

        # --- Yorum
        elif appt.Status == "Completed" and (appt.Rating is None or appt.Rating != appt.Rating):
            with st.form("review"):
                st.markdown("**Dersi değerlendir**")
                rating = st.slider("Puan", 1, 5, 5)
                comment = st.text_area("Yorum")
                if st.form_submit_button("Gönder"):
                    try:
                        run("EXEC dbo.sp_AddReview ?, ?, ?, ?, ?",
                            (int(appt_id), user_id, rating, comment or None, now_param()))
                        done("Yorumun kaydedildi, eğitmenin puanı güncellendi.")
                    except DbError as e:
                        st.error(f"❌ {e}")

    # --- Materyaller + sikayet
    with col2:
        materials = query(
            "SELECT MaterialType, Title, Url FROM dbo.LessonMaterials WHERE AppointmentId = ? ORDER BY UploadedAt",
            (int(appt_id),),
        )
        st.markdown("**📎 Ders materyalleri**")
        if materials.empty:
            st.caption("Bu derse materyal yüklenmemiş.")
        for m in materials.itertuples():
            st.markdown(f"- `{m.MaterialType}` [{m.Title}]({m.Url})")

        with st.expander("⚠️ Şikayet bildir"):
            text = st.text_area("Açıklama", key="complaint_text")
            if st.button("Gönder", key="complaint_send"):
                try:
                    run("EXEC dbo.sp_OpenComplaint ?, ?, ?, ?", (int(appt_id), user_id, text, now_param()))
                    done("Şikayetin admin'e iletildi.")
                except DbError as e:
                    st.error(f"❌ {e}")
