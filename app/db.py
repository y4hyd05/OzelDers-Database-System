"""Veritabani baglantisi ve yardimci fonksiyonlar.

Arayuz tablolara dogrudan INSERT/UPDATE yapmaz: okuma icin view'lari
sorgular, her islem icin stored procedure cagirir. Is kurallarinin
tamami veritabanindadir; buradaki kod sadece cagirip sonucu gosterir.
"""
import os
import re
from contextlib import closing

import pandas as pd
import pyodbc

SERVER = os.getenv("OZELDERS_SERVER", r"localhost\SQLEXPRESS")
DATABASE = os.getenv("OZELDERS_DB", "OzelDersDB")

# Windows kimlik dogrulamasi: sifre gerekmez, kodda sifre tutulmaz.
CONN_STR = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    f"SERVER={SERVER};DATABASE={DATABASE};"
    "Trusted_Connection=yes;TrustServerCertificate=yes;"
)


class DbError(Exception):
    """Veritabanindan gelen, kullaniciya gosterilebilir hata."""


def connect():
    # autocommit: her prosedur kendi transaction'ini yonetiyor
    return pyodbc.connect(CONN_STR, autocommit=True)


def _clean_message(error: pyodbc.Error) -> str:
    """'[Microsoft][ODBC ...][SQL Server]Bu slot dolu. (50203) (SQLExecDirectW)'
    -> 'Bu slot dolu.'"""
    raw = str(error.args[1]) if len(error.args) > 1 else str(error)
    match = re.search(r"\[SQL Server\]([^\[]*?)\s*\(\d+\)\s*\(SQL", raw)
    return match.group(1).strip() if match else raw


def _py(value):
    """pandas/numpy degerlerini pyodbc'nin tanidigi Python tiplerine cevirir."""
    if isinstance(value, pd.Timestamp):
        return value.to_pydatetime().replace(microsecond=0)
    if hasattr(value, "item"):          # numpy.int64, numpy.float64 ...
        return value.item()
    if hasattr(value, "microsecond"):   # datetime: DATETIME2(0) saniye hassasiyetinde
        return value.replace(microsecond=0)
    return value


def _params(params):
    return tuple(_py(p) for p in params)


def query(sql: str, params=()) -> pd.DataFrame:
    """SELECT calistirir, sonucu DataFrame olarak dondurur."""
    try:
        with closing(connect()) as conn:
            cur = conn.cursor()
            cur.execute(sql, _params(params))
            columns = [c[0] for c in cur.description]
            rows = [tuple(r) for r in cur.fetchall()]
        return pd.DataFrame.from_records(rows, columns=columns)
    except pyodbc.Error as e:
        raise DbError(_clean_message(e)) from e


def scalar(sql: str, params=()):
    df = query(sql, params)
    return None if df.empty else df.iat[0, 0]


def run(sql: str, params=()):
    """Prosedur cagirir. Sonuc kumesi varsa ilk satiri dict olarak dondurur.

    OUTPUT parametresi icin ornek:
        run("DECLARE @id INT; EXEC dbo.sp_X ?, @Id = @id OUTPUT; SELECT @id AS Id;", (5,))
    """
    try:
        with closing(connect()) as conn:
            cur = conn.cursor()
            cur.execute("SET NOCOUNT ON; " + sql, _params(params))
            while cur.description is None:          # sonuc kumesi olmayanlari atla
                if not cur.nextset():
                    return None
            row = cur.fetchone()
            return dict(zip([c[0] for c in cur.description], row)) if row else None
    except pyodbc.Error as e:
        raise DbError(_clean_message(e)) from e
