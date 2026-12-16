"""Admin ekrani: ciro / komisyon raporlari, randevular, sikayetler, kullanicilar."""
import streamlit as st

from common import done, nav, now_param, table, tl, STATUS_TR
from db import DbError, query, run
from ui import page_head


def render(user_id: int, name: str):
    page_head("Admin Paneli", "Yönetim")
    page = nav(["💰 Finans", "📋 Randevular", "⚠️ Şikayetler", "👥 Kullanıcılar"], key="menu_admin")
    if page.endswith("Finans"):
        finance_tab()
    elif page.endswith("Randevular"):
        appointments_tab()
    elif page.endswith("Şikayetler"):
        complaints_tab(user_id)
    else:
        users_tab()


# ---------------------------------------------------------------- finans
def finance_tab():
    totals = query(
        """SELECT SUM(GrossAmount) AS Gross, SUM(RefundAmount) AS Refund,
                  SUM(CASE WHEN Status <> N'In_Escrow' THEN CommissionAmount ELSE 0 END) AS Commission,
                  SUM(CASE WHEN Status <> N'In_Escrow' THEN InstructorNet    ELSE 0 END) AS Paid,
                  SUM(CASE WHEN Status =  N'In_Escrow' THEN GrossAmount      ELSE 0 END) AS Escrow
           FROM dbo.Payments"""
    ).iloc[0]
    c = st.columns(5)
    c[0].metric("Toplam ciro (brüt)", tl(totals.Gross, 0))
    c[1].metric("Platform komisyonu", tl(totals.Commission, 0))
    c[2].metric("Eğitmenlere ödenen", tl(totals.Paid, 0))
    c[3].metric("Havuzda (escrow)", tl(totals.Escrow, 0))
    c[4].metric("İade edilen", tl(totals.Refund, 0))
    st.caption("Brüt = Komisyon + Eğitmenlere ödenen + Havuzda + İade")

    left, right = st.columns(2)
    with left:
        st.markdown("**Derslere göre komisyon**")
        by_subject = query(
            """SELECT s.Title AS Ders, SUM(p.CommissionAmount) AS Komisyon
               FROM dbo.Payments p
               JOIN dbo.Appointments a ON a.AppointmentId = p.AppointmentId
               JOIN dbo.Subjects s ON s.SubjectId = a.SubjectId
               WHERE p.Status <> N'In_Escrow' GROUP BY s.Title"""
        )
        if not by_subject.empty:
            by_subject["Komisyon"] = by_subject["Komisyon"].astype(float)
            st.bar_chart(by_subject, x="Ders", y="Komisyon")
    with right:
        st.markdown("**Kümülatif komisyon**")
        daily = query(
            """SELECT CAST(SettledAt AS DATE) AS Gun, SUM(CommissionAmount) AS Komisyon
               FROM dbo.Payments WHERE Status <> N'In_Escrow' GROUP BY CAST(SettledAt AS DATE) ORDER BY Gun"""
        )
        if not daily.empty:
            daily["Kümülatif"] = daily["Komisyon"].astype(float).cumsum()
            st.line_chart(daily, x="Gun", y="Kümülatif")

    st.markdown("**Aylık özet**")
    monthly = query("SELECT * FROM dbo.vw_PlatformRevenueMonthly ORDER BY [Month] DESC")
    table(monthly, {"Month": "Ay", "TotalAppointments": "Randevu", "GrossVolume": "Brüt", "Refunded": "İade",
                    "PlatformCommission": "Komisyon", "PaidToInstructors": "Eğitmenlere", "HeldInEscrow": "Havuzda"})

    st.markdown("**Eğitmen performansı**")
    earnings = query(
        """SELECT RANK() OVER (ORDER BY RatingAvg DESC, CompletedLessons DESC) AS Sira, *
           FROM dbo.vw_InstructorEarnings"""
    )
    table(earnings, {"Sira": "Sıra", "InstructorName": "Eğitmen", "RatingAvg": "Puan", "CompletedLessons": "Tamamlanan",
                     "NoShows": "Devamsızlık", "Cancellations": "İptal", "WalletBalance": "Cüzdan",
                     "PendingInEscrow": "Havuzda", "CommissionPaid": "Ödenen komisyon"})


