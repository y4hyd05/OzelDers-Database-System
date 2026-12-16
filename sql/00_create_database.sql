/* =====================================================================
   00_create_database.sql
   OzelDersDB veritabanini SIFIRDAN olusturur.
   DIKKAT: Veritabani zaten varsa silinir ve yeniden kurulur.
   ===================================================================== */
USE master;
GO

IF DB_ID(N'OzelDersDB') IS NOT NULL
BEGIN
    -- Veritabanina bagli oturum varsa DROP hata verir.
    -- SINGLE_USER + ROLLBACK IMMEDIATE acik baglantilari kapatir.
    ALTER DATABASE OzelDersDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE OzelDersDB;
END;
GO

-- Not: Veritabanini Turkish_CI_AS ile olusturmuyoruz. O collation'da tablo/kolon
-- adlarinda 'i' ile 'I' farkli harf sayilir (I <-> ı), "UserId" ile "USERID"
-- eslesmez. Turkce metinler NVARCHAR kolonlarda sorunsuz saklanir.
CREATE DATABASE OzelDersDB;
GO
