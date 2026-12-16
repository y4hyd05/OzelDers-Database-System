/* =====================================================================
   03_triggers.sql
   Tablo seviyesinde otomatik calisan kurallar.

   Not: Trigger icinde THROW calisinca islem (transaction) tamamen geri
   alinir; hatali satir tabloya hic yazilmamis olur.
   'inserted' / 'deleted': trigger'a ozel sanal tablolar
   (yeni satirlar / eski satirlar).
   ===================================================================== */
USE OzelDersDB;
GO

/* ---------------------------------------------------------------------
   KURAL: "Bir egitmen ayni gun ve ayni saate iki farkli slot acamaz!"
   Iki aralik cakisir  <=>  A.Start < B.End  VE  B.Start < A.End
   (Sadece ayni baslangic saatini kontrol etmek yetmez: 14:00-15:00 ile
    14:30-15:30 da cakisir.)
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.trg_Slots_NoOverlap
ON dbo.AvailabilitySlots
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted n
        JOIN dbo.AvailabilitySlots s
          ON  s.InstructorId = n.InstructorId
          AND s.SlotId      <> n.SlotId
          AND s.StartTime    < n.EndTime
          AND n.StartTime    < s.EndTime
    )
        THROW 50101, N'Eğitmenin bu saat aralığında zaten bir slotu var (slot çakışması).', 1;
END;
GO

/* ---------------------------------------------------------------------
   KURAL: "Bir ogrenci ayni gun ve ayni saatte iki farkli hocadan randevu
   alamaz!" Aktif (iptal edilmemis) randevularin slotlari cakismamali.
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.trg_Appointments_StudentNoOverlap
ON dbo.Appointments
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted n
        JOIN dbo.AvailabilitySlots ns ON ns.SlotId = n.SlotId
        JOIN dbo.Appointments o
          ON  o.StudentId      = n.StudentId
          AND o.AppointmentId <> n.AppointmentId
          AND o.Status IN (N'Confirmed', N'Completed', N'NoShow')
        JOIN dbo.AvailabilitySlots os ON os.SlotId = o.SlotId
        WHERE n.Status IN (N'Confirmed', N'Completed', N'NoShow')
          AND os.StartTime < ns.EndTime
          AND ns.StartTime < os.EndTime
    )
        THROW 50102, N'Öğrencinin bu saatte başka bir randevusu var (öğrenci çakışması).', 1;
END;
GO

/* ---------------------------------------------------------------------
   KURAL: "Ogrenci yorum / puan yapar -> hocanin puan ortalamasi guncellenir"
   Yorum eklenince, degisince veya silinince ilgili egitmenlerin ortalamasi
   ve yorum sayisi bastan hesaplanir (artimli hesaba gore daha guvenli).
   --------------------------------------------------------------------- */
CREATE OR ALTER TRIGGER dbo.trg_Reviews_UpdateRating
ON dbo.Reviews
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Etkilenen egitmenler (yeni + eski satirlarin randevularindan)
    ;WITH Affected AS (
        SELECT DISTINCT sl.InstructorId
        FROM (SELECT AppointmentId FROM inserted
              UNION
              SELECT AppointmentId FROM deleted) x
        JOIN dbo.Appointments a       ON a.AppointmentId = x.AppointmentId
        JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
    )
    UPDATE i
    SET RatingAvg    = ISNULL(st.AvgRating, 0),
        TotalReviews = ISNULL(st.ReviewCount, 0)
    FROM dbo.Instructors i
    JOIN Affected af ON af.InstructorId = i.InstructorId
    OUTER APPLY (
        SELECT CAST(AVG(CAST(r.Rating AS DECIMAL(5,2))) AS DECIMAL(3,2)) AS AvgRating,
               COUNT(*)                                                 AS ReviewCount
        FROM dbo.Reviews r
        JOIN dbo.Appointments a       ON a.AppointmentId = r.AppointmentId
        JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
        WHERE sl.InstructorId = i.InstructorId
    ) st;
END;
GO
