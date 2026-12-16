/* =====================================================================
   02_functions_views.sql
   Fonksiyonlar (is kurallarinin hesap kismi) ve raporlama view'lari.
   ===================================================================== */
USE OzelDersDB;
GO

/* ---------------------------------------------------------------------
   fn_GetCommissionRate
   Egitmen-ders ciftinin gecerli komisyon orani:
   ozel oran varsa o, yoksa dersin varsayilan orani.
   ISNULL(ozel, varsayilan) -> "override" deseninin T-SQL karsiligi.
   --------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION dbo.fn_GetCommissionRate (@InstructorId INT, @SubjectId INT)
RETURNS DECIMAL(4,3)
AS
BEGIN
    DECLARE @Rate DECIMAL(4,3);

    SELECT @Rate = ISNULL(isub.CommissionRate, s.DefaultCommissionRate)
    FROM dbo.InstructorSubjects isub
    JOIN dbo.Subjects s ON s.SubjectId = isub.SubjectId
    WHERE isub.InstructorId = @InstructorId
      AND isub.SubjectId    = @SubjectId;

    RETURN @Rate;   -- egitmen bu dersi vermiyorsa NULL
END;
GO

/* ---------------------------------------------------------------------
   fn_StudentRefundRate
   Ogrenci iptalinde iade orani (derse kalan sureye gore):
     >= 24 saat  -> %100
     2-24 saat   -> %75
     < 2 saat    -> %50
   Dakika uzerinden hesapliyoruz (DATEDIFF(HOUR) yuvarlama yapar).
   --------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION dbo.fn_StudentRefundRate (@LessonStart DATETIME2(0), @CancelTime DATETIME2(0))
RETURNS DECIMAL(4,3)
AS
BEGIN
    DECLARE @MinutesLeft INT = DATEDIFF(MINUTE, @CancelTime, @LessonStart);

    RETURN CASE
        WHEN @MinutesLeft >= 24 * 60 THEN 1.000
        WHEN @MinutesLeft >=  2 * 60 THEN 0.750
        ELSE                              0.500
    END;
END;
GO

/* ---------------------------------------------------------------------
   fn_PackagePrice
   Paket sablonunun guncel fiyati:
       DersSayisi * SaatlikUcret * (1 - IndirimOrani)
   --------------------------------------------------------------------- */
CREATE OR ALTER FUNCTION dbo.fn_PackagePrice (@PackageTemplateId INT)
RETURNS DECIMAL(10,2)
AS
BEGIN
    DECLARE @Price DECIMAL(10,2);

    SELECT @Price = CAST(pt.LessonCount * i.HourlyRate * (1 - pt.DiscountRate) AS DECIMAL(10,2))
    FROM dbo.PackageTemplates pt
    JOIN dbo.Instructors i ON i.InstructorId = pt.InstructorId
    WHERE pt.PackageTemplateId = @PackageTemplateId;

    RETURN @Price;
END;
GO

/* =====================================================================
   VIEW'LAR
   ===================================================================== */

