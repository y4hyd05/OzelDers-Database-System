"""Ekranlarin ortak kullandigi yardimcilar."""
import datetime as dt

import pandas as pd
import streamlit as st

STATUS_TR = {
    "Confirmed": "Onaylandı",
    "Completed": "Tamamlandı",
    "NoShow": "Devamsızlık",
    "Cancelled_Student": "Öğrenci iptali",
    "Cancelled_Instructor": "Eğitmen iptali",
}
PAYMENT_TR = {
    "In_Escrow": "Havuzda (escrow)",
    "Released": "Eğitmene aktarıldı",
    "Refunded": "İade edildi",
    "Partially_Refunded": "Kısmi iade",
}
DAYS_TR = ["Pzt", "Sal", "Çar", "Per", "Cum", "Cmt", "Paz"]


def now_param():
    """Prosedurlere gonderilecek @Now: demo saati aciksa o, degilse None
    (None -> veritabani SYSDATETIME() kullanir)."""
    return st.session_state.get("sim_now")


def effective_now() -> dt.datetime:
    return now_param() or dt.datetime.now().replace(microsecond=0)


def tl(value, decimals: int = 2) -> str:
    """1234.5 -> '1.234,50 TL'  (decimals=0 -> '1.235 TL', ozet kartlari icin)"""
    if value is None or pd.isna(value):
        return "-"
    text = f"{float(value):,.{decimals}f}".replace(",", "X").replace(".", ",").replace("X", ".")
    return f"{text} TL"


def when(value) -> str:
    """datetime -> '18.12.2026 Per 14:00'"""
    if value is None or pd.isna(value):
        return "-"
    return f"{value:%d.%m.%Y} {DAYS_TR[value.weekday()]} {value:%H:%M}"


def translate(df: pd.DataFrame) -> pd.DataFrame:
    """Durum kolonlarini Turkceye cevirir."""
    df = df.copy()
    if "Status" in df:
        df["Status"] = df["Status"].map(STATUS_TR).fillna(df["Status"])
    if "PaymentStatus" in df:
        df["PaymentStatus"] = df["PaymentStatus"].map(PAYMENT_TR).fillna(df["PaymentStatus"])
    return df


def table(df: pd.DataFrame, columns: dict):
    """Secilen kolonlari Turkce basliklarla gosterir. columns = {kolon: baslik}"""
    if df.empty:
        st.info("Kayıt yok.")
        return
    view = translate(df)[list(columns)].rename(columns=columns).astype(object).where(lambda d: d.notna(), "—")
    st.dataframe(view, hide_index=True)


def nav(options: list, key: str) -> str:
    """Sekme cubugu. st.tabs islemden sonraki yenilemede ilk sekmeye doner;
    segmented_control secimi session_state'te tutar."""
    choice = st.segmented_control("Menü", options, default=options[0], key=key, label_visibility="collapsed")
    return choice or options[0]


def done(message: str):
    """Basarili islemden sonra mesaji sakla ve sayfayi yenile."""
    st.session_state["flash"] = message
    st.rerun()
