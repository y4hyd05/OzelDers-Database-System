"""Ana sayfa: hero + arama, kategoriler, one cikan egitmenler, nasil calisir,
istatistikler, yorumlar, yeni egitmenler, SSS."""
from html import escape

import streamlit as st

from db import query
from theme import hero_art
from ui import CATEGORY_ICON, go, html, section, teacher_card, theme_text


def render():
    theme = st.session_state["theme"]
    count = int(query("SELECT COUNT(*) AS n FROM dbo.vw_InstructorDirectory").n[0])

    # ---------------- Hero
    html(f"""<div class="od-hero">{hero_art(theme)}
<div class="content"><span class="od-badge">✦ {theme_text('badge', n=count)}</span>
<div class="od-title">{theme_text('title')}</div><div class="od-sub">{theme_text('subtitle')}</div></div></div>""")

    # ---------------- Arama kutusu (hero'nun ustune biner)
    subjects = query("SELECT SubjectId, Title, Category FROM dbo.Subjects ORDER BY Category, Title")
    cities = query("SELECT DISTINCT City FROM dbo.Instructors WHERE City IS NOT NULL ORDER BY City").City.tolist()
    with st.container(key="search_home"):
        c1, c2, c3 = st.columns([2, 2, 1], vertical_alignment="bottom")
        names = {0: "Tüm dersler"} | dict(zip(subjects.SubjectId, subjects.Title))
        subject_id = c1.selectbox("📘 Ders seçin", list(names), format_func=names.get)
        places = ["Fark etmez", "💻 Online"] + [f"🏠 {c} (yüz yüze)" for c in cities]
        place = c2.selectbox("📍 Ders nerede yapılsın?", places)
        if c3.button(f"🔍 {theme_text('search_label')}", type="primary", width="stretch"):
            mode = city = None
            if place.startswith("💻"):
                mode = "Online"
            elif place.startswith("🏠"):
                mode, city = "YuzYuze", place[2:].replace(" (yüz yüze)", "")
            go("search", f_subject=subject_id or None, f_category=None, f_mode=mode, f_city=city)

    # ---------------- Kategoriler
    section("Keşfet", "Popüler kategoriler", "Kendin veya çocuğun için en uygun eğitmeni bul.")
    cats = query("SELECT Category, InstructorCount FROM dbo.vw_CategoryStats ORDER BY InstructorCount DESC, Category")
    cols = st.columns(len(cats))
    for col, cat in zip(cols, cats.itertuples()):
        with col, st.container(key=f"card_cat_{cat.Index}"):
            html(f"""<div class="od-cat"><div class="icon">{CATEGORY_ICON.get(cat.Category, '📚')}</div>
                     <div class="label">{escape(cat.Category)}</div><div class="count">{cat.InstructorCount} eğitmen</div></div>""")
            if st.button("İncele", key=f"cat_{cat.Index}", width="stretch", type="tertiary"):
                go("search", f_subject=None, f_category=cat.Category, f_mode=None, f_city=None)

    # ---------------- One cikan egitmenler (kategori secmeli)
    section("Öne çıkanlar", "Alanında uzman eğitmenler")
    chosen = st.segmented_control("Kategori", ["Tümü"] + cats.Category.tolist(), default="Tümü",
                                  key="home_cat", label_visibility="collapsed") or "Tümü"
    featured = query(
        """SELECT TOP (6) d.* FROM dbo.vw_InstructorDirectory d
           WHERE ? = N'Tümü' OR EXISTS (SELECT 1 FROM dbo.InstructorSubjects x JOIN dbo.Subjects s ON s.SubjectId = x.SubjectId
                                        WHERE x.InstructorId = d.InstructorId AND s.Category = ?)
           ORDER BY d.RatingAvg DESC, d.TotalReviews DESC""",
        (chosen, chosen),
    )
    grid(featured, "feat")
    _, mid, _ = st.columns([1, 1, 1])
    if mid.button(f"Tüm {'' if chosen == 'Tümü' else chosen + ' '}eğitmenleri gör →", key="see_all", width="stretch"):
        go("search", f_subject=None, f_category=None if chosen == "Tümü" else chosen, f_mode=None, f_city=None)

    # ---------------- Nasil calisir
    section("Nasıl çalışır?", "Üç adımda ders")
    t1, t2 = st.tabs(["🎓 ÖĞRENCİLER İÇİN", "👩‍🏫 EĞİTMENLER İÇİN"])
    with t1:
        steps([("Eğitmenini bul", "Derse, şehre, ders şekline ve ücrete göre filtrele; profilleri ve gerçek öğrenci yorumlarını incele."),
               ("Saatini seç, güvenle öde", "Boş saatlerden birini seç. Ödemen platform havuzunda (escrow) bekler; tek ders ya da indirimli paketle al."),
               ("Dersini al, puanla", "Ders tamamlanınca ücret eğitmene geçer. Deneyimini puanla, materyallerine panelinden ulaş.")], "s")
    with t2:
        steps([("Profilini oluştur", "Biyografini, branşlarını, şehrini ve saatlik ücretini belirle. Kayıt ücretsiz."),
               ("Takvimini aç", "Müsait olduğun saatleri slot olarak aç; çakışan saatleri sistem otomatik engeller."),
               ("Kazancını al", "Her tamamlanan dersten sonra komisyon düşülmüş net tutar cüzdanına aktarılır.")], "t")

    # ---------------- Istatistikler
    s = query(
        """SELECT (SELECT COUNT(*) FROM dbo.Instructors) AS Egitmen,
                  (SELECT COUNT(*) FROM dbo.Subjects) AS Ders,
                  (SELECT COUNT(*) FROM dbo.Appointments WHERE Status = N'Completed') AS Tamamlanan,
                  (SELECT CAST(AVG(CAST(Rating AS DECIMAL(4,2))) AS DECIMAL(3,1)) FROM dbo.Reviews) AS Puan"""
    ).iloc[0]
    html(f"""<div class="od-stats">
<div class="od-stat"><div class="v">{s.Egitmen}</div><div class="l">Eğitmen</div></div>
<div class="od-stat"><div class="v">{s.Ders}</div><div class="l">Farklı ders</div></div>
<div class="od-stat"><div class="v">{s.Tamamlanan}</div><div class="l">Tamamlanan ders</div></div>
<div class="od-stat"><div class="v">★ {s.Puan}</div><div class="l">Ortalama puan</div></div></div>""")

    # ---------------- Egitmen ol CTA
    section("Eğitmenler için", "Neden bizimle ders vermelisin?")
    html(f"""<div class="od-cta"><h3>{theme_text('cta_title')}</h3><p>{theme_text('cta_text')}</p></div>""")
    _, mid, _ = st.columns([1.3, 1, 1.3])
    if mid.button("Eğitmen Ol", type="primary", width="stretch", key="cta_teacher"):
        go("register", register_role="Egitmen")

    # ---------------- Ogrenci yorumlari
    section("Yorumlar", "Öğrencilerimiz ne diyor?")
    reviews = query(
        """SELECT TOP (6) r.Comment, r.Rating, st.FirstName + N' ' + LEFT(st.LastName, 1) + N'.' AS Student,
                  ins.FirstName + N' ' + LEFT(ins.LastName, 1) + N'.' AS Teacher, s.Title
           FROM dbo.Reviews r
           JOIN dbo.Appointments a ON a.AppointmentId = r.AppointmentId
           JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
           JOIN dbo.Users st ON st.UserId = a.StudentId
           JOIN dbo.Users ins ON ins.UserId = sl.InstructorId
           JOIN dbo.Subjects s ON s.SubjectId = a.SubjectId
           WHERE r.Comment IS NOT NULL ORDER BY r.CreatedAt DESC"""
    )
    cols = st.columns(3)
    for i, r in enumerate(reviews.itertuples()):
        with cols[i % 3], st.container(key=f"card_rev_{i}"):
            html(f"""<div class="od-quote"><div class="od-rating">{'★' * r.Rating}{'☆' * (5 - r.Rating)}</div>
                     <div class="q">{escape(r.Comment)}</div>
                     <div class="who">{escape(r.Student)} <span>→ {escape(r.Teacher)} · {escape(r.Title)}</span></div></div>""")

    # ---------------- Yeni katilan egitmenler
    section("Yeni", "Son katılan eğitmenler")
    newest = query("SELECT TOP (4) * FROM dbo.vw_InstructorDirectory ORDER BY MemberSince DESC, InstructorId DESC")
    grid(newest, "new", per_row=4, compact=True)

    # ---------------- SSS (is kurallarini anlatir)
    section("SSS", "Sık sorulan sorular")
    faq = [
        ("Ödemem ne zaman eğitmene geçiyor?",
         "Randevu aldığında ücret platform havuzunda (escrow) bekler. Eğitmen dersi tamamladı olarak işaretlediğinde, "
         "platform komisyonu (%10–15) düşülerek kalan tutar eğitmenin cüzdanına aktarılır."),
        ("Dersi iptal edersem ne kadar iade alırım?",
         "Derse 24 saatten fazla varsa %100, 2–24 saat arası %75, son 2 saatte %50 iade alırsın. Kesilen kısım eğitmene "
         "telafi payı olarak geçer. Eğitmen iptal ederse her zaman %100 iade yapılır ve komisyon kesilmez."),
        ("Paket almak avantajlı mı?",
         "Paketlerde eğitmenin belirlediği indirim uygulanır. Paketle aldığın her derste karttan çekim yapılmaz, kalan "
         "ders hakkın bir azalır. Tam iadeli iptallerde ders hakkın geri yüklenir."),
        ("Derse katılamazsam ne olur?",
         "Sistem üzerinden iptal etmeden derse katılmazsan eğitmen 'devamsızlık' bildirir; ücret iade edilmez ve ders "
         "yapılmış gibi eğitmene aktarılır."),
        ("Aynı saate iki ders alabilir miyim?",
         "Hayır. Sistem aynı saatte iki farklı eğitmenden randevu almanı ve eğitmenin çakışan saat açmasını otomatik engeller."),
    ]
    for q, a in faq:
        with st.expander(q):
            st.write(a)


def grid(df, prefix: str, per_row: int = 3, compact: bool = False):
    if df.empty:
        st.info("Bu kriterlere uyan eğitmen bulunamadı.")
        return
    cols = st.columns(per_row)
    for i, row in enumerate(df.itertuples()):
        with cols[i % per_row]:
            teacher_card(row, f"{prefix}_{row.InstructorId}", compact=compact)


def steps(items, prefix: str):
    cols = st.columns(3)
    for i, (col, (title, text)) in enumerate(zip(cols, items), start=1):
        with col, st.container(key=f"panel_step_{prefix}_{i}"):
            html(f"""<div class="od-step"><div class="num">0{i}</div><div class="t">{title}</div><div class="d">{text}</div></div>""")
