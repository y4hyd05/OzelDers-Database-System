/* =====================================================================
   07_tests.sql
   Is kurallarinin calistigini gosteren senaryo testleri (sunum demosu).
   05_seed_data.sql'den SONRA calistirin.

   Bolum A: Kurala aykiri islemler -> sistem REDDETMELI (beklenen hata)
   Bolum B: Iptal / iade kademeleri tablosu
   Bolum C: Bastan sona basarili akis (rezervasyon -> escrow -> tamamla -> yorum)

   DIKKAT: Bolum C veriyi degistirir. Temiz veri icin run_sql.ps1 ile
   veritabanini yeniden kurun.
   ===================================================================== */
USE OzelDersDB;
GO
SET NOCOUNT ON;

DECLARE @Today DATETIME2(0) = CAST(CAST(SYSDATETIME() AS DATE) AS DATETIME2(0));
DECLARE @Ali INT    = (SELECT UserId FROM dbo.Users WHERE Email = N'ali.demir@ozelders.test'),
        @Ayse INT   = (SELECT UserId FROM dbo.Users WHERE Email = N'ayse.celik@ozelders.test'),
        @Deniz INT  = (SELECT UserId FROM dbo.Users WHERE Email = N'deniz.aydin@ozelders.test'),
        @Emre INT   = (SELECT UserId FROM dbo.Users WHERE Email = N'emre.yildiz@ozelders.test'),
        @Elif INT   = (SELECT UserId FROM dbo.Users WHERE Email = N'elif.yilmaz@ozelders.test'),
        @Zeynep INT = (SELECT UserId FROM dbo.Users WHERE Email = N'zeynep.arslan@ozelders.test'),
        @Can INT    = (SELECT UserId FROM dbo.Users WHERE Email = N'can.ozturk@ozelders.test'),
        @Kalkulus INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Kalkülüs'),
        @Fizik INT    = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'Fizik 1');

DECLARE @Slot INT, @Appt INT, @T DATETIME2(0), @Pkg INT;

PRINT N'=================== BOLUM A: KURAL IHLALLERI ===================';

-- A1. Egitmen slot cakismasi: Elif'in yarin 10:00-11:00 slotu var, 10:30'a slot acmaya calis
BEGIN TRY
    SET @T = DATEADD(MINUTE, 30, DATEADD(HOUR, 10, DATEADD(DAY, 1, @Today)));
    EXEC dbo.sp_OpenSlot @Elif, @T, 60;
    PRINT N'A1 BASARISIZ: cakisan slot acildi!';
END TRY
BEGIN CATCH
    PRINT N'A1 OK  (egitmen slot cakismasi)  -> ' + ERROR_MESSAGE();
END CATCH;

-- A2. Dolu slot: Deniz'in yarinki 09:00 randevusunun slotunu Ali almaya calissin
BEGIN TRY
    SELECT @Slot = SlotId FROM dbo.vw_AppointmentDetails
    WHERE StudentId = @Deniz AND Status = N'Confirmed' AND StartTime = DATEADD(HOUR, 9, DATEADD(DAY, 1, @Today));
    -- EXEC parametresine alt sorgu yazilamaz, once degiskene aliyoruz
    DECLARE @Ingilizce INT = (SELECT SubjectId FROM dbo.Subjects WHERE Title = N'İngilizce Konuşma');
    EXEC dbo.sp_BookAppointment @Ali, @Slot, @Ingilizce;
    PRINT N'A2 BASARISIZ: dolu slot tekrar satildi!';
END TRY
BEGIN CATCH
    PRINT N'A2 OK  (cift rezervasyon)        -> ' + ERROR_MESSAGE();
END CATCH;

-- A3. Ogrenci cakismasi: Deniz yarin 09:00'da Zeynep'le derste. Can ayni saate slot acsin,
--     Deniz onu da almaya calissin.
BEGIN TRY
    SET @T = DATEADD(HOUR, 9, DATEADD(DAY, 1, @Today));
    SET @Slot = NULL;
    SELECT @Slot = SlotId FROM dbo.AvailabilitySlots WHERE InstructorId = @Can AND StartTime = @T;
    IF @Slot IS NULL EXEC dbo.sp_OpenSlot @Can, @T, 60, NULL, @Slot OUTPUT;
    EXEC dbo.sp_BookAppointment @Deniz, @Slot, @Kalkulus;
    PRINT N'A3 BASARISIZ: ogrenci ayni saatte iki derse yazildi!';
END TRY
BEGIN CATCH
    PRINT N'A3 OK  (ogrenci cakismasi)       -> ' + ERROR_MESSAGE();
END CATCH;

-- A4. Egitmenin vermedigi ders: Zeynep'ten Kalkulus
BEGIN TRY
    SELECT TOP (1) @Slot = SlotId FROM dbo.vw_OpenSlots
    WHERE InstructorId = @Zeynep AND StartTime > SYSDATETIME() ORDER BY StartTime;
    EXEC dbo.sp_BookAppointment @Ali, @Slot, @Kalkulus;
    PRINT N'A4 BASARISIZ: verilmeyen derse randevu alindi!';
END TRY
BEGIN CATCH
    PRINT N'A4 OK  (egitmen-ders eslesmesi)  -> ' + ERROR_MESSAGE();
END CATCH;

-- A5. Gecmis slot
BEGIN TRY
    SELECT TOP (1) @Slot = SlotId FROM dbo.vw_OpenSlots
    WHERE InstructorId = @Elif AND StartTime < SYSDATETIME() ORDER BY StartTime;
    EXEC dbo.sp_BookAppointment @Ali, @Slot, @Kalkulus;
    PRINT N'A5 BASARISIZ: gecmis slota randevu alindi!';