/* ---------------------------------------------------------------------
   vw_InstructorDirectory - Egitmen arama ekrani
   STRING_AGG: egitmenin verdigi dersleri tek satirda virgulle birlestirir.
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_InstructorDirectory
AS
SELECT
    i.InstructorId,
    u.FirstName + N' ' + u.LastName                                   AS InstructorName,
    -- Sitede gizlilik icin soyadinin bas harfi gosterilir: "Elif Y."
    u.FirstName + N' ' + LEFT(u.LastName, 1) + N'.'                   AS DisplayName,
    i.Headline,
    i.Bio,
    i.City,
    i.District,
    i.LessonMode,
    i.ExperienceYears,
    i.HourlyRate,
    i.RatingAvg,
    i.TotalReviews,
    u.CreatedAt                                                       AS MemberSince,
    STRING_AGG(s.Title, N', ') WITHIN GROUP (ORDER BY s.Title)        AS Subjects,
    STRING_AGG(s.Category, N'|')                                      AS Categories
FROM dbo.Instructors i
JOIN dbo.Users u                    ON u.UserId = i.InstructorId
LEFT JOIN dbo.InstructorSubjects isub ON isub.InstructorId = i.InstructorId
LEFT JOIN dbo.Subjects s            ON s.SubjectId = isub.SubjectId
WHERE u.IsActive = 1
GROUP BY i.InstructorId, u.FirstName, u.LastName, u.CreatedAt, i.Headline, i.Bio, i.City, i.District,
         i.LessonMode, i.ExperienceYears, i.HourlyRate, i.RatingAvg, i.TotalReviews;
GO

/* ---------------------------------------------------------------------
   vw_CategoryStats - Ana sayfadaki kategori kutulari (kategori + egitmen sayisi)
   COUNT(DISTINCT): ayni kategoride iki ders veren egitmen bir kez sayilir.
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_CategoryStats
AS
SELECT
    s.Category,
    COUNT(DISTINCT s.SubjectId)      AS SubjectCount,
    COUNT(DISTINCT isub.InstructorId) AS InstructorCount
FROM dbo.Subjects s
LEFT JOIN dbo.InstructorSubjects isub ON isub.SubjectId = s.SubjectId
GROUP BY s.Category;
GO

/* ---------------------------------------------------------------------
   vw_OpenSlots - Bos (rezerve edilmemis) slotlar ve ucretleri
   Gelecekte olma filtresini uygulama yapar (WHERE StartTime > simdi).
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_OpenSlots
AS
SELECT
    sl.SlotId,
    sl.InstructorId,
    u.FirstName + N' ' + u.LastName                              AS InstructorName,
    sl.StartTime,
    sl.EndTime,
    DATEDIFF(MINUTE, sl.StartTime, sl.EndTime)                   AS DurationMin,
    CAST(i.HourlyRate * DATEDIFF(MINUTE, sl.StartTime, sl.EndTime) / 60.0 AS DECIMAL(10,2)) AS Price
FROM dbo.AvailabilitySlots sl
JOIN dbo.Instructors i ON i.InstructorId = sl.InstructorId
JOIN dbo.Users u       ON u.UserId = sl.InstructorId
WHERE sl.IsBooked = 0;
GO

/* ---------------------------------------------------------------------
   vw_AppointmentDetails - Randevu + ogrenci + egitmen + ders + odeme
   Uygulamanin hemen her listesi bu view'dan beslenir.
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_AppointmentDetails
AS
SELECT
    a.AppointmentId,
    a.Status,
    a.CreatedAt,
    a.ClosedAt,
    sl.SlotId,
    sl.StartTime,
    sl.EndTime,
    a.StudentId,
    st.FirstName + N' ' + st.LastName      AS StudentName,
    sl.InstructorId,
    ins.FirstName + N' ' + ins.LastName    AS InstructorName,
    a.SubjectId,
    s.Title                                AS SubjectTitle,
    a.StudentPackageId,
    p.Source                               AS PaymentSource,
    p.GrossAmount,
    p.CommissionRate,
    p.CommissionAmount,
    p.InstructorNet,
    p.RefundAmount,
    p.Status                               AS PaymentStatus,
    r.Rating,
    r.Comment                              AS ReviewComment
FROM dbo.Appointments a
JOIN dbo.AvailabilitySlots sl ON sl.SlotId  = a.SlotId
JOIN dbo.Users st             ON st.UserId  = a.StudentId
JOIN dbo.Users ins            ON ins.UserId = sl.InstructorId
JOIN dbo.Subjects s           ON s.SubjectId = a.SubjectId
JOIN dbo.Payments p           ON p.AppointmentId = a.AppointmentId
LEFT JOIN dbo.Reviews r       ON r.AppointmentId = a.AppointmentId;
GO

/* ---------------------------------------------------------------------
   vw_PackageCatalog - Satistaki paketler ve guncel fiyatlari
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_PackageCatalog
AS
SELECT
    pt.PackageTemplateId,
    pt.Title,
    pt.InstructorId,
    u.FirstName + N' ' + u.LastName                         AS InstructorName,
    pt.SubjectId,
    s.Title                                                 AS SubjectTitle,
    pt.LessonCount,
    pt.DiscountRate,
    pt.ValidDays,
    CAST(pt.LessonCount * i.HourlyRate AS DECIMAL(10,2))    AS ListPrice,
    dbo.fn_PackagePrice(pt.PackageTemplateId)               AS PackagePrice
FROM dbo.PackageTemplates pt
JOIN dbo.Instructors i ON i.InstructorId = pt.InstructorId
JOIN dbo.Users u       ON u.UserId = pt.InstructorId
JOIN dbo.Subjects s    ON s.SubjectId = pt.SubjectId
WHERE pt.IsActive = 1;
GO

/* ---------------------------------------------------------------------
   vw_PlatformRevenueMonthly - Admin finans raporu (aylik)
   Kosullu toplama: SUM(CASE WHEN ... THEN ... ELSE 0 END)
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_PlatformRevenueMonthly
AS
SELECT
    FORMAT(sl.StartTime, 'yyyy-MM')                                              AS [Month],
    COUNT(*)                                                                     AS TotalAppointments,
    SUM(p.GrossAmount)                                                           AS GrossVolume,
    SUM(p.RefundAmount)                                                          AS Refunded,
    SUM(CASE WHEN p.Status <> N'In_Escrow' THEN p.CommissionAmount ELSE 0 END)   AS PlatformCommission,
    SUM(CASE WHEN p.Status <> N'In_Escrow' THEN p.InstructorNet    ELSE 0 END)   AS PaidToInstructors,
    SUM(CASE WHEN p.Status =  N'In_Escrow' THEN p.GrossAmount      ELSE 0 END)   AS HeldInEscrow
FROM dbo.Payments p
JOIN dbo.Appointments a       ON a.AppointmentId = p.AppointmentId
JOIN dbo.AvailabilitySlots sl ON sl.SlotId = a.SlotId
GROUP BY FORMAT(sl.StartTime, 'yyyy-MM');
GO

/* ---------------------------------------------------------------------
   vw_InstructorEarnings - Egitmen bazinda kazanc ozeti
   --------------------------------------------------------------------- */