# ---------------------------------------------------------------- randevular
def appointments_tab():
    df = query("SELECT * FROM dbo.vw_AppointmentDetails ORDER BY StartTime DESC")
    chosen = st.multiselect("Durum filtresi", list(STATUS_TR), format_func=STATUS_TR.get)
    if chosen:
        df = df[df.Status.isin(chosen)]
    table(df, {"AppointmentId": "#", "StartTime": "Tarih", "StudentName": "Öğrenci", "InstructorName": "Eğitmen",
               "SubjectTitle": "Ders", "Status": "Durum", "PaymentSource": "Ödeme", "GrossAmount": "Brüt",
               "CommissionRate": "Oran", "CommissionAmount": "Komisyon", "InstructorNet": "Eğitmene",
               "RefundAmount": "İade", "PaymentStatus": "Ödeme durumu"})


# ---------------------------------------------------------------- sikayetler
def complaints_tab(admin_id: int):
    df = query(
        """SELECT c.ComplaintId, c.CreatedAt, c.Status AS CStatus, u.FirstName + N' ' + u.LastName AS OpenedBy,
                  ad.InstructorName, ad.SubjectTitle, ad.Status, ad.GrossAmount, ad.RefundAmount,
                  c.Description, c.AdminNote
           FROM dbo.Complaints c
           JOIN dbo.Users u ON u.UserId = c.OpenedBy
           JOIN dbo.vw_AppointmentDetails ad ON ad.AppointmentId = c.AppointmentId
           ORDER BY CASE WHEN c.Status = N'Acik' THEN 0 ELSE 1 END, c.CreatedAt DESC"""
    )
    table(df, {"ComplaintId": "#", "CreatedAt": "Tarih", "CStatus": "Durum", "OpenedBy": "Şikayet eden",
               "InstructorName": "Eğitmen", "Status": "Randevu", "RefundAmount": "İade", "Description": "Açıklama",
               "AdminNote": "Admin notu"})

    open_ones = df[df.CStatus == "Acik"]
    if open_ones.empty:
        return
    labels = {r.ComplaintId: f"#{r.ComplaintId} · {r.OpenedBy} · {r.Description[:60]}" for r in open_ones.itertuples()}
    with st.form("resolve"):
        complaint_id = st.selectbox("Açık şikayet", list(labels), format_func=labels.get)
        decision = st.radio("Karar", ["Cozuldu", "Reddedildi"], horizontal=True,
                            format_func={"Cozuldu": "Çözüldü", "Reddedildi": "Reddedildi"}.get)
        note = st.text_area("Admin notu")
        if st.form_submit_button("Sonuçlandır"):
            try:
                run("EXEC dbo.sp_ResolveComplaint ?, ?, ?, ?, ?", (int(complaint_id), admin_id, decision, note, now_param()))
                done(f"Şikayet #{complaint_id} sonuçlandırıldı.")
            except DbError as e:
                st.error(f"❌ {e}")


# ---------------------------------------------------------------- kullanicilar
def users_tab():
    df = query("SELECT UserId, FirstName + N' ' + LastName AS Name, Email, Phone, UserRole, CreatedAt FROM dbo.Users")
    table(df, {"UserId": "#", "Name": "Ad Soyad", "Email": "E-posta", "Phone": "Telefon",
               "UserRole": "Rol", "CreatedAt": "Kayıt"})

    with st.form("register", clear_on_submit=True):
        st.markdown("**Yeni kullanıcı**")
        c1, c2 = st.columns(2)
        first = c1.text_input("Ad")
        last = c2.text_input("Soyad")
        email = c1.text_input("E-posta")
        phone = c2.text_input("Telefon")
        role = st.radio("Rol", ["Ogrenci", "Egitmen", "Admin"], horizontal=True,
                        format_func={"Ogrenci": "Öğrenci", "Egitmen": "Eğitmen", "Admin": "Admin"}.get)
        password = st.text_input("Geçici şifre", type="password", help="En az 6 karakter")
        rate = st.number_input("Saatlik ücret (eğitmen için)", min_value=0.0, step=50.0)
        bio = st.text_area("Biyografi (eğitmen için)")
        if st.form_submit_button("Kaydet"):
            try:
                run("""EXEC dbo.sp_RegisterUser @FirstName = ?, @LastName = ?, @Email = ?, @Phone = ?,
                            @UserRole = ?, @HourlyRate = ?, @Bio = ?, @Password = ?""",
                    (first, last, email, phone or None, role, rate or None, bio or None, password))
                done(f"{first} {last} kaydedildi.")
            except DbError as e:
                st.error(f"❌ {e}")
