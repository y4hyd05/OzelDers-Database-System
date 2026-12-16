"""Egitmen arama sayfasi: soldaki filtreler SQL sorgusunun parametreleri olur."""
import streamlit as st

from db import query
from site_home import grid
from ui import page_head

SORTS = {
    "Puana göre": "d.RatingAvg DESC, d.TotalReviews DESC",
    "Ücret (artan)": "d.HourlyRate ASC",
    "Ücret (azalan)": "d.HourlyRate DESC",
    "Deneyime göre": "d.ExperienceYears DESC",
    "En yeni": "d.MemberSince DESC",
}
MODES = {"Fark etmez": None, "💻 Online": "Online", "🏠 Yüz yüze": "YuzYuze"}


def render():
    page_head("Eğitmen Bul", "Sana uygun eğitmeni seç")
    subjects = query("SELECT SubjectId, Title FROM dbo.Subjects ORDER BY Title")
    categories = query("SELECT DISTINCT Category FROM dbo.Subjects ORDER BY Category").Category.tolist()
    cities = query("SELECT DISTINCT City FROM dbo.Instructors WHERE City IS NOT NULL ORDER BY City").City.tolist()
    max_rate = float(query("SELECT MAX(HourlyRate) AS m FROM dbo.Instructors").m[0])

    left, right = st.columns([1, 3], gap="large")
    with left, st.container(key="panel_filters"):
        st.markdown("#### Filtreler")
        subj_names = {None: "Tüm dersler"} | dict(zip(subjects.SubjectId.astype(int), subjects.Title))
        cur = st.session_state.get("f_subject")
        subject_id = st.selectbox("Ders", list(subj_names), format_func=subj_names.get,
                                  index=list(subj_names).index(cur) if cur in subj_names else 0)
        cat_opts = [None] + categories
        cur = st.session_state.get("f_category")
        category = st.selectbox("Kategori", cat_opts, format_func=lambda c: c or "Tüm kategoriler",
                                index=cat_opts.index(cur) if cur in cat_opts else 0)
        mode_keys = list(MODES)
        cur = st.session_state.get("f_mode")
        mode_label = st.radio("Ders şekli", mode_keys,
                              index=[MODES[k] for k in mode_keys].index(cur) if cur in MODES.values() else 0)
        city_opts = [None] + cities
        cur = st.session_state.get("f_city")
        city = st.selectbox("Şehir", city_opts, format_func=lambda c: c or "Tüm şehirler",
                            index=city_opts.index(cur) if cur in city_opts else 0)
        price = st.slider("En fazla ücret (TL/saat)", 0, int(max_rate), int(max_rate), step=50)
        sort = st.selectbox("Sıralama", list(SORTS))

    # Secimleri hatirla (ana sayfadan gelen filtreler de buraya yazilir)
    st.session_state.update(f_subject=subject_id, f_category=category, f_mode=MODES[mode_label], f_city=city)

    # Bos filtre = NULL -> o kosul devre disi. Online secilirse 'Ikisi' (her iki sekil) olanlar da gelir.
    results = query(
        f"""SELECT d.* FROM dbo.vw_InstructorDirectory d
            WHERE (CAST(? AS INT) IS NULL OR EXISTS (SELECT 1 FROM dbo.InstructorSubjects x
                                                    WHERE x.InstructorId = d.InstructorId AND x.SubjectId = CAST(? AS INT)))
              AND (CAST(? AS NVARCHAR(100)) IS NULL OR EXISTS (SELECT 1 FROM dbo.InstructorSubjects x
                                                    JOIN dbo.Subjects s ON s.SubjectId = x.SubjectId
                                                    WHERE x.InstructorId = d.InstructorId AND s.Category = CAST(? AS NVARCHAR(100))))
              AND (CAST(? AS NVARCHAR(10)) IS NULL OR d.LessonMode IN (CAST(? AS NVARCHAR(10)), N'Ikisi'))
              AND (CAST(? AS NVARCHAR(50)) IS NULL OR d.City = CAST(? AS NVARCHAR(50)))
              AND d.HourlyRate <= ?
            ORDER BY {SORTS[sort]}""",
        (subject_id, subject_id, category, category, MODES[mode_label], MODES[mode_label], city, city, price),
    )
    with right:
        st.markdown(f"**{len(results)}** eğitmen bulundu")
        grid(results, "srch", per_row=2)