CREATE OR ALTER VIEW dbo.vw_InstructorEarnings
AS
SELECT
    i.InstructorId,
    u.FirstName + N' ' + u.LastName                                              AS InstructorName,
    i.WalletBalance,
    i.RatingAvg,
    COUNT(a.AppointmentId)                                                       AS TotalAppointments,
    SUM(CASE WHEN a.Status = N'Completed' THEN 1 ELSE 0 END)                     AS CompletedLessons,
    SUM(CASE WHEN a.Status = N'NoShow'    THEN 1 ELSE 0 END)                     AS NoShows,
    SUM(CASE WHEN a.Status LIKE N'Cancelled%' THEN 1 ELSE 0 END)                 AS Cancellations,
    SUM(CASE WHEN p.Status =  N'In_Escrow' THEN p.InstructorNet    ELSE 0 END)   AS PendingInEscrow,
    SUM(CASE WHEN p.Status <> N'In_Escrow' THEN p.CommissionAmount ELSE 0 END)   AS CommissionPaid
FROM dbo.Instructors i
JOIN dbo.Users u                    ON u.UserId = i.InstructorId
LEFT JOIN dbo.AvailabilitySlots sl  ON sl.InstructorId = i.InstructorId
LEFT JOIN dbo.Appointments a        ON a.SlotId = sl.SlotId
LEFT JOIN dbo.Payments p            ON p.AppointmentId = a.AppointmentId
GROUP BY i.InstructorId, u.FirstName, u.LastName, i.WalletBalance, i.RatingAvg;
GO