END TRY
BEGIN CATCH
    PRINT N'A5 OK  (gecmis slot)             -> ' + ERROR_MESSAGE();
END CATCH;

-- A6. Baskasinin paketi: Ayse'nin Kalkulus paketini Ali kullanmaya calissin
BEGIN TRY
    SELECT @Pkg = StudentPackageId FROM dbo.StudentPackages WHERE StudentId = @Ayse;
    SELECT TOP (1) @Slot = SlotId FROM dbo.vw_OpenSlots
    WHERE InstructorId = @Elif AND StartTime > SYSDATETIME() ORDER BY StartTime;
    EXEC dbo.sp_BookAppointment @Ali, @Slot, @Kalkulus, @Pkg;
    PRINT N'A6 BASARISIZ: baskasinin paketi kullanildi!';
END TRY
BEGIN CATCH
    PRINT N'A6 OK  (paket sahipligi)         -> ' + ERROR_MESSAGE();
END CATCH;

-- A7. Tamamlanmamis derse yorum
BEGIN TRY
    SELECT TOP (1) @Appt = AppointmentId FROM dbo.Appointments WHERE StudentId = @Ali AND Status = N'Confirmed';
    EXEC dbo.sp_AddReview @Appt, @Ali, 5, N'Harika';
    PRINT N'A7 BASARISIZ: yapilmamis derse yorum eklendi!';
END TRY
BEGIN CATCH
    PRINT N'A7 OK  (yorum kurali)            -> ' + ERROR_MESSAGE();
END CATCH;

-- A8. Ders bitmeden tamamlama
BEGIN TRY
    SELECT TOP (1) @Appt = a.AppointmentId FROM dbo.vw_AppointmentDetails a
    WHERE a.InstructorId = @Elif AND a.Status = N'Confirmed';
    EXEC dbo.sp_CompleteAppointment @Appt, @Elif;
    PRINT N'A8 BASARISIZ: ders bitmeden para aktarildi!';
END TRY
BEGIN CATCH
    PRINT N'A8 OK  (escrow erken cozulmez)   -> ' + ERROR_MESSAGE();
END CATCH;

-- A9. Rolu 'Ogrenci' olan birini egitmen yapmaya calis (bilesik FK)
BEGIN TRY
    INSERT INTO dbo.Instructors (InstructorId, HourlyRate) VALUES (@Ali, 500);
    PRINT N'A9 BASARISIZ: ogrenci egitmen tablosuna girdi!';
END TRY
BEGIN CATCH
    PRINT N'A9 OK  (rol kontrolu, FK)        -> ' + LEFT(ERROR_MESSAGE(), 90) + N'...';
END CATCH;

-- A10. Komisyon sinir disi (%20)
BEGIN TRY
    UPDATE dbo.Subjects SET DefaultCommissionRate = 0.200 WHERE SubjectId = @Kalkulus;
    PRINT N'A10 BASARISIZ: %20 komisyon kabul edildi!';
END TRY
BEGIN CATCH
    PRINT N'A10 OK (komisyon %10-%15, CHECK) -> ' + LEFT(ERROR_MESSAGE(), 90) + N'...';
END CATCH;

PRINT N'';
PRINT N'=================== BOLUM B: IADE KADEMELERI ===================';

SELECT Senaryo, DakikaKala, dbo.fn_StudentRefundRate(DATEADD(MINUTE, DakikaKala, @Today), @Today) AS IadeOrani
FROM (VALUES
    (N'2 gun kala',          2880),
    (N'Tam 24 saat kala',    1440),
    (N'23 saat 59 dk kala',  1439),
    (N'5 saat kala',          300),
    (N'Tam 2 saat kala',      120),
    (N'1 saat 59 dk kala',    119),
    (N'10 dk kala',            10)
) v (Senaryo, DakikaKala);

PRINT N'';
PRINT N'=================== BOLUM C: BASARILI AKIS ===================';

-- C1. Emre, Elif'ten 6 gun sonraki 10:00 Kalkulus dersini kartla alir
SET @T = DATEADD(HOUR, 10, DATEADD(DAY, 6, @Today));
SELECT @Slot = SlotId FROM dbo.AvailabilitySlots WHERE InstructorId = @Elif AND StartTime = @T;

SELECT N'ONCE' AS Asama, WalletBalance, RatingAvg, TotalReviews FROM dbo.Instructors WHERE InstructorId = @Elif;

EXEC dbo.sp_BookAppointment @Emre, @Slot, @Kalkulus, NULL, NULL, @Appt OUTPUT;
PRINT N'C1 OK  Randevu #' + CAST(@Appt AS NVARCHAR(10)) + N' olusturuldu, para escrow''da.';
SELECT N'Rezervasyon sonrasi' AS Asama, Status, PaymentStatus, GrossAmount, CommissionAmount, InstructorNet
FROM dbo.vw_AppointmentDetails WHERE AppointmentId = @Appt;

-- C2. Ders bittikten 1 saat sonra egitmen "tamamlandi" der -> para cuzdana
SET @T = DATEADD(HOUR, 2, @T);
EXEC dbo.sp_CompleteAppointment @Appt, @Elif, @T;
PRINT N'C2 OK  Ders tamamlandi, net tutar cuzdana aktarildi.';

-- C3. Ogrenci 5 puan verir -> ortalama trigger ile guncellenir
EXEC dbo.sp_AddReview @Appt, @Emre, 5, N'Çok net anlattı, teşekkürler!', @T;
PRINT N'C3 OK  Yorum eklendi, puan ortalamasi guncellendi.';

SELECT N'SONRA' AS Asama, WalletBalance, RatingAvg, TotalReviews FROM dbo.Instructors WHERE InstructorId = @Elif;
GO
