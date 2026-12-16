/* =====================================================================
   06_report_queries.sql
   Raporlama ve arama sorgulari (spec'teki aktor ihtiyaclarina gore).
   Kullanilan teknikler: JOIN, LEFT JOIN, GROUP BY / HAVING, alt sorgu,
   CTE, pencere fonksiyonlari (RANK, SUM OVER), kosullu toplama, view.
   ===================================================================== */
USE OzelDersDB;
GO

/* ---------------------------------------------------------------------
   OGRENCI SORGULARI
   --------------------------------------------------------------------- */

-- 1. Ders arama: "Kalkulus" veren egitmenler, ucrete gore (ucuzdan pahaliya)
SELECT d.InstructorName, d.HourlyRate, d.RatingAvg, d.TotalReviews, d.Subjects
FROM dbo.vw_InstructorDirectory d
WHERE EXISTS (SELECT 1
              FROM dbo.InstructorSubjects isub
              JOIN dbo.Subjects s ON s.SubjectId = isub.SubjectId
              WHERE isub.InstructorId = d.InstructorId AND s.Title LIKE N'%Kalkülüs%')
ORDER BY d.HourlyRate;

-- 2. Saatlik ucret karsilastirma: her dersin en ucuz / en pahali / ortalama egitmen ucreti
SELECT s.Title,
       COUNT(*)                                  AS EgitmenSayisi,
       MIN(i.HourlyRate)                         AS EnUcuz,
       MAX(i.HourlyRate)                         AS EnPahali,
       CAST(AVG(i.HourlyRate) AS DECIMAL(10,2))  AS Ortalama
FROM dbo.Subjects s
JOIN dbo.InstructorSubjects isub ON isub.SubjectId = s.SubjectId
JOIN dbo.Instructors i           ON i.InstructorId = isub.InstructorId
GROUP BY s.Title
ORDER BY s.Title;

-- 3. Onumuzdeki 7 gunun bos slotlari (gune gore)
SELECT InstructorName, StartTime, EndTime, DurationMin, Price
FROM dbo.vw_OpenSlots
WHERE StartTime BETWEEN SYSDATETIME() AND DATEADD(DAY, 7, SYSDATETIME())
ORDER BY StartTime, InstructorName;

-- 4. Ogrencinin kalan ders haklari (paketler)
SELECT u.FirstName + N' ' + u.LastName AS Ogrenci,
       pt.Title                        AS Paket,
       sp.RemainingLessons             AS KalanHak,
       sp.TotalLessons                 AS ToplamHak,
       sp.ExpiresAt                    AS SonKullanma,
       CASE WHEN sp.ExpiresAt < SYSDATETIME() THEN N'Suresi doldu'
            WHEN sp.RemainingLessons = 0      THEN N'Bitti'
            ELSE N'Aktif' END          AS Durum
FROM dbo.StudentPackages sp
JOIN dbo.Users u             ON u.UserId = sp.StudentId
JOIN dbo.PackageTemplates pt ON pt.PackageTemplateId = sp.PackageTemplateId;

-- 5. Ogrencinin derse ait materyalleri
SELECT ad.StudentName, ad.SubjectTitle, ad.StartTime, m.MaterialType, m.Title, m.Url
FROM dbo.LessonMaterials m
JOIN dbo.vw_AppointmentDetails ad ON ad.AppointmentId = m.AppointmentId
ORDER BY ad.StudentName, ad.StartTime;

/* ---------------------------------------------------------------------
   EGITMEN SORGULARI
   --------------------------------------------------------------------- */

-- 6. Egitmenin gelecek dersleri
SELECT InstructorName, StartTime, StudentName, SubjectTitle, PaymentSource, InstructorNet AS BeklenenNet
FROM dbo.vw_AppointmentDetails
WHERE Status = N'Confirmed'
ORDER BY InstructorName, StartTime;

-- 7. Egitmen kazanc ozeti (cuzdan, escrow'da bekleyen, kesilen komisyon)
SELECT * FROM dbo.vw_InstructorEarnings ORDER BY WalletBalance DESC;

-- 8. Doluluk orani: gecmis slotlarin yuzde kaci satildi?
SELECT u.FirstName + N' ' + u.LastName AS Egitmen,
       COUNT(*)                        AS GecmisSlot,
       SUM(CAST(sl.IsBooked AS INT))   AS Dolu,
       CAST(100.0 * SUM(CAST(sl.IsBooked AS INT)) / COUNT(*) AS DECIMAL(5,1)) AS DolulukYuzde
FROM dbo.AvailabilitySlots sl
JOIN dbo.Users u ON u.UserId = sl.InstructorId
WHERE sl.StartTime < SYSDATETIME()
GROUP BY u.FirstName, u.LastName
ORDER BY DolulukYuzde DESC;

/* ---------------------------------------------------------------------
   ADMIN SORGULARI
   --------------------------------------------------------------------- */

-- 9. Platform cirosu ve komisyonlar (aylik)
SELECT * FROM dbo.vw_PlatformRevenueMonthly ORDER BY [Month];

-- 10. Ders bazinda ciro ve komisyon (HAVING: en az 2 randevusu olan dersler)
SELECT s.Title,
       COUNT(*)                AS Randevu,
       SUM(p.GrossAmount)      AS BrutHacim,
       SUM(p.CommissionAmount) AS Komisyon
FROM dbo.Payments p
JOIN dbo.Appointments a ON a.AppointmentId = p.AppointmentId
JOIN dbo.Subjects s     ON s.SubjectId = a.SubjectId
WHERE p.Status <> N'In_Escrow'
GROUP BY s.Title
HAVING COUNT(*) >= 2
ORDER BY Komisyon DESC;

-- 11. Egitmen siralamasi (pencere fonksiyonu RANK): puana gore, esitlikte yorum sayisina gore
SELECT RANK() OVER (ORDER BY RatingAvg DESC, TotalReviews DESC) AS Sira,
       InstructorName, RatingAvg, TotalReviews, HourlyRate
FROM dbo.vw_InstructorDirectory;

-- 12. Kumulatif ciro (SUM OVER): gun gun platform komisyonunun birikmesi
;WITH Daily AS (
    SELECT CAST(SettledAt AS DATE) AS Gun, SUM(CommissionAmount) AS GunlukKomisyon
    FROM dbo.Payments
    WHERE Status <> N'In_Escrow'
    GROUP BY CAST(SettledAt AS DATE)
)
SELECT Gun, GunlukKomisyon,
       SUM(GunlukKomisyon) OVER (ORDER BY Gun ROWS UNBOUNDED PRECEDING) AS KumulatifKomisyon
FROM Daily
ORDER BY Gun;

-- 13. Iptal ve devamsizlik istatistigi (randevu durumu dagilimi)
SELECT Status,
       COUNT(*)                                            AS Adet,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1)) AS Yuzde,
       SUM(RefundAmount)                                   AS ToplamIade
FROM dbo.vw_AppointmentDetails
GROUP BY Status
ORDER BY Adet DESC;

-- 14. Acik sikayetler (admin arabuluculuk listesi)
SELECT c.ComplaintId, c.CreatedAt,
       u.FirstName + N' ' + u.LastName AS SikayetEden,
       ad.InstructorName, ad.SubjectTitle, ad.Status AS RandevuDurumu, ad.RefundAmount,
       c.Description
FROM dbo.Complaints c
JOIN dbo.Users u                  ON u.UserId = c.OpenedBy
JOIN dbo.vw_AppointmentDetails ad ON ad.AppointmentId = c.AppointmentId
WHERE c.Status = N'Acik';

-- 15. Hic randevu almamis ogrenciler (LEFT JOIN + IS NULL)
SELECT u.FirstName + N' ' + u.LastName AS Ogrenci, u.Email
FROM dbo.Users u
LEFT JOIN dbo.Appointments a ON a.StudentId = u.UserId
WHERE u.UserRole = N'Ogrenci' AND a.AppointmentId IS NULL;

-- 16. Para dengesi kontrolu: brut = iade + komisyon + egitmene giden + escrow'da bekleyen
SELECT SUM(GrossAmount)                                                            AS ToplamBrut,
       SUM(RefundAmount)                                                           AS Iade,
       SUM(CASE WHEN Status <> N'In_Escrow' THEN CommissionAmount ELSE 0 END)     AS Komisyon,
       SUM(CASE WHEN Status <> N'In_Escrow' THEN InstructorNet    ELSE 0 END)     AS EgitmeneGiden,
       SUM(CASE WHEN Status =  N'In_Escrow' THEN GrossAmount      ELSE 0 END)     AS EscrowdaBekleyen
FROM dbo.Payments;
GO
